# Windows research kernel experiments

So ehh I found out that Microslop released (a mostly complete[^1]) copy of its NTOS kernel source code under a source-available license to colleges, universities and other institutions, so I decided to mess around with it. WRK is a replacement for the kernels of Windows XP x64 Professional edition or Windows Server 2003 RTM. Additional patches are required for later versions of Windows starting with Windows XP SP1. Read [Microsoft's readme](./WRK-v1.2/README.txt) for more information about WRK.

My changes include allowing to build this shit on Unix-like systems through Wine. I tried patching the kernel to use LLVM toolchain but this is a way through hell, I gave up after like 2 days. 

## Licensing

Licensing for Windows Research Kernel (and other parts of the [Windows Academic program](https://web.archive.org/web/20081210135658/http://www.microsoft.com/resources/sharedsource/windowsacademic/default.mspx)) is mostly complicated, as Microslop, wanting to protect their intelectual property, has decided to release the WRK under a **restrictive source-available license**, meaning to work with the WRK you TL;DR need to meet these two conditions:

- have some sort of affiliation with an *accredited educational institution* (whatever that means, Microsoft links to the previously mentioned Windows Academic website, but I couldn't find much about licensing there),
- agree not to share the source (and probably the binaries too) for commercial purposes or to uneligible users.

I can't really enforce the second one, so this project certainly violates the second requirement given by Microslop, but I wanted to avoid waivers and other licensing and legal larpware. I rely on your self-discipline that you will not proceed to do anything with this repository if you are uneligible or something.

I created a copy of the WRK license in the root repo directory in case anyone wants to read it.

## Ermmm... actually 👆🤓

GitHub will probably display footnotes here.

[^1]: As stated by [BetaWiki](https://betawiki.net/wiki/Windows_Research_Kernel), the Windows research kernel does not include *plug-and-play, power management, the device verifier, kernel debugger interface, and virtual DOS machine (VDM)*. You can try to restore its contents, by using the [Windows XP SP1](https://github.com/tongzx/nt5src) source code leak.
