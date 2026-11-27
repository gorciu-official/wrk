#!/usr/bin/env bash
#
# Install Microsoft's standalone VC9 compiler into the project Wine prefix.
#
# The original Microsoft Download Center entry is no longer available.
# This uses the Internet Archive snapshot of Microsoft's original MSI.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() {
    echo "ERROR: $*" >&2
    exit 1
}

WINE="${WINE:-}"
if [ -z "$WINE" ]; then
    if command -v wine64 >/dev/null 2>&1; then
        WINE=wine64
    elif command -v wine >/dev/null 2>&1; then
        WINE=wine
    else
        die "Wine is not installed."
    fi
fi

command -v "$WINE" >/dev/null 2>&1 || die "Wine not found: $WINE"

WINEPREFIX="${WINEPREFIX:-$ROOT/.wineprefix}"
export WINEPREFIX
export WINEARCH="${WINEARCH:-win64}"
export WINEDEBUG="${WINEDEBUG:--all}"

MSVC_DIR="${MSVC_DIR:-$WINEPREFIX/drive_c/Program Files (x86)/Common Files/Microsoft/Visual C++ for Python/9.0}"

if [ -f "$MSVC_DIR/VC/bin/nmake.exe" ]; then
    echo ">> VC9 already installed at $MSVC_DIR"
    exit 0
fi

# User may supply an MSI obtained from another legitimate source.
MSI="${VCFORPYTHON_MSI:-}"

if [ -z "$MSI" ]; then
    command -v curl >/dev/null 2>&1 || die "curl is required."
    MSI="$ROOT/.cache/VCForPython27.msi"
    mkdir -p "$(dirname "$MSI")"

    URL="https://web.archive.org/web/20140929000000id_/https://download.microsoft.com/download/7/9/6/796EF2E4-801B-4FC4-AB28-B59FBF6D907B/VCForPython27.msi"

    if [ ! -f "$MSI" ]; then
        echo ">> Downloading standalone VC9 compiler..."
        curl -fL --retry 3 "$URL" -o "$MSI"
    fi
fi

[ -f "$MSI" ] || die "MSI not found: $MSI"

EXPECTED_SHA1="7800d037ba962f288f9b952001106d35ef57befe"

if command -v sha1sum >/dev/null 2>&1; then
    ACTUAL_SHA1="$(sha1sum "$MSI" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
    ACTUAL_SHA1="$(shasum -a 1 "$MSI" | awk '{print $1}')"
else
    die "sha1sum or shasum is required."
fi

[ "$ACTUAL_SHA1" = "$EXPECTED_SHA1" ] ||
    die "MSI SHA-1 mismatch. Refusing to install."

echo ">> MSI checksum verified"
echo ">> Installing VC9 into Wine prefix: $WINEPREFIX"

"$WINE" msiexec /i "$(winepath -w "$MSI")" ALLUSERS=1 /qn

if command -v wineserver >/dev/null 2>&1; then
    wineserver -w || true
fi

if [ ! -f "$MSVC_DIR/VC/bin/cl.exe" ]; then
    die "Installation finished, but cl.exe was not found at $MSVC_DIR.
Inspect the Wine prefix and set MSVC_DIR to the actual installation."
fi

echo ">> VC9 installed at $MSVC_DIR"
