#!/usr/bin/env bash
#
# build.sh - Build Windows Research Kernel under Wine.
#
# Supports:
#   - Visual Studio 2008 (VC9)
#   - Microsoft Visual C++ Compiler for Python 2.7 (VC9)
#
# Usage:
#   ./build.sh [x86|amd64] [build|clean|rebuild]
#
# Environment:
#   MSVC_DIR          Existing toolchain root
#   AUTO_INSTALL_MSVC Automatically install standalone VC9 (default: 1)
#   VCFORPYTHON_MSI   Optional local MSI file
#   WINE              Wine executable
#   WINEPREFIX        Wine prefix
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() {
    echo -e "\033[37;41;1mERROR\033[0m: $*" >&2
    exit 1
}

ARCH="${1:-amd64}"
ACTION="${2:-build}"

case "$ARCH" in
    x86|amd64) ;;
    *) die "Unknown architecture: $ARCH" ;;
esac

case "$ACTION" in
    build|clean|rebuild) ;;
    *) die "Unknown action: $ACTION" ;;
esac

# --------------------------------------------------------------- Wine

if [ -z "${WINE:-}" ]; then
    if command -v wine64 >/dev/null 2>&1; then
        WINE=wine64
    elif command -v wine >/dev/null 2>&1; then
        WINE=wine
    else
        die "Wine not found. Install wine64 or set WINE."
    fi
fi

command -v "$WINE" >/dev/null 2>&1 || die "Invalid WINE executable"

WINEPREFIX="${WINEPREFIX:-$ROOT/.wineprefix}"
export WINEPREFIX
export WINEARCH="${WINEARCH:-win64}"
export WINEDEBUG="${WINEDEBUG:--all}"
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-mscoree,mshtml=}"

winepath_bin="${WINEPATH:-winepath}"
command -v "$winepath_bin" >/dev/null 2>&1 ||
    die "winepath not found"

w() {
    "$winepath_bin" -w "$1" 2>/dev/null | tr -d '\r'
}

if [ ! -d "$WINEPREFIX/drive_c" ]; then
    echo ">> Initializing Wine prefix..."
    "$WINE" wineboot --init
    command -v wineserver >/dev/null 2>&1 && wineserver -w || true
fi

# ---------------------------------------------------------- MSVC detection

DEFAULT_MSVC="$WINEPREFIX/drive_c/Program Files (x86)/Common Files/Microsoft/Visual C++ for Python/9.0"

if [ -n "${MSVC_DIR:-}" ]; then
    [ -f "$MSVC_DIR/VC/bin/nmake.exe" ] ||
        die "Invalid MSVC_DIR: $MSVC_DIR"
else
    if [ -f "$DEFAULT_MSVC/VC/bin/nmake.exe" ]; then
        MSVC_DIR="$DEFAULT_MSVC"
    else
        for candidate in \
            "$WINEPREFIX/drive_c/Program Files (x86)/Microsoft Visual Studio 9.0" \
            "$WINEPREFIX/drive_c/Program Files/Microsoft Visual Studio 9.0" \
            "$ROOT/.toolchain/msvc"
        do
            if [ -f "$candidate/VC/bin/nmake.exe" ]; then
                MSVC_DIR="$candidate"
                break
            fi
        done
    fi
fi

if [ -z "${MSVC_DIR:-}" ] || [ ! -f "$MSVC_DIR/VC/bin/nmake.exe" ]; then
    if [ "${AUTO_INSTALL_MSVC:-1}" != "1" ]; then
        die "MSVC not found and AUTO_INSTALL_MSVC=0"
    fi

    echo ">> No compatible VC9 installation detected."
    echo ">> Installing standalone VC9 compiler..."

    "$ROOT/install-msvc.sh"

    MSVC_DIR="${MSVC_DIR:-$DEFAULT_MSVC}"
fi

MSVC_DIR="$(cd "$MSVC_DIR" && pwd)"

[ -d "$MSVC_DIR/VC/bin" ] ||
    die "VC/bin not found in $MSVC_DIR"

VC_BIN="$MSVC_DIR/VC/bin"
IDE_DIR="$MSVC_DIR/Common7/IDE"

# -------------------------------------------------------- Tool selection

[ -f "$VC_BIN/nmake.exe" ] ||
    die "nmake.exe missing from $VC_BIN"

[ -f "$VC_BIN/cl.exe" ] ||
    die "cl.exe missing from $VC_BIN"

[ -f "$VC_BIN/lib.exe" ] ||
    die "lib.exe missing from $VC_BIN"

[ -f "$VC_BIN/link.exe" ] ||
    die "link.exe missing from $VC_BIN"

CROSS_BIN=""
PDB_DIR=""

