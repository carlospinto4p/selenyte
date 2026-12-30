# CLAUDE.md: selenyte

## Project Overview

Selenyte is the shared base for several 3D games made with Claude. It is a
layer on top of **Godot 4.8** in typed GDScript, not a modified copy of Godot.
It uses the Forward+ renderer and Jolt physics.

What the games share will go in `addons/selenyte/`, the folder a game copies.
Nothing is there yet.

## Commands

| Task | Command, from the project folder |
|------|---------|
| Open the test scene | `godot --path .` |
| Open the editor | `godot --path . --editor` |
| Run the tests | `godot --headless --path . --script res://tests/run.gd` |
| Format and lint the scripts | `uvx pre-commit run --all-files` |

On a fresh clone, or after adding a file with a `class_name`, run
`godot --headless --path . --import` once before the tests.

## Layout

| Path | Holds |
|------|-------|
| `demo/` | A small scene to try the engine in. |
| `icon/icon.svg` | The icon. |
| `tests/run.gd` | All tests. |
| `roadmap.md` | What to build, and in what order. |
