# CLAUDE.md: GAME_NAME

## Project Overview

GAME_NAME is a 3D game on **Godot 4.8** in typed GDScript, with the Forward+
renderer and Jolt physics. It is built by prompting Claude. The person changes
things by hand in the Godot editor, where every `@export` value of a script can
be edited.

`addons/selenyte/` is a copy of [Selenyte](https://github.com/carlospinto4p/selenyte),
the base that several games share. Its version is in `addons/selenyte/version.txt`.
An update replaces the whole folder, so a change made there is lost: make it in
Selenyte, or extend its scripts and scenes from the game.

## Commands

| Task | Command, from the project folder |
|------|---------|
| Play | `godot --path .` |
| Open the editor | `godot --path . --editor` |
| Run the tests | `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd` |
| Run the tests with some text in their name | the same, with ` -- --only=<text>` at the end |
| Take pictures and measure the speed | `addons/selenyte/testing/run_in_window.sh res://tests/window.gd` |
| Turn a Blender file into a model | `addons/selenyte/models/blend_to_gltf.sh <model.blend> <folder/model.glb>` |
| Install the hook that checks each commit | `uvx pre-commit@4.6.2 install`, once after cloning |
| Format and lint the scripts | `uvx pre-commit@4.6.2 run --all-files` |
| Update Selenyte, from its own folder | `scripts/update_game.sh <this folder> [version] [--apply]` |

On a fresh clone, or after adding a file with a `class_name`, run
`godot --headless --path . --import` once before the tests.

## Layout

| Path | Holds |
|------|-------|
| `main.tscn` | The first scene: a floor, the character, its camera and the menu. |
| `addons/selenyte/` | The character, camera, controls, enemies, a boss, items, magic, experience, doors, platforms, saving, sounds, menu, tests and Blender import. |
| `addons/selenyte/character/mannequin.glb` | The figure. Its other animations, such as `Dance` and `Swim_Fwd`, are free to use. |
| `changelog.md` | What changed in each version. `.claude/rules/committing.md` says when to add an entry. |
| `backlog.md`, `roadmap.md` | What is left to do, and in what order. |
| `tests/run.gd` | The tests that need no window. |
| `tests/window.gd` | Pictures and speed. |
