# Astra · Regent skin for Slay the Spire 2

[简体中文](README.md) · **[Download v0.4.2 for Windows](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases/download/v0.4.2/AstraRegent-0.4.2.zip)** · [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3854831271) · [Release notes](docs/CHANGELOG-0.4.2.txt) · [Build from source](docs/BUILD.md)

> “This anomaly is missing from my star chart.”

![Astra on the character selection screen](docs/previews/01-Astra.jpg)

Astra is a cosmetic overhaul of the Regent by **樱庭晓 (Sakuraba-Akatsuki)**. No other mods are required. Gameplay and card values stay the same.

## 0.4.2 · Moon Throne HD, character selection and card fixes

This update keeps version 0.4.2. If you installed the first build, let Steam update it or download the new archive above. The matching source is [v0.4.2-moonlight](https://github.com/Sakuraba-Akatsuki/AstraRegent/tree/v0.4.2-moonlight).

- Colorless Powers and other cards without unique animations now keep Astra on her HD throne. When an attack costs her HP, she recoils, spreads her wings and raises her arm. Consecutive hits flow into one another.
- Astra keeps her throne in the shop. At rest sites she sits on a log, watches a spark in her palm and folds her wings. Both scenes retain their own appearance toggles.

- Switching to another character or Random hides Astra's appearance and finisher controls.
- On the solo character screen, click [Hide](docs/previews/11-Speed-Select.png) beside Appearance to collapse the controls. Click [Show controls](docs/previews/13-Show-Controls.png) to restore them. Your preference is saved and the portrait stays animated.
- Fixed Astra's frames, titles and decorations appearing over another character's cards in a later run. Card previews also refresh their text and costs when the displayed card changes. The existing silver frame behavior for Colorless cards stays the same.

[Full 0.4.2 release notes](docs/CHANGELOG-0.4.2.txt)

## 0.4.1 · Finisher speed and model fix

Choose **1×, 1.25× or 1.5×** [below the character description](docs/previews/11-Speed-Select.png). During a solo run, click [Finisher to the left of the map](docs/previews/12-Speed-Battle.png). Pick a speed, click elsewhere or press Esc to close the controls. Your choice saves automatically and applies to the next finisher.

For the full animation with a shorter wait, keep **1×** and change the results timer from 10 to **3 seconds** in Game Settings. You can choose any duration from 2 to 10 seconds. This update also fixes a brief switch to the Classic model when finishing or skipping a cutscene with Moon Throne HD. [Release notes](docs/CHANGELOG-0.4.1.txt)

## 0.4.0 · Moon Throne HD

Select the Regent to see Astra’s animated portrait. Use the **Appearance** arrows to choose a battle model, card art and frames independently. Click the thumbnail for a larger preview. The game saves each choice automatically.

| Appearance | Choices |
| --- | --- |
| Battle model | Classic, Moon Throne HD, original Regent |
| Card art | Stellar Moment, Star Scroll HD, original art |
| Card frame | Midnight Indigo, Moon Silver, original frame |

Moon Throne HD gives Astra a side-facing seat on a crescent throne. Play Big Bang to see her take flight, glide and fold her wings as she lands.

**0.4.0 update · Stardust**  On defeat, Astra closes her eyes and dissolves into stardust. Her empty throne fades a moment later. Turn off Defeat effects to leave the throne in place. Classic retains its existing animation. You can update from the initial 0.4.0 build without changing your appearance settings.

## Install

Subscribe on Steam Workshop or download `AstraRegent-0.4.2.zip` above (382.4 MB). The GitHub *Code → Download ZIP* archive contains source files only.

1. Quit the game. Move any old Astra folders outside the game’s `mods` directory for safekeeping.
2. Extract the download and copy the four folders inside `mods` to `Slay the Spire 2/mods/`. Check that you have `mods/AstraRegent/AstraRegent.json`.
3. Enable the modules you want, restart the game and choose the Regent. Use a single copy of each module and only one full Regent replacement at a time.

[Detailed setup guide in Chinese](docs/INSTALL.txt) · [SHA-256](docs/SHA256SUMS.txt) · [Releases](https://github.com/Sakuraba-Akatsuki/AstraRegent/releases)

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

[Build instructions](docs/BUILD.md) · [C#](src/) · [Godot](godot/) · [Full credits and asset terms](docs/CREDITS.txt)

The [MIT License](LICENSE) applies to the original C#, GDScript, shader code and build scripts. Art, sound, story text, game resources and third-party materials are outside its scope. The mod’s card illustrations and character cut-ins are shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

Original concepts by ZipZipPipe and 上善无形. Art direction draws on [魔芋板栗’s fan video](https://www.bilibili.com/video/BV1DJnZ6TEmE/). Thanks to 米浴 for [the Workshop inspiration](https://steamcommunity.com/sharedfiles/filedetails/?id=3841341540) and Kenney for CC0 audio samples. These creators did not participate in making the mod.

樱庭晓 led the concept, selection, final decisions and playtesting. Kling 4.5 assisted with character animation for the selection screen and finishers. AI-generated illustrations were selected, retouched and composited for the mod. Special thanks to GPT-6.3 Astra and Gemini 4 Carbon for help with programming, animation, effects and packaging. This is an unofficial, noncommercial fan project.
