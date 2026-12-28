# 从源码构建 Astra 0.6.1

[项目首页](../README.md) · [English](#build-on-windows) · [玩家安装](INSTALL.txt)

下载 [v0.6.1-scenes 源码](https://github.com/Sakuraba-Akatsuki/AstraRegent/tree/v0.6.1-scenes) 和同一发布页的 [AstraRegent-0.6.1.zip](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.1/AstraRegent-0.6.1.zip)，完整保留安装包。使用旧版 ZIP 或仅下载源码都缺少这版的美术、动画及录音资源。

四个模块均为 0.6.1。界面分区修订使用 v0.6.1-scenes 源码与同一发布页的新版手装包。首版标签 v0.6.1 和首版备份仅供对照。营火动作位于 [astra_lakeshore.gd](../godot/AstraRegent/astra_regent/scripts/astra_lakeshore.gd)，场景脚本用 preload 静态引用它。无需在运行时从字符串生成脚本。

## 准备

- Windows、PowerShell 7.4+、.NET 9 SDK、Node.js 20+。本次构建使用 .NET SDK 9.0.321 与 Node.js 24。
- Windows 版《杀戮尖塔 2》v0.115.0。构建引用游戏提供的 sts2、GodotSharp 和 0Harmony。
- 在工坊安装 [BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) 和 [RitsuLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3747602295) 以编译设置菜单适配。玩家使用成品时没有强制前置。

在源码根目录运行下列命令，将路径替换为本机位置。游戏和工坊不在同一库时增加 -WorkshopDir 参数，指向 steamapps/workshop/content/2868840。

~~~powershell
pwsh -File ./build.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Slay the Spire 2" -Package "$HOME\Downloads\AstraRegent-0.6.1.zip"
~~~

脚本按 [SHA256SUMS.txt](SHA256SUMS.txt) 校验安装包。它读取四个 PCK、四张模块图标和主 DLL 中的二进制资源。ResourceInput 通过 .NET 元数据读取已列出的 70 项素材并逐项校验，不执行输入 DLL。界面着色器与场景脚本、Godot 文本和全部运行时代码直接使用本仓库内容。每个模块都会重新编译。输出在 build/mods，共四个目录、16 个文件，可按 [运行清单](runtime-0.6.1.sha256) 复核。

不要把 build/base 下的输入文件安装到游戏。游戏、第三方库、创作工程和原始录音不包含在此仓库中。素材许可见[致谢](CREDITS.txt)。

## Build on Windows

Use the v0.6.1-scenes source tree and the matching [manual installation ZIP](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.1/AstraRegent-0.6.1.zip). The repository alone lacks the artwork, model data and audio. Keep the ZIP intact. Use PowerShell 7.4+, .NET 9 SDK, Node.js 20+ and the Windows game v0.115.0. Subscribe to BaseLib and RitsuLib to compile the optional settings adapters. These libraries are optional at runtime.

Run the PowerShell command above from the source root with your own paths. For a separate Workshop library, pass -WorkshopDir pointing to steamapps/workshop/content/2868840. The builder validates the ZIP and reads the resource packs, module icons and 70 verified embedded resources. It uses metadata to read binary assets without executing the supplied assembly. All four managed modules are recompiled. The game, external libraries and production files are excluded. Compare the 16 files in build/mods against [the runtime hashes](runtime-0.6.1.sha256).
