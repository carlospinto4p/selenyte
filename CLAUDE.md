# CLAUDE.md: selenyte

## Project Overview

Selenyte is the shared base for several 3D games made with Claude. It is a
layer on top of **Godot 4.8** in typed GDScript, not a modified copy of Godot.
It uses the Forward+ renderer and Jolt physics.

What the games share is in `addons/selenyte/`, the folder a game copies. It
adds its own default controls when the game starts.

The games are built by prompting Claude. The person changes things by hand in the
Godot editor.

## Commands

| Task | Command, from the project folder |
|------|---------|
| Play the demo | `godot --path .` |
| Open the test scene | `godot --path . res://tests/samples/playground.tscn` |
| Open the editor | `godot --path . --editor` |
| Run all the tests that need no window | `tests/all.sh` |
| Run the general tests | `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd` |
| Test the demo by playing it | `godot --headless --fixed-fps 60 --path . --script res://tests/demo.gd` |
| Test how the demo is lost and continued | `godot --headless --fixed-fps 60 --path . --script res://tests/demo_rules.gd` |
| Test the menu and the sounds | `godot --headless --fixed-fps 60 --path . --script res://tests/menu.gd` |
| Test how the figure moves | `godot --headless --fixed-fps 60 --path . --script res://tests/character.gd` |
| Test the fights | `godot --headless --fixed-fps 60 --path . --script res://tests/combat.gd` |
| Test doors, platforms and saving | `godot --headless --fixed-fps 60 --path . --script res://tests/world.gd` |
| Test how enemies find their way | `godot --headless --fixed-fps 60 --path . --script res://tests/paths.gd` |
| Test items and weapons | `godot --headless --fixed-fps 60 --path . --script res://tests/items.gd` |
| Test experience and upgrades | `godot --headless --fixed-fps 60 --path . --script res://tests/progress.gd` |
| Test magic, the boss and the difficulty | `godot --headless --fixed-fps 60 --path . --script res://tests/magic.gd` |
| Run the tests that need a window | `addons/selenyte/testing/run_in_window.sh res://tests/window.gd` |
| Run the tests with some text in their name | any of these, with ` -- --only=<text>` at the end, or ` --only=<text>` for `run_in_window.sh` |
| Turn a Blender file into a model | `addons/selenyte/models/blend_to_gltf.sh <model.blend> <folder/model.glb>` |
| Make the sample model again, after a change to that | `tests/samples/make_model.sh`, then the tests |
| Make the sword's attack in the air again | `godot --headless --path . --script res://scripts/make_sword_dive.gd` |
| Make the sounds again, after a change to them | `uv run --no-project python scripts/make_sounds.py`, then `--import` |
| Make a new game | `scripts/new_game.sh <new folder> "<name>"` |
| Put a version of Selenyte into a game | `scripts/update_game.sh <game folder> [version] [--apply]` |
| Test those two and `starter/` | `tests/starter.sh` |
| Test turning a Blender file into a model | `tests/blend_to_gltf.sh`, which needs Blender |
| Install the hooks that check each commit and test each push | `uvx pre-commit@4.6.2 install`, once after cloning |
| Format and lint the scripts | `uvx pre-commit@4.6.2 run --all-files` |

On a fresh clone, or after adding a file with a `class_name`, run
`godot --headless --path . --import` once before the tests.

## Layout

| Path | Holds |
|------|-------|
| `addons/selenyte/third_person_character.tscn` | The character: walk, run, jump, slopes. |
| `addons/selenyte/follow_camera.gd` | The camera that follows it. |
| `addons/selenyte/default_input.gd` | The default keys and gamepad inputs. |
| `addons/selenyte/character/` | Its figure, with 46 animations, and the licence. |
| `addons/selenyte/character_animation.gd` | Picks and mixes the animations. |
| `addons/selenyte/character_effects.gd`, `burst.gd` | Sparks, dust and the shaking camera. |
| `addons/selenyte/combat/` | Health, blows, enemies, the boss and the difficulty. |
| `addons/selenyte/magic/` | Spells and their mana, and the fireball. |
| `addons/selenyte/world/` | Doors, floor switches, moving platforms, checkpoints and the map for enemies. |
| `addons/selenyte/items/` | Items, the inventory, its screen with the stats, weapons, and the sword and the potion. |
| `addons/selenyte/progress/` | Experience, upgrades, and the screen to choose one. |
| `addons/selenyte/save_game.gd` | Saves a game and brings it back. |
| `addons/selenyte/menu/` | The menu: pause, controls and volume. |
| `addons/selenyte/character_sounds.gd` | Its steps, jumps and landings. |
| `addons/selenyte/models/` | From Blender to Godot. |
| `addons/selenyte/testing/play_test.gd` | The base of every test: input, pictures, speed. |
| `addons/selenyte/testing/run_in_window.sh` | Runs a test in a window nobody sees. |
| `demo/` | A small game: collect the crystals, pass the enemies, defeat the boss, reach the exit in time. Its three levels are in `demo/levels/`. |
| `tests/demo.gd` | Plays the demo from start to end. |
| `tests/demo_rules.gd` | Losing, starting again and continuing the demo. |
| `tests/demo_player.gd` | What those two share: walking, jumping and fighting. |
| `icon/icon.svg` | The icon. |
| `starter/` | What a new game starts from. `GAME_NAME` is filled in. |
| `scripts/make_sword_dive.gd` | Makes the attack in the air from poses of the figure. |
| `scripts/make_sounds.py` | Makes every sound, in the addon and in `demo/`. |
| `tests/all.sh` | Runs every suite in `tests/` that needs no window, four at a time. |
| `tests/blend_to_gltf.sh` | Makes the sample model in a copy of the project and checks it. |
| `tests/character.gd` | The feet, steps, jump and landing of the figure. |
| `tests/combat.gd` | Blows, health and what an enemy does. |
| `tests/world.gd` | Doors, switches, platforms, checkpoints and saving. |
| `tests/paths.gd` | Enemies around walls, through doors and at edges. |
| `tests/items.gd` | Pickups, the inventory, its screen, and fighting with a sword. |
| `tests/progress.gd` | Experience, levels, choosing upgrades and saving them. |
| `tests/magic.gd` | The fireball, the boss, easy and hard, and the stats. |
| `tests/menu.gd` | The menu and the sounds. In a window, the mouse too. |
| `tests/playground_test.gd` | The base of five suites: it opens the test scene and places the player. |
| `tests/run.gd` | The general tests: movement, camera, the test tools and the Blender model. |
| `tests/samples/` | A scene, a model and five suites that fail, skip or leave things behind on purpose, which the tests use. |
| `tests/window.gd` | The mouse test, pictures and speed of the test scene. |
| `roadmap.md` | What to build, and in what order. |
