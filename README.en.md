# Astra · Regent skin for Slay the Spire 2

[简体中文](README.md) · **[Download v0.6.2 for Windows](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.2/AstraRegent-0.6.2.zip)** · [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [Watch the trailer](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.6.0/AstraRegent-0.6.0-Trailer.mp4) · [Release notes](docs/CHANGELOG-0.6.2.txt) · [Build from source](docs/BUILD.md)

A cosmetic overhaul of the Regent by **樱庭晓 (Sakuraba-Akatsuki)**. No required mods. Cards, combat rules and rewards are unchanged. Pick the Regent and tap the astrolabe in Astra's hand.

![Astra's interactive portrait and bilingual captions](docs/previews/14-Regent.jpg)

## 0.6.2 · Star Wings and Void Form

- **Star Wings** connect at 6 Stars and unfurl the first time you reach 12. Hover over a card to preview its cost. Spent starlight flows back to Astra’s hand. You can disable the wings separately in combat effects settings.
- **Void Form** lifts Astra from the Moon Throne to summon a temple. She returns as stardust and uses a short gesture on later casts. Classic retains its seated pose and gains the same temple, Void colors and charge display.
- **Qwen** gains 16 short shop lines. Solo defeats have three possible farewells and a stardust sound. Revivals skip the farewell.
- **Alt + U** opens or closes settings. **Ctrl + U** toggles the selection dial. Fixed a missing interactive portrait when Skin Changer loads first. Adjusted the placement of settings and Skin Changer controls to reduce overlap with ArkUI, the dial and the wardrobe.

**main menu fix**  The sky and ringed planet now appear with RitsuLib menu scrolling enabled. Choose All characters. Short menus use the horizontal row and long menus keep the scrollable list.

**Astrolabe**  Supports Skin Changer and extended rosters. For more than eight visible character buttons, use the arrows or scroll over a portrait to change pages.

**Using ArkUI**  Under Settings → Astra → Scenes, choose the map, shop, merchant, rest site, rewards and events independently. Turn off Astra’s map for the ArkUI map while keeping Qwen’s shop. When both are off, the original scene or another installed skin remains. To keep Astra’s astrolabe, disable ArkUI’s roster skin and restart.

## 0.6.0 · A new interface

**The default is Regent only.** Press **Shift + U** to switch to All characters for the cloud stairway and five mode entrances in the trailer. You can also choose the scope in the interface theme settings. U toggles the theme. Existing preferences are kept.

- A new main menu, character selector, HUD, pause and settings screens. Mix character models, card art and frames. Toggle the map, shop, merchant, campsite, loot and event themes individually.
- Each act has its own sky. Gold marks the current room and teal marks reachable exits. Choose the soft effects preset for still scenery.
- Scrollable event journal, large loot previews, skippable chest opening, lakeside campsites and a dragon-fired forge.
- Optional Skin Changer integration, improvements to asset loading and fixes for stale card art and titles, map legend movement and chest ghosting.

| Act I map | Settings |
| --- | --- |
| ![Cloud dragon and route markers](docs/previews/16-StarMap.jpg) | ![Module and scene controls](docs/previews/15-Settings.jpg) |

## Hear Astra speak

Solo play includes **English voice acting** with bilingual captions. The selection model has lip sync. Touch her astrolabe, horns, face, wings or tail. Wait for each wing reply before tapping again to hear all six, or tap a cheek three times quickly.

Regular battle chatter defaults to 30%, with a minimum interval of 12 seconds and up to three lines per minute. Critical health and boss phase reactions take priority. Finishers keep their original effects. Open Sound effects to adjust voice volume, frequency and captions.

## Qwen's shop

| A welcome at the door | A look at the shelves |
| --- | --- |
| ![Qwen welcomes Astra](docs/previews/17-Counter.jpg) | ![Cards behind the fan](docs/previews/18-Qwen.jpg) |

Qwen speaks Chinese and Astra replies in English. Each solo visit with Astra rolls once for one of three stories. Otherwise Qwen draws from 16 short lines to welcome you, show the shelves, acknowledge the first purchase and say goodbye. Reopening the shelves never rerolls the story. Leaving without buying skips the sale line. Other heroes can hear Qwen when the theme applies to all characters.

## Appearance and effects

Choose Classic, Moon Throne HD or the original Regent as your combat model. Pick artwork and frames independently. The combat effects menu controls finisher speed, damage threshold and report duration. Settings are also accessible from pause.

## Install

Subscribe on Steam Workshop or download `AstraRegent-0.6.2.zip` above. The GitHub *Code → Download ZIP* archive contains source files only.

1. Quit the game. Move any old Astra folders outside the game’s `mods` directory for safekeeping.
2. Extract the download and copy the four folders inside `mods` to `Slay the Spire 2/mods/`. Check that you have `mods/AstraRegent/AstraRegent.json`.
3. Enable the modules you want, restart the game and choose the Regent. Use a single copy of each module and only one full Regent replacement at a time.

[Detailed setup guide in Chinese](docs/INSTALL.txt) · [SHA-256](docs/SHA256SUMS.txt) · [Releases](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

**Replace all four folders together. The text module now has a DLL.** Tested in solo play on Windows v0.115.0. Live Steam multiplayer remains unverified.

## Two skies for each card

Right-click Defend and use the arrows at the top to cycle through **Stellar Moment** (default), **Star Scroll HD** and the original art. Each illustrated set covers 91 Regent cards, Sovereign Blade and three Minion cards.

![Stellar Moment and Star Scroll HD](docs/previews/05-Cards.jpg)

Enable UI icons and select the first frame style to see rarity frames and silver borders on 66 Colorless cards. Colorless cards keep their original art.

![Rarity and Colorless frames](docs/previews/06-Frames.jpg)

## Two solo finishers

Clear a room with a qualifying attack to trigger a finisher. Eighteen celestial Attack cards and Black Hole bring down a star on a cosmic game board. Other qualifying attacks summon Sovereign Blade. The damage threshold defaults to 80.

![Animated battle report on the throne](docs/previews/04-Finisher.jpg)

The report shows the card, total damage, overkill and turn count. It closes after about ten seconds by default. Press Space or Esc to skip. The finishers contain brief high-contrast flashes. You can turn them off or change the threshold in settings.

## Combat

Seven Stars lights up with each hit. A pillar of starlight comes down on the seventh. Meteors glance off the bubble in Cosmic Indifference, and the front of the shield in I Am Invincible now wraps around the throne. Right-click the energy orb or star counter to adjust effects, drag to move and scroll to resize.

![Six combat effects](docs/previews/02-Combat.jpg)

In co-op, hover to see a teammate’s portrait. This release targets Windows v0.115.0. Online Steam play across separate computers remains unverified.

## Four independent modules

| Module | Content |
| --- | --- |
| [AstraRegent](src/AstraRegent/) | Character select, portraits, combat, shops, rest sites, UI, cut-ins and two solo finishers |
| [AstraRegentCards](src/AstraRegentCards/) | Two sets of 95 illustrations and a style selector |
| [AstraRegentIcons](src/AstraRegentIcons/) | Ten relics, energy symbols and seven Epoch illustrations |
| [AstraRegentText](godot/AstraRegentText/) | Character descriptions, dialogue and seven Epoch stories in Simplified Chinese |

## Code and credits

Voices were synthesized with BreezeBlue using Lindstrom for Astra and 灵动汐语 for Qwen. The mod uses local recordings.

[Build instructions](docs/BUILD.md) · [C#](src/) · [Godot](godot/) · [Full credits and asset terms](docs/CREDITS.txt)

The [MIT License](LICENSE) applies to the original C#, GDScript, shader code and build scripts. Art, sound, story text, game resources and third-party materials are outside its scope. The mod’s card illustrations and character cut-ins are shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

Original concepts by ZipZipPipe and 上善无形. Art direction draws on [魔芋板栗’s fan video](https://www.bilibili.com/video/BV1DJnZ6TEmE/). Thanks to 米浴 for [the Workshop inspiration](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540) and Kenney for CC0 audio samples. These creators did not participate in making the mod.

樱庭晓 led the concept, selection, final decisions and playtesting. Kling 4.5 assisted with character animation for the selection screen and finishers. AI-generated illustrations were selected, retouched and composited for the mod. Special thanks to GPT-6.3 Astra and Gemini 4 Carbon for help with programming, animation, effects and packaging. This is an unofficial, noncommercial fan project.