if [ "$ARCH" = "amd64" ]; then
    # The standalone VC9 package uses x86_amd64 for
    # the 32-bit-hosted x64 cross compiler.
    CROSS_BIN="$VC_BIN/x86_amd64"

    VC_BASE="$WINEPREFIX/drive_c/Program Files (x86)/Common Files/Microsoft/Visual C++ for Python/9.0/VC/bin"

    cp -f "$VC_BASE/mspdb80.dll"   "$VC_BASE/x86_amd64/mspdb80.dll"
    cp -f "$VC_BASE/mspdbcore.dll" "$VC_BASE/x86_amd64/mspdbcore.dll"
    cp -f "$VC_BASE/mspdbsrv.exe"  "$VC_BASE/x86_amd64/mspdbsrv.exe"

    [ -f "$CROSS_BIN/cl.exe" ] ||
        die "x64 cross compiler missing: $CROSS_BIN/cl.exe"

    [ -f "$CROSS_BIN/link.exe" ] ||
        die "x64 linker missing: $CROSS_BIN/link.exe"

    [ -f "$CROSS_BIN/lib.exe" ] ||
        die "x64 library manager missing: $CROSS_BIN/lib.exe"

    [ -f "$CROSS_BIN/ml64.exe" ] ||
        die "ml64.exe missing: install a complete VC9 x64 toolchain"
else
    [ -f "$VC_BIN/ml.exe" ] ||
        die "ml.exe missing: install a complete VC9 x86 toolchain"
fi

# Locate the VC9 program database DLL.
PDB_FILE="$(find "$MSVC_DIR" -iname mspdb80.dll -print -quit 2>/dev/null || true)"

[ -n "$PDB_FILE" ] ||
    die "mspdb80.dll missing. The compiler installation is incomplete."

PDB_DIR="$(cd "$(dirname "$PDB_FILE")" && pwd)"

# ------------------------------------------------- Space-free drive mappings

mkdir -p "$WINEPREFIX/dosdevices"
ln -sfn "$MSVC_DIR" "$WINEPREFIX/dosdevices/m:"
ln -sfn "$ROOT"     "$WINEPREFIX/dosdevices/w:"

to_m_drive() {
    local p="$1"
    if [[ "$p" == "$MSVC_DIR" ]]; then
        printf 'M:\\'
    elif [[ "$p" == "$MSVC_DIR/"* ]]; then
        local rel="${p#"$MSVC_DIR"/}"
        printf 'M:\\%s\n' "${rel//\//\\}"
    else
        w "$p"
    fi
}

WIN_VC_BIN="$(to_m_drive "$VC_BIN")"
WIN_PDB="$(to_m_drive "$PDB_DIR")"
WIN_IDE=""
WIN_CROSS=""

if [ -d "$IDE_DIR" ]; then
    WIN_IDE="$(to_m_drive "$IDE_DIR")"
fi

if [ -n "$CROSS_BIN" ]; then
    WIN_CROSS="$(to_m_drive "$CROSS_BIN")"
fi

PATH_ENTRIES=()
[ -n "$WIN_CROSS" ] && PATH_ENTRIES+=("$WIN_CROSS")
PATH_ENTRIES+=("$WIN_VC_BIN")
[ -n "$WIN_PDB" ] && PATH_ENTRIES+=("$WIN_PDB")
[ -n "$WIN_IDE" ] && PATH_ENTRIES+=("$WIN_IDE")
PATH_ENTRIES+=("%PATH%")

IFS=';'
JOINED_PATH="${PATH_ENTRIES[*]}"
unset IFS

# -------------------------------------------------------- Batch wrapper

BAT="$(mktemp "${TMPDIR:-/tmp}/wrkbuild.XXXXXX").bat"
trap 'rm -f "$BAT"' EXIT

{
    printf '@echo off\n'
    printf 'setlocal\n'
    printf 'set PATH=%s\n' "$JOINED_PATH"
    printf 'set INCLUDE=\n'
    printf 'set LIB=\n'
    printf 'set wrkarch=\n'
    printf 'W:\n'
    printf 'cd \\\n'

    case "$ACTION" in
        build)
            printf 'call Build.bat %s\n' "$ARCH"
            ;;
        clean)
            printf 'call Clean.bat %s\n' "$ARCH"
            ;;
        rebuild)
            printf 'call Rebuild.bat %s\n' "$ARCH"
            ;;
    esac

    printf 'exit /b %%ERRORLEVEL%%\n'
} | sed 's/\r$//; s/$/\r/' > "$BAT"

# --------------------------------------------------------------- Build

echo ">> WRK $ACTION ($ARCH)"

LOG="$ROOT/wrk-build.log"

set +e
"$WINE" cmd /c "$(w "$BAT")" 2>&1 | tee "$LOG"
RC=${PIPESTATUS[0]}
set -e

command -v wineserver >/dev/null 2>&1 && wineserver -w || true

if [ "$RC" -ne 0 ]; then
    die "$ACTION failed (exit code $RC). See wrk-build.log"
fi

if grep -Eiq \
    "Can't recognize |NMAKE : fatal error|fatal error A[0-9]+|Stop\." "$LOG"; then
    die "Build script reported a command or NMAKE failure. See wrk-build.log"
fi

if [ "$ACTION" != "clean" ]; then
    OUT="$ROOT/base/ntos/BUILD/EXE"
    if [ ! -f "$OUT/ntoskrnl.exe" ]; then
        die "ntoskrnl.exe was not produced in $OUT. See wrk-build.log"
    fi
    echo ">> Build completed."
    echo ">> Outputs: $OUT"
    ls -lah "$OUT"
fi
