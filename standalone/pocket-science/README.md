# Pocket Science

A pool roguelike where your chalk has to last nine tables. Line up a combination, aim for the glowing pocket, and leave the 8-ball for last. If a shot starts to go sideways, pause it mid-roll and drop a portal in the ball’s path.

**[Android APK](https://github.com/jordanbenjaminmitchell/pocket-science/releases/download/v1.54/PocketScience.apk) · [Windows ZIP](https://github.com/jordanbenjaminmitchell/pocket-science/releases/download/v1.54/PocketScience-Windows.zip)** · [Release notes for 1.54](../../releases/tag/v1.54) · [Latest release](../../releases/latest)

On Android 7 or newer, open the APK on a 64-bit phone. On Windows, extract the ZIP and run `PocketScience.exe`. Keep the `.pck` file beside it.

## How a run works

Choose a cue and try to beat the target on each of nine tables. The game draws from 26 boards, including a triangle and an L-shaped table. The Clockwork Table comes fifth and the Grand Final comes ninth. Win to unlock the next Handicap, or keep playing in endless mode.

**Chalk** carries over between tables. Start with five. Each shot after the break costs one, and a scratch costs two. Clearing a table gives you one back. The Pro Shop sells extra chalk for $2, then $3, then $4, and so on.

**The 8-ball** costs two chalk and 15% of the table’s target if you sink it early, unless an Element changes the rule. Once it’s the only ball left, it’s safe.

### Between tables

Visit the Pro Shop to change your rack or buy upgrades.

- **Elements** change the rules for the run. Choose up to six from a pool of 100.
- **Isotopes** give one ball a lasting upgrade.
- **Catalysts** let you alter the table while aiming or during a paused shot. They recharge each table.
- **Exotic balls** have their own point values. You can also remove a ball from your rack, except the 8.

### Scoring

Each ball scores as it sinks: **value × Chain × Heat**.

- **Value:** 10 + 2 × the ball's number (the 1-ball is worth 12, the 15-ball 40).
- **Chain:** starts at 1 every shot and rises as balls sink, so the last ball of a big shot scores most.
- **Heat:** lasts the whole table and adds +0.5× per point. Every ball after the first in a shot adds 1 Heat (a single sink keeps your Heat, a double adds 1, a triple 2), and a miss halves it. Reach 3 Heat to catch fire.
- **Hot pocket:** the glowing pocket scores ×2.

Bouncing off cushions or balls earns nothing by itself. Only an Element, an Isotope or a table's own rule makes contact count. Tap or hover any highlighted word in the game for a one-line definition.

### The prediction line

- **White line:** the cue ball's path, with a ring where it meets the object ball.
- **Coloured line:** after contact, the line takes the colour of the ball you hit. Bold with a **gold ring** means it is going in. Dashed means it may rattle.
- **Blue dashes:** where the cue ball goes after contact, including spin.
- **Settings → Prediction lines → All balls** simulates the whole shot and shows where every ball will land.

No table ever hides or bends the line. Tables that curve a ball's path draw the real curve as well.

## Pausing a shot

Press **P** (or the Pause button on a phone) while the balls roll and the shot freezes. While it's paused:

- The prediction shows exactly where every ball will go from that moment.
- Catalysts such as **Impulse**, **Force Field** and **Superposition** change the shot, and posts and portals can be placed too.
- Press **L** (Plan a pause) to lock the prediction, then slide along any ball's predicted line and click to make the shot pause itself when that ball gets there. This works while aiming as well.

Settings can also pause every shot automatically the moment the cue ball first hits a ball.

## Controls

| Action | PC | Phone |
| --- | --- | --- |
| Aim | Mouse; Left/Right to fine-tune, Shift for finer | Drag on the table |
| Shoot | Press on the table, drag back, release | Power slider, then Shoot |
| Spin | Click the cue-ball widget, or W/A/S/D | Tap the cue-ball widget |
| Move the cue ball on the break | H | Ball-in-hand button |
| Fast-forward | Click or Space while balls roll | Tap |
| Pause a shot / play on | P | Pause / Play on button |
| Lock the prediction to plan a pause | L | Plan a pause button |
| Pause | Esc | Back |

Gamepads work too. Every key can be rebound in Settings.

## Building it yourself

You need Godot 4.7.2 with export templates (bundled in `runtime/` on the build PC). Android also needs the Android SDK.

```bash
./run_tests.sh          # every headless test suite
./tools/ci.sh           # tests, an expert simulated player, then both builds (FULL=1 runs all six)
./build_windows.sh      # export/windows/
./build_android.sh      # export/android/PocketScience.apk
./tools/release.sh "What changed"   # bump version, check, build, push and publish a release
```

## Project layout

```
src/sim/      PoolSim: event-ordered, deterministic physics; table layout; racks
src/game/     Catalog (all content), Scorer, RunState (rules and saves), AutoPlayer (simulated player)
src/view/     Table view, guideline, cue, effects; rolling, lit ball shader
src/ui/       HUD widgets, glossary popups, screen layouts, icons
src/audio/    Sound effects and soundtrack
src/main.gd   Game controller: states, input, HUD, tally, shop, screens
tests/        Headless suites: physics, rules, saves, layout, end-to-end flow
tools/        Simulated players for balance, screenshot capture, icon and release scripts
docs/         Playtest reports and plans
```

### How the guide predicts a shot

The guide and the shot use the same physics. `PoolSim` finds the next collision with a ball, cushion, pocket jaw, or bumper, moves the balls to that instant, then calculates what happens next. That’s why the guide can show where a ball will go after contact.

[Notes on the card and ball artwork](docs/CARD_VISUAL_PASS.md)

## Credits and licences

Game design and direction by Jordan Mitchell. Fonts are under the SIL Open Font License and the engine is MIT-licensed. See `licenses/`. The game's own code, art and music are © Jordan Mitchell, all rights reserved.
