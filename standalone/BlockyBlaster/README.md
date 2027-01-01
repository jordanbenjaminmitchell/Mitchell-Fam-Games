# Blocky Blaster · Standalone 6.5

**[Download Blocky Blaster 6.5 for Android (APK)](https://github.com/jordanbenjaminmitchell/BlockyBlaster/releases/download/v6.5/BlockyBlaster-6.5.apk)** · [Release notes and checksum](https://github.com/jordanbenjaminmitchell/BlockyBlaster/releases/tag/v6.5)

I like that you can have a board that looks completely full and still squeeze a triangle in somewhere. Two triangles can share one square. Clear rows and columns, hit both goals and pick a sticker that changes the next board.

This is the standalone game. The [arcade version](../../suite/docs/blocky-blaster.md) uses the family app’s player profiles and stars.

## How to play

Tap a piece to rotate it, then drag it onto the board. On a touchscreen, the piece floats above your finger. With a mouse, aim at its center.

- Mint outlines and check marks show where the piece fits. Red outlines and crosses mark blocked spaces.
- Gold highlights preview the lines you’ll clear. Pick up your next piece to speed through a chain reaction.
- Tap the score to see how each of your last 40 moves scored. The [scoring guide](Balance.md) covers bonuses and balance tests.

| Mode | Goal |
| --- | --- |
| Kids Adventure | Explore ten boards with unlimited retries. |
| Score Attack | Make the target before running out of moves. |
| Cosmic Rush | Beat the clock across ten stages. |
| Boss Rush | Clear five boss stages in a row. |

Choose Liam, Ezra, Mako, Omi, Opi or Lizzy. Nova is an alternate appearance for Lizzy. Browse the [96 active stickers](Catalog.md).

## Windows

[Windows x64 ZIP for 6.2](https://github.com/jordanbenjaminmitchell/BlockyBlaster/releases/download/v6.2/BlockyBlaster-6.2-Windows.zip) · [6.2 release notes](https://github.com/jordanbenjaminmitchell/BlockyBlaster/releases/tag/v6.2)

For Windows 6.5, run the source project in Godot.

## Build from source

[Download the 6.5 source](https://github.com/jordanbenjaminmitchell/BlockyBlaster/archive/refs/tags/v6.5.zip) · [Block effects](BlockEffects.md) · [Test instructions](Testing.md)

Import project.godot in Godot 4.3 and press F5. Main.tscn opens the game. The rules are in scripts/core and the animated pilots are in crew.

For Android, configure the SDK and JDK in Godot and supply your own signing key via the Android export preset or the Godot Android release environment variables. Keep keys outside the project. Install the matching export templates before running these commands.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-release Android build/BlockyBlaster-6.5.apk
godot --headless --export-release "Windows Desktop" build/BlockyBlaster.exe
```

Bundled font licenses are in [licenses](licenses).

The Windows preset uses icon.ico. Configure rcedit in the Godot editor for Windows resource updates.
