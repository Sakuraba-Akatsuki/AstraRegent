# Astra · Regent skin for Slay the Spire 2

[简体中文](README.md) · **[Download v0.3.5 for Windows](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.3.5/AstraRegent-0.3.5.zip)** · [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [Release notes](docs/CHANGELOG-0.3.5.txt) · [Build from source](docs/BUILD.md)

> “This anomaly is missing from my star chart.”

![Astra on the character selection screen](docs/previews/01-Astra.jpg)

Astra is a cosmetic overhaul of the Regent by **樱庭晓 (Sakuraba-Akatsuki)**. No other mods are required. Gameplay and card values stay the same.

## Install

Subscribe on Steam Workshop or download `AstraRegent-0.3.5.zip` above (297.5 MB). The GitHub *Code → Download ZIP* archive contains source files only.

1. Quit the game. Move any old Astra folders outside the game’s `mods` directory for safekeeping.
2. Extract the download and copy the four folders inside `mods` to `Slay the Spire 2/mods/`. Check that you have `mods/AstraRegent/AstraRegent.json`.
3. Enable the modules you want, restart the game and choose the Regent. Use a single copy of each module and only one full Regent replacement at a time.

[Detailed setup guide in Chinese](docs/INSTALL.txt) · [SHA-256](docs/SHA256SUMS.txt) · [Releases](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

## Two skies for each card

Right-click Defend and use the arrows at the top to cycle through **Stellar Moment** (default), **Star Scroll HD** and the original art. Each illustrated set covers 91 Regent cards, Sovereign Blade and three Minion cards.

![Stellar Moment and Star Scroll HD](docs/previews/05-Cards.jpg)

Enable UI icons and select the first frame style to see rarity frames and silver borders on 66 Colorless cards. Colorless cards keep their original art.

![Rarity and Colorless frames](docs/previews/06-Frames.jpg)

## Combat

Play Black Hole, gain Stars with Venerate, then spend them on Stardust to watch the galaxy spiral back into the black hole. Right-click the energy orb or star counter to adjust effects, drag to move and scroll to resize. The solo finisher defaults to 80 damage. Press Space or Esc to skip it.

![Six combat effects](docs/previews/02-Combat.jpg)

In co-op, hover to see a teammate’s portrait. Version 0.3.5 separates simultaneous Black Holes, softens other players’ effects and keeps Kingly Punch facing the right way during screen shake. Tested with two to four local clients on Windows v0.115.0. Online Steam play across separate computers remains unverified.

## Four independent modules

| Module | Content |
| --- | --- |
| [AstraRegent](src/AstraRegent/) | Character select, portraits, combat, shops, rest sites, UI, cut-ins and a solo finisher |
| [AstraRegentCards](src/AstraRegentCards/) | Two sets of 95 illustrations and a style selector |
| [AstraRegentIcons](src/AstraRegentIcons/) | Ten relics, energy symbols and seven Epoch illustrations |
| [AstraRegentText](godot/AstraRegentText/) | Character descriptions, dialogue and seven Epoch stories in Simplified Chinese |

## Code and credits

[Build instructions](docs/BUILD.md) · [C#](src/) · [Godot](godot/) · [Full credits and asset terms](docs/CREDITS.txt)

The [MIT License](LICENSE) applies to the original C#, GDScript, shader code and build scripts. Art, sound, story text, game resources and third-party materials are outside its scope. The mod’s card illustrations and character cut-ins are shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

Original concepts by ZipZipPipe and 上善无形. Art direction draws on [魔芋板栗’s fan video](https://www.bilibili.com/video/BV1DJnZ6TEmE/). Thanks to 米浴 for [the Workshop inspiration](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540) and Kenney for CC0 audio samples. These creators did not participate in making the mod.

樱庭晓 led the concept, selection, final decisions and playtesting. AI-generated illustrations were selected, retouched and composited for the mod. Special thanks to GPT-6.3 Astra and Gemini 4 Carbon for help with programming, animation, effects and packaging. This is an unofficial, noncommercial fan project.
