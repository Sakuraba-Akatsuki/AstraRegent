# Astra 星穹龙姬

[English](README.en.md) · **[下载 0.3.5 四合一手装包](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.3.5/AstraRegent-0.3.5.zip)** · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [更新公告](docs/CHANGELOG-0.3.5.txt) · [开发与构建](docs/BUILD.md)

> “这份异常样本，尚未收录进我的星图。”

![星穹龙姬在储君选角界面展开星图](docs/previews/01-Astra.jpg)

《杀戮尖塔 2》储君外观模组，作者 **樱庭晓**。无需前置模组，玩法与数值保持原样。在模组列表启用 `AstraRegent`，重启游戏，选择储君就能见到她。

## 安装与升级

**工坊订阅和手动安装任选一种。** 已订阅工坊的玩家无需再下载 ZIP。手动安装请下载上方的 `AstraRegent-0.3.5.zip`（297.5 MB）。GitHub 的 *Code → Download ZIP* 只提供源码。

1. 完全退出游戏。升级时先把同名旧模块移出游戏的 `mods` 目录备份。
2. 解压手装包，将其中 `mods` 下的四个文件夹复制到 `Slay the Spire 2/mods/`，避免多套一层 `mods`。
3. 在游戏的模组列表中勾选需要的模块，完全退出并重启。同名模块只开一个来源，储君全替换皮肤只开一款。

[完整安装与回退说明](docs/INSTALL.txt) · [SHA-256 校验值](docs/SHA256SUMS.txt) · [所有版本](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

## 同一张牌，两片星空

喜欢一眼看清招式，可以用默认的 **星穹一瞬**。想看更多背景细节，可以换成 **星穹绘卷·高清**。两套插画各有 95 幅。右键手里的《防御》，点击详情顶部「整套卡面」旁的小箭头，就能在两套插画和储君原版之间切换。

![星穹一瞬与星穹绘卷高清版的四张同牌对照](docs/previews/05-Cards.jpg)

卡框和插画可以分开选。开启主包「界面图标」，把「储君卡框配色」设为「星夜靛蓝」，即可看到六档稀有度卡框。66 张无色牌使用银白框，保留原插画。

![普通、罕见、稀有和无色牌的卡框实机对照](docs/previews/06-Frames.jpg)

## 95 张牌，95 种演出

先打出《黑洞》，用《崇拜》得星，再用《星尘》花星。刚展开的银河会被卷回黑洞。右键能量球或星辰仪能调节特效，拖动可移位，滚轮可缩放。单人终结演出的默认门槛为 80 点伤害，可按空格或 Esc 跳过。

![中子星神盾、黑洞和流星雨等六种战斗演出](docs/previews/02-Combat.jpg)

联机时只自动显示自己的表情，悬停可查看队友。0.3.5 修复了《王者之拳》震屏时的翻转，分开显示多人黑洞，并调低了队友特效和音效的强度。已在 Windows 游戏版 v0.115.0 上测试本机二至四人联机，跨机 Steam 实战仍待验证。

<details>
<summary>展开更多实机图，查看招式、终结演出、遗物、剧情和仆从</summary>

| 储君的四种出招 | 单人终结演出 |
| --- | --- |
| ![出招](docs/previews/03-Attacks.jpg) | ![终结演出](docs/previews/04-Finisher.jpg) |
| ![遗物和能量图标](docs/previews/07-Relics.jpg) | ![时间线插画](docs/previews/08-Epochs.jpg) |
| ![中文故事](docs/previews/09-Story.jpg) | ![三张仆从牌](docs/previews/10-Minions.jpg) |

</details>

## 四个模块，分别启停

| 模块 | 内容 |
| --- | --- |
| [AstraRegent](src/AstraRegent/) | 选角、头像、战斗、商店、篝火、界面、表情和单人终结演出 |
| [AstraRegentCards](src/AstraRegentCards/) | 91 张储君牌、《君王之剑》和 3 张仆从牌的双套插画 |
| [AstraRegentIcons](src/AstraRegentIcons/) | 10 件遗物、能量符号和 7 幅时间线插画 |
| [AstraRegentText](godot/AstraRegentText/) | 简体中文角色介绍、台词和七段时间线故事 |

## 源码与授权

[构建说明](docs/BUILD.md) · [C#](src/) · [Godot 脚本、着色器与场景](godot/) · [模块清单](manifests/) · [完整制作与致谢](docs/CREDITS.txt)

原创代码采用 [MIT 许可](LICENSE)，包括 C#、GDScript、着色器及构建脚本。美术、音频、剧情、游戏资源及第三方内容不在 MIT 授权范围内。本模组的卡面插画和角色特写按 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.zh-hans) 共享。角色原案允许署名的非商业再创作。

ASTRA 娘与其余 AI 娘原案来自 ZipZipPipe，大肥鱼基于上善无形的鲸鱼娘。画风参考魔芋板栗的[二创 MV](https://www.bilibili.com/video/BV1DJnZ6TEmE/)，灵感来自米浴的[工坊作品](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540)。部分音效采样来自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds) 和 [RPG Audio](https://kenney.nl/assets/rpg-audio)，原样本采用 CC0 1.0。以上作者均未参与本模组制作。

樱庭晓负责创意、最终拍板与实机测试。插画由 AI 工具生成，再经挑选、修整与合成。感谢 GPT-6.3 Astra 和 Gemini 4 Carbon 参与编程、动画、特效和打包。本模组为非官方、非商业同人作品。
