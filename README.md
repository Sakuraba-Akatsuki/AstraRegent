# Astra 星穹龙姬

[English](README.en.md) · **[下载 0.4.2 四合一手装包](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.4.2/AstraRegent-0.4.2.zip)** · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [更新公告](docs/CHANGELOG-0.4.2.txt) · [开发与构建](docs/BUILD.md)

> “这份异常样本，尚未收录进我的星图。”

![星穹龙姬在储君选角界面展开星图](docs/previews/01-Astra.jpg)

《杀戮尖塔 2》储君外观模组，作者 **樱庭晓**。无需前置模组，玩法与数值保持原样。在模组列表启用 `AstraRegent`，重启游戏，选择储君就能见到她。

## 0.4.2 · 月辉王座动作、选人界面与跨局卡面修复

补充更新沿用 0.4.2 版本号。已安装首版的玩家请等待工坊更新，或重新下载上方手装包。对应源码为 [v0.4.2-moonlight](https://github.com/Sakuraba-Akatsuki/AstraRegent/tree/v0.4.2-moonlight)。

- 月辉王座 HD 打出无色能力牌和其他没有专属动作的牌时，不再闪回经典模型。受击掉血后龙姬会后仰、振翼、抬臂护身，连续受击时动作衔接。
- 商店沿用高背王座。休息时，龙姬坐在原木上，睁眼托起星火，再收翼抬头。商店和休息处可以分别关闭外观。

- 换角色或选择随机时，Astra 的外观、预览和斩杀速度控件会一起隐藏。
- 单人选人时，点[「外观搭配」旁的「隐藏」](docs/previews/11-Speed-Select.png)收起控件。点[「外观与调速」](docs/previews/13-Show-Controls.png)恢复。收起状态会保存，立绘继续播放。
- 修复使用 Astra 后改玩其他角色时，旧卡框、标题和装饰可能叠到新牌上的问题。换牌预览也会同步更新标题、费用和描述。无色牌保留原插画和既有银白框规则。

[0.4.2 完整公告](docs/CHANGELOG-0.4.2.txt)

## 0.4.1 · 斩杀调速与回场修复

在[选人页的角色介绍下方](docs/previews/11-Speed-Select.png)选 **1×、1.25× 或 1.5×**。单人局内点[地图左侧的「斩杀」](docs/previews/12-Speed-Battle.png)也能调速。选完自动收起，点别处或按 Esc 也能收起。设置自动保存，下次斩杀生效。

想看完整动作，又想早些回到奖励界面，可以保留 **1×**，在游戏设置里将战报从 10 秒调到 **3 秒**，可选范围为 2～10 秒。此次还修复了斩杀结束或手动跳过时月辉王座 HD 短暂闪回经典模型的问题。[完整更新公告](docs/CHANGELOG-0.4.1.txt)

## 0.4.0 · 月辉王座

选中储君后，Astra 会在星仪前眨眼、舒展双翼。点「外观搭配」的箭头分别切换模型、卡面和卡框，点缩略图放大预览。每项选择自动保存。

| 外观 | 可选样式 |
| --- | --- |
| 战斗模型 | 工坊经典、月辉王座 HD、原版储君 |
| 卡面 | 星穹一瞬、星穹绘卷·高清、储君原版 |
| 卡框 | 星夜靛蓝、月白星银、储君原版 |

选「月辉王座 HD」，可以看到龙姬侧坐时的抬手和收指。打出《大爆炸》，她会离座、腾空滑翔，再收翼落回王座。

**0.4.0 补充更新 · 星尘消散**　使用月辉王座 HD 阵亡时，Astra 收翼垂眸，人物和王座先后化作星尘。关闭「战败演出」后会留下空座。工坊经典保留原动画。已安装 0.4.0 初版的玩家也可直接更新，无需重设外观。

## 安装与升级

**工坊订阅和手动安装任选一种。** 已订阅工坊的玩家无需再下载 ZIP。手动安装请下载上方的 `AstraRegent-0.4.2.zip`（382.4 MB）。GitHub 的 *Code → Download ZIP* 只提供源码。

1. 完全退出游戏。升级时先把同名旧模块移出游戏的 `mods` 目录备份。
2. 解压手装包，将其中 `mods` 下的四个文件夹复制到 `Slay the Spire 2/mods/`，避免多套一层 `mods`。
3. 在游戏的模组列表中勾选需要的模块，完全退出并重启。同名模块只开一个来源，储君全替换皮肤只开一款。

[完整安装与回退说明](docs/INSTALL.txt) · [SHA-256 校验值](docs/SHA256SUMS.txt) · [所有版本](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

## 同一张牌，两片星空

喜欢一眼看清招式，可以用默认的 **星穹一瞬**。想看更多背景细节，可以换成 **星穹绘卷·高清**。两套插画各有 95 幅。右键手里的《防御》，点击详情顶部「整套卡面」旁的小箭头，就能在两套插画和储君原版之间切换。

![星穹一瞬与星穹绘卷高清版的四张同牌对照](docs/previews/05-Cards.jpg)

卡框和插画可以分开选。开启主包「界面图标」，把「储君卡框配色」设为「星夜靛蓝」，即可看到六档稀有度卡框。66 张无色牌使用银白框，保留原插画。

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

[构建说明](docs/BUILD.md) · [C#](src/) · [Godot 脚本、着色器与场景](godot/) · [模块清单](manifests/) · [完整制作与致谢](docs/CREDITS.txt)

原创代码采用 [MIT 许可](LICENSE)，包括 C#、GDScript、着色器及构建脚本。美术、音频、剧情、游戏资源及第三方内容不在 MIT 授权范围内。本模组的卡面插画和角色特写按 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.zh-hans) 共享。角色原案允许署名的非商业再创作。

ASTRA 娘与其余 AI 娘原案来自 ZipZipPipe，大肥鱼基于上善无形的鲸鱼娘。画风参考魔芋板栗的[二创 MV](https://www.bilibili.com/video/BV1DJnZ6TEmE/)，灵感来自米浴的[工坊作品](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540)。部分音效采样来自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds) 和 [RPG Audio](https://kenney.nl/assets/rpg-audio)，原样本采用 CC0 1.0。以上作者均未参与本模组制作。

樱庭晓负责创意、最终拍板与实机测试。选人立绘和斩杀中的人物动画由可灵 4.5 辅助制作。插画由 AI 工具生成，再经挑选、修整与合成。感谢 GPT-6.3 Astra 和 Gemini 4 Carbon 参与编程、动画、特效和打包。本模组为非官方、非商业同人作品。
