# Demon Followers

The demons in your party follow you on the field in *Shin Megami Tensei V: Vengeance*.

This is a fan-made mod and has nothing to do with the makers of the game.

## Features

- Up to 3 demons follow you, in one of 4 formations: Fan, Column, Flank or Vanguard
- Change the size of each demon
- Demons appear with the light or smoke of their race when they join you, after you travel by leyline and after you load a save. Demons you swap out leave in a flash
- Talk to your demons while they follow you. All 275 demons in the game have their own talks in Japanese, English, Korean, Simplified Chinese and Traditional Chinese
- With the mod [Field Free Camera](https://github.com/makiyayoi/field-free-camera) (optional), you can play their motions one by one

## Requirements

- Shin Megami Tensei V: Vengeance (Steam, version 1.0.3a)
- [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (tested with 2026.0453)
- [Yayoi MCM](https://github.com/makiyayoi/yayoi-mcm/releases) 1.0.0 or newer, the settings menu (folder name `yayoi-mcm`)

## Installation

1. Install [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (see its own instructions)
2. Put the `demon-followers` folder into `Project\Content\Paks\~mods\Infinifusion` in the game folder
3. Do the same with the `yayoi-mcm` folder from Yayoi MCM, if you don't have it yet
4. Restart the game

Press F8 on the field (Da'at). If you see **Demon Followers** in the list, it's working.

## Getting started

The mod is off by default, so turn it on first.

1. On the field, press F8 or hold D-pad Right to open Yayoi MCM
2. Select **Demon Followers** and turn on **Enabled**
3. To talk to your demons, also turn on **Talk to Demons**. Then stop and face a demon close to you, and press the button shown with "Talk"

### Settings

| Setting | What it does |
|---|---|
| Enabled | Your demons follow you while this is on |
| Formation | **Fan**: spread out behind you. **Column**: one line. **Flank**: both sides and behind. **Vanguard**: two ahead at the sides, one behind |
| Demon Sizes | The size of each demon, 10 to 500%. The selected demon stands next to you, so that you can see the change |
| Follow Distance | How far apart you all are while walking, 60 to 200% |
| Resume Distance | After you stop, they follow again once you are this far away, 2 to 10 m |
| Summon Effects | The light, smoke and sound when demons start to follow you, when you swap the party, and after leyline travel or loading a save (on at first) |
| Talk to Demons | Talk to a demon that follows you (off at first) |

### Motions in the free camera

You need Field Free Camera for this. Stop near a demon that follows you, start the free camera and bring the demon to the middle of the screen.

| | Keyboard | Gamepad (Xbox names) |
|---|---|---|
| Previous / next motion | Z / X | LB / RB |
| Play again | R | A |
| Back to idle | C | X |

## Updating

Close the game, delete the old `demon-followers` folder and put the new one there. Your settings are in your save data, so you won't lose them.

## Uninstalling

Close the game and delete the `demon-followers` folder from `Project\Content\Paks\~mods\Infinifusion`.

## Good to know

- In narrow places they walk in one line, whatever the formation
- They have no collision, so they won't get in your way
- Very big demons are scaled down so that you can see them properly. Go above 100% if you want them bigger
- Sizes here are separate from the ones in Any Demon Navi
- Demons added by other mods are supported only if they are added through the Infinifusion framework. They follow you, but have no talks

## License

[GPL-3.0-only](LICENSE). Copyright (c) 2026 makiyayoi

The game and everything in it belong to their owners.
