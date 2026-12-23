# 从源码构建 Astra 0.4.2

月辉王座补充更新使用 [v0.4.2-moonlight 源码](https://github.com/Sakuraba-Akatsuki/AstraRegent/tree/v0.4.2-moonlight) 和原 0.4.2 发布页上更新后的同名手装包。首发标签 `v0.4.2` 对应首发包。两个版本的校验值不同。

[English instructions](#build-on-windows) · [返回项目首页](../README.md)

玩家直接使用 [0.4.2 手装包](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.4.2/AstraRegent-0.4.2.zip) 或订阅工坊即可。下面的步骤供修改代码、文案或特效的开发者使用。

以下步骤以本次发布的 ZIP 为资源输入，构建前按本目录的 `SHA256SUMS.txt` 校验。

## 准备环境

- Windows、PowerShell 7.4+、.NET 9 SDK、Node.js 20+。已在 .NET SDK 9.0.321 和 Node.js 24 上构建。
- Windows 版《杀戮尖塔 2》，本版对应 v0.115.0。构建直接引用游戏目录里的 `sts2.dll`、`0Harmony.dll` 和 `GodotSharp.dll`。
- 在 Steam 工坊安装 [BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) 和 [RitsuLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3747602295) 以编译两个设置菜单适配器。玩家运行现成的模组时无需安装这两个库。
- 保留完整的 [AstraRegent-0.4.2.zip](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.4.2/AstraRegent-0.4.2.zip)，无需解压。脚本先核对 [SHA-256](SHA256SUMS.txt)，再从中读取贴图、声音、动画等资源。

## 构建

在仓库根目录打开 PowerShell，把下方路径改为自己的游戏位置和下载位置。

```powershell
pwsh -File ./build.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Slay the Spire 2" -Package "$HOME\Downloads\AstraRegent-0.4.2.zip"
```

默认从同一 Steam 库的 `steamapps/workshop/content/2868840` 查找设置库。如果游戏和工坊在不同磁盘，可追加 `-WorkshopDir "E:\SteamLibrary\steamapps\workshop\content\2868840"`。

脚本只在本仓库生成文件。输出在 `build/mods/`，其中有四个独立模块。测试前退出游戏，备份并移出同名旧模块，再将这四个文件夹复制到游戏的 `mods` 目录。测试完可换回原包。

## 目录和校验

| 位置 | 用途 |
| --- | --- |
| [src](../src/) | 三个 .NET 工程和共享源码。卡面与图标模块各自编译用到的共享类 |
| [godot](../godot/) | 按模块保留 `res://` 下的路径，包含 111 个 GDScript、16 个着色器、9 个场景和 7 份 JSON |
| [manifests](../manifests/) | 模组加载器读取的四份模块描述 |
| [tools/repack.mjs](../tools/repack.mjs) | 将已有脚本、场景和 JSON 写回 PCK，保留素材及原始目录顺序 |
| [runtime-0.4.2.sha256](runtime-0.4.2.sha256) | 0.4.2 正式版内 `mods/` 下的 15 项文件校验值 |

未改动资源时，脚本会逐字节检查重新生成的 PCK。修改已有文件后会更新条目的偏移、大小和 MD5。增加或重命名资源需要同时扩展目录写入逻辑。每个 DLL 都由此仓库的源码重新编译。主工程显式列出编译顺序，新增 C# 文件时请将其加入 `src/AstraRegent/AstraRegent.csproj`。

原版资源不变时，可对照运行文件清单复核。编译环境或源码变化会影响 DLL 的哈希值。

## Build on Windows

Pair [v0.4.2-moonlight](https://github.com/Sakuraba-Akatsuki/AstraRegent/tree/v0.4.2-moonlight) with the updated manual archive on the 0.4.2 release page. The original `v0.4.2` tag requires the first archive. The build checks the SHA-256 against `SHA256SUMS.txt`.

Install PowerShell 7.4+, .NET 9 SDK and Node.js 20+. Use the Windows game files for v0.115.0 and the [BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) and [RitsuLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3747602295) Workshop assemblies to compile both optional settings adapters. Players do not need these libraries to run the mod.

Download [AstraRegent-0.4.2.zip](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.4.2/AstraRegent-0.4.2.zip) and leave it intact. Run the PowerShell command above from the repository root with your game folder and ZIP path. Pass `-WorkshopDir` if the libraries are in a different Steam library. It should point to the folder ending in `workshop/content/2868840`.

The script verifies the release ZIP, uses its packaged media, rebuilds three assemblies and writes four modules to `build/mods/`. It leaves the game installation untouched. Unchanged resources must round-trip to byte-identical PCKs. The packer supports editing existing resources. New resource paths require extending the directory writer. Add new core C# files to the compile list in `src/AstraRegent/AstraRegent.csproj`.

The [runtime hashes](runtime-0.4.2.sha256) cover all 15 files under `mods/` in the 0.4.2 archive.
