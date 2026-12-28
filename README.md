# Astra 星穹龙姬

[English](README.en.md) · **[下载 0.6.1 四合一手装包](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.1/AstraRegent-0.6.1.zip)** · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [两分半视频](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.0/AstraRegent-0.6.0-Trailer.mp4) · [更新公告](docs/CHANGELOG-0.6.1.txt) · [源码构建](docs/BUILD.md)

《杀戮尖塔 2》储君外观模组，作者 **樱庭晓**。无需前置模组，不改卡牌数值、战斗与奖励规则。选择储君后，试着点一下龙姬手里的星仪。

![巡星礼装与中英字幕](docs/previews/14-Regent.jpg)

**0.6.1 主菜单修复**　与 RitsuLib 一起使用时，开启「全部角色」即可看到云阶和星球。无需关闭主菜单滚动。按钮较多时保留纵向滚动，普通布局仍为横排。

**星盘选人**　支持 Skin Changer 和扩展名单。超过 8 个可见角色按钮时，点上下箭头或在头像上滚动滚轮即可翻页。

**与 ArkUI 同开**　在「设置 → 星穹龙姬 → 场景外观」逐项选择地图、商店、店主、休息处、战利品和事件。比如关掉「地图」就能用方舟地图，保留千问商店。两边都关时保留原版或其他场景。主菜单、选人和卡框等尊重 ArkUI 启动时的模块设置。想用龙姬星盘，请在 ArkUI 中关闭选人换肤并重启。

## 0.6.0 · 界面重制

**初次使用默认「仅储君」。** 若要看到视频中的云阶主菜单和五种模式入口，请在主菜单按 **Shift + U** 切换到「全部角色」。也可以打开「设置 → 星穹龙姬 → 界面主题」更改范围。U 控制主题开关，已有偏好会保留。

- 主菜单、模式入口、选人星盘、局内顶栏、暂停和设置页换新。角色、卡面、卡框可以分开选，地图、商店场景、商人外观、休息场景、战利品和事件可以单独开关。
- 云龙、星环、日珥构成三幕星空。金圈标记当前位置，青色分段环标记可去的下一站。柔和特效使用静景。
- 事件卷宗和奖励大图方便阅读。龙鳞宝箱可以跳过开盖，休息处加入湖畔营火和龙息锻造。
- 处理跨局卡面、标题和边框残留，修复地图图例闪位与开箱残影。调整资源准备时机，增加可选 Skin Changer 适配。

| 三幕星图 | 独立设置页 |
| --- | --- |
| ![云龙与路线](docs/previews/16-StarMap.jpg) | ![角色与场景搭配](docs/previews/15-Settings.jpg) |

## 龙姬开口了

单人模式接入 **859 句英语配音** 和中英字幕。选人时口型随录音变化。轻碰星仪、角、脸颊、翅膀和尾巴会有不同回应。想听翅膀的六句，听完一句再点一下。快速点三下脸颊，还能看到她摇头。

普通战斗台词默认 30% 概率，至少间隔 12 秒，每分钟最多三句。首次濒危和首领转阶段的反应优先，短声单独计算。斩杀演出只保留原音效。点「专属音效」打开「音效与配音」，可以调节配音频率、音量和字幕。

## 千问的店

| 侧身迎客 | 柜台看牌 |
| --- | --- |
| ![千问迎客](docs/previews/17-Counter.jpg) | ![扇后藏牌](docs/previews/18-Qwen.jpg) |

千问说中文，ASTRA 说英文。从「殿下驾到」「龙族的小麻烦」「星星与奶茶」中轮换，三套共十二段。单人进店按配音频率抽选一次，抽中后迎客、看牌、首次购买与离店沿用同一套。没买东西会跳过成交，重复打开货架不会重抽。

## 搭配与演出

选择储君后，从选人下方的外观入口或设置页切换模型、插画和卡框。战斗模型有工坊经典、月辉王座 HD 和原版储君。「战斗演出」可调整斩杀速度、触发门槛和战报时长，局内也能从暂停菜单进入。

## 安装与升级

**工坊订阅和手动安装任选一种。** 已订阅工坊的玩家无需再下载 ZIP。手动安装请下载上方的 `AstraRegent-0.6.1.zip`（672.1 MB）。GitHub 的 *Code → Download ZIP* 只提供源码。

