<img src="icon/icon.svg" width="96" alt="">

# Selenyte

A shared base for 3D games, built as a layer on top of
[Godot 4.8](https://godotengine.org/).

It has just started. Today it holds a third-person character, a camera that
follows it, sounds, a menu, and a small game to try them in.

## Try it

With Godot 4.8 installed, from this folder:

```bash
godot --headless --path . --import   # once, after cloning
godot --path .                       # play the demo
godot --headless --fixed-fps 60 --path . --script res://tests/run.gd   # run the tests
godot --headless --fixed-fps 60 --path . --script res://tests/demo.gd   # play the demo by itself
addons/selenyte/testing/run_in_window.sh res://tests/window.gd   # mouse, pictures and speed
```

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Run | Shift | Left shoulder button |
| Jump | Space | Bottom button (A) |
| Menu | Escape | Start |

In the demo, collect the six crystals and reach the exit in 60 seconds. R starts
again.

## Make a game

```bash
scripts/new_game.sh ../my_game "My Game"
```

The new game has a floor, the character and its camera, a menu, tests that pass, and a
`CLAUDE.md`, so that Claude can build on it from prompts. To change things by
hand, open it in the Godot editor: `godot --path ../my_game --editor`.

The game has its own copy of Selenyte. To bring it to the newest version:

```bash
scripts/update_game.sh ../my_game           # show what would change
scripts/update_game.sh ../my_game --apply   # do it
```

A version number after the folder picks that version, older ones too. What the
game changed inside `addons/selenyte/` is lost, and the first command lists it.

## Use it in a game that exists

1. Put it in with `scripts/update_game.sh <game folder> --apply`.
2. Add `third_person_character.tscn` to a scene. Replace what is under its
   `Model` node with the game's own model, and put the names of its animations in
   the `Animation` node.
3. Add a `Camera3D` with the script `follow_camera.gd`, and set its `target` to
   the character.
4. Add `menu/game_menu.tscn`. It pauses the game, shows its controls and frees
   the mouse. Connect `restarted`, or turn off `can_restart`, and call `show_end`
   when the game is won or lost. `more_controls` adds the game's own controls to
   the list.
5. Turn on Physics > Common > Physics Interpolation in the project settings.
   Without it, movement is less smooth on screens faster than 60 Hz.

## Use a model from Blender

```bash
addons/selenyte/models/blend_to_gltf.sh ~/models/hero.blend models/hero.glb
```

This exports the model as glTF and imports it into Godot. It needs
[Blender](https://www.blender.org/).

- Model in metres, standing on 0, with the front towards Blender's front view
  (-Y). It then faces where the character walks.
- Modifiers become real geometry, and animations keep their names.
- Shape keys, cameras and lights are left out.
- Keep the `.blend` outside the project, or in a folder with an empty file named
  `.gdignore`.

## Test a game

Write a script that extends `PlayTest`, with a method for each test whose name
starts with `test_`. It can press keys and gamepad buttons, move the sticks and
the mouse, save pictures and measure how long a frame takes. `tests/run.gd` and
`tests/window.gd` are examples.

The mouse and the pictures need a window. `run_in_window.sh` opens one that
nobody sees. It needs Linux and [cage](https://github.com/cage-kiosk/cage).

## The figure

The character is the mannequin of the
[Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html)
by Quaternius, under CC0. It has 46 animations. Selenyte uses five, and a game can
play the others, such as `Roll`, `Swim_Fwd` or `Sword_Attack`.

## Change a sound

The players are under the character's `Sounds` node: give one another stream.
The sounds that come with Selenyte are made by `scripts/make_sounds.py`.

## Change a control

To change a control, define its action in the game's input map. The names are
in `default_input.gd`.
