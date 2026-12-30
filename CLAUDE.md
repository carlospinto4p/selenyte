# CLAUDE.md: selenyte

## Project Overview

Selenyte is the shared base for several 3D games made with Claude. It is a
layer on top of **Godot 4.8** in typed GDScript, not a modified copy of Godot.
It uses the Forward+ renderer and Jolt physics.

What the games share is in `addons/selenyte/`, the folder a game copies. It
adds its own default controls when the game starts.

## Commands

| Task | Command, from the project folder |
|------|---------|
| Open the test scene | `godot --path .` |
| Open the editor | `godot --path . --editor` |
| Run the tests | `godot --headless --fixed-fps 60 --path . --script res://tests/run.gd` |
| Format and lint the scripts | `uvx pre-commit run --all-files` |

On a fresh clone, or after adding a file with a `class_name`, run
`godot --headless --path . --import` once before the tests.

## Layout

| Path | Holds |
|------|-------|
| `addons/selenyte/third_person_character.tscn` | The character: walk, run, jump, slopes. |
| `addons/selenyte/follow_camera.gd` | The camera that follows it. |
| `addons/selenyte/default_input.gd` | The default keys and gamepad inputs. |
| `demo/` | A small scene to try the engine in. |
| `icon/icon.svg` | The icon. |
| `tests/run.gd` | All tests. |
| `roadmap.md` | What to build, and in what order. |