1. 完全退出游戏。升级时先把同名旧模块移出游戏的 `mods` 目录备份。
2. 解压手装包，将其中 `mods` 下的四个文件夹复制到 `Slay the Spire 2/mods/`，避免多套一层 `mods`。
3. 在游戏的模组列表中勾选需要的模块，完全退出并重启。同名模块只开一个来源，储君全替换皮肤只开一款。

[完整安装与回退说明](docs/INSTALL.txt) · [SHA-256 校验值](docs/SHA256SUMS.txt) · [所有版本](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

**从旧版升级时请一起替换四个文件夹，文本模块现已包含 DLL。** 本版在 Windows v0.115.0 单人环境测试，真实 Steam 联机尚未验证。

## 同一张牌，两片星空

喜欢一眼看清招式，可以用默认的 **星穹一瞬**。想看更多背景细节，可以换成 **星穹绘卷·高清**。两套插画各有 95 幅。右键手里的《防御》，点击详情顶部「整套卡面」旁的小箭头，就能在两套插画和储君原版之间切换。

![星穹一瞬与星穹绘卷高清版的四张同牌对照](docs/previews/05-Cards.jpg)

卡框和插画可以分开选。开启主包「界面图标」，把「卡牌边框」设为「星夜靛蓝」，即可看到六档稀有度卡框。66 张无色牌使用银白框，保留原插画。

![普通、罕见、稀有和无色牌的卡框实机对照](docs/previews/06-Frames.jpg)

## 双斩杀与动态战报

单人清场时，最后一击的总伤达到门槛即可触发斩杀。18 张星空题材攻击牌及《黑洞》触发「星海成局」，黑子压落，棋面崩裂。其他符合条件的攻击触发「君王之剑」，响指过后金光斩开敌阵。

![王座前的动态战报](docs/previews/04-Finisher.jpg)

战报显示牌名、总伤害、溢出伤害和回合数，默认约 10 秒后返回奖励。按空格或 Esc 可以跳过。演出中有短暂的高对比闪光，可在设置中关闭斩杀或调整默认 80 点的伤害门槛。

## 95 张牌的战斗演出

《七星》随实际命中逐颗亮起，第七击落下星柱。《宇宙冷漠》让陨石沿气泡滑开。《所向无敌》的前半罩会覆盖到王座前方。右键能量球或星辰仪能调节特效，拖动可移位，滚轮可缩放。

![中子星神盾、黑洞和流星雨等六种战斗演出](docs/previews/02-Combat.jpg)

联机时只自动显示自己的表情，悬停可查看队友。本版适配 Windows 游戏版 v0.115.0。跨机 Steam 实战仍待验证。

<details>
<summary>展开更多实机图，查看招式、遗物、剧情和仆从</summary>

![储君的四种出招](docs/previews/03-Attacks.jpg)

| 遗物和能量图标 | 时间线插画 |
| --- | --- |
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

语音使用 BreezeBlue 合成，ASTRA 选用 Lindstrom，千问选用灵动汐语。游戏运行时读取本地音源。

[构建说明](docs/BUILD.md) · [C#](src/) · [Godot 脚本、着色器与场景](godot/) · [模块清单](manifests/) · [完整制作与致谢](docs/CREDITS.txt)

原创代码采用 [MIT 许可](LICENSE)，包括 C#、GDScript、着色器及构建脚本。美术、音频、剧情、游戏资源及第三方内容不在 MIT 授权范围内。本模组的卡面插画和角色特写按 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.zh-hans) 共享。角色原案允许署名的非商业再创作。

ASTRA 娘与其余 AI 娘原案来自 ZipZipPipe，大肥鱼基于上善无形的鲸鱼娘。画风参考魔芋板栗的[二创 MV](https://www.bilibili.com/video/BV1DJnZ6TEmE/)，灵感来自米浴的[工坊作品](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540)。部分音效采样来自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds) 和 [RPG Audio](https://kenney.nl/assets/rpg-audio)，原样本采用 CC0 1.0。以上作者均未参与本模组制作。

樱庭晓负责创意、最终拍板与实机测试。选人立绘和斩杀中的人物动画由可灵 4.5 辅助制作。插画由 AI 工具生成，再经挑选、修整与合成。感谢 GPT-6.3 Astra 和 Gemini 4 Carbon 参与编程、动画、特效和打包。本模组为非官方、非商业同人作品。
