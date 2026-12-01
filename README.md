# Windows research kernel experiments

So ehh I found out that Microslop released (a mostly complete[^1]) copy of its NTOS kernel source code under a source-available license to colleges, universities and other institutions, so I decided to mess around with it. WRK is a replacement for the kernels of Windows XP x64 Professional edition or Windows Server 2003 RTM. Additional patches are required for later versions of Windows starting with Windows XP SP1. Read [Microsoft's readme](./WRK-v1.2/README.txt) for more information about WRK.

My changes include allowing to build this shit on Unix-like systems through Wine. I tried patching the kernel to use LLVM toolchain but this is a way through hell, I gave up after like 2 days. 

## Ermmm... actually 👆🤓

GitHub will probably display footnotes here.

[^1]: As stated by [BetaWiki](https://betawiki.net/wiki/Windows_Research_Kernel), the Windows research kernel does not include *plug-and-play, power management, the device verifier, kernel debugger interface, and virtual DOS machine (VDM)*.
