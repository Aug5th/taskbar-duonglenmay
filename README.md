# Đường Lên Mây (Road to the Clouds)

An idle cultivation RPG that lives on the Windows taskbar. A team of three heroes fights its way through
the scenes on its own while you work; you look in to change gems, train, pick skills and brew pills.

- 6 chapters of 10 scenes: Morning, Night, Desert, Ocean, Forest and Volcano, each scene with its own boss that fights in stages
- 6 heroes, 3 in battle at a time, each with a skill tree and two Ultimates
- Gems instead of gear: six slots per hero, eight sets, one to six stars; enhance, merge, form a team in one click, and look up on the map which scene drops what
- Secret realms, a herb garden, alchemy and realm breakthroughs
- Hidden treasures ranked on an ancient stele
- Spirit pets: 6 species hatched from boss eggs, each with its own skill, talents and team passive; rare bloodlines to hunt
- An endless tower after the last boss: a new land and law every 10 floors, one-time boss boxes, a record to beat
- Rewards for up to 8 hours away
- English and Vietnamese

## Requirements

- Windows
- Godot 4.8 (standard build, no C#)
- To export: the Godot 4.8 export templates

## Run

Double-click `Choi.bat`, or:

```powershell
godot --path .
```

The path to Godot is set at the top of `Choi.bat` and `Build.bat`; change it if yours is elsewhere.

Saves are in `%APPDATA%\Godot\app_userdata\RoadToTheClouds`.

## Build

Quit the running game, then run `Build.bat`. It writes `build/DuongLenMay.exe`. The `build` folder is not committed.

## Test

```powershell
godot --headless --path . --script res://tests/sim_test.gd -- --only=logic
godot --headless --path . --script res://tests/fist_test.gd
godot --headless --path . --script res://tests/ui_test.gd -- --profile=uitest
godot --headless --path . --script res://tests/menu_test.gd -- --saves=menutest
```

Each one ends with `RESULT: OK`. The `--profile` and `--saves` options keep the tests away from your real save.

| Script | What it does |
| --- | --- |
| `sim_test.gd` | Game rules. Without `--only`, it also runs long balance simulations. |
| `fist_test.gd` | Mechanics of Tie Gu, the body cultivator |
| `ui_test.gd`, `menu_test.gd` | Panels, main menu and save slots |
| `drag_test.gd` | Window dragging. Needs a real screen and `-- --profile=dragtest`. |
| `campaign.gd` | Measures how long each scene takes; use it when changing balance |

For trying things out, the game takes options after `--`, such as `--profile=test --start=11,1,1` to jump to
scene 2-1 on a separate save. The full list is at the top of `scripts/main.gd`.

## Project layout

| Path | Contents |
| --- | --- |
| `scripts/main.gd` | Entry point: connects state, battle, UI and window |
| `scripts/state.gd` | Player progress, gems worn and in the bag, saving and loading |
| `scripts/battle_sim.gd` | Battle rules, with no drawing |
| `scripts/battle_view.gd` | Draws the battle |
| `scripts/ui.gd`, `scripts/menu.gd` | Panels and main menu |
| `scripts/data.gd` | Balance numbers, heroes, enemies |
| `scripts/gems.gd` | Gems: stats, sets, where each one drops, merging, turning old gear into gems |
| `scripts/skills.gd`, `legacy.gd`, `relics.gd`, `alchemy.gd`, `companions.gd` | Skills, Ultimates, treasures, secret realms and pills, spirit pets |
| `scripts/*_art.gd`, `scripts/sprites.gd` | Pixel art, stored as code |
| `localization/localization.xlsx` | All in-game text, one column per language |
| `audio/` | Music and sound effects |
| `tests/` | Test and simulation scripts |

## Conventions

- Comments and identifiers are in English. Comment only what the code does not say by itself.
- In-game text never goes in code: add a row to `localization.xlsx` and use `Loc.t("TEXT_ID")`.
