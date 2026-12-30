<img src="icon/icon.svg" width="96" alt="">

# Selenyte

A shared base for 3D games, built as a layer on top of
[Godot 4.8](https://godotengine.org/).

It has just started. Today it holds a third-person character, a camera that
follows it, enemies to fight, sounds, a menu, and a small game to try them in.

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
| Attack, in the demo | Left mouse button | X |
| Roll, in the demo | Right mouse button | B |
| Menu | Escape | Start |

In the demo, collect the six crystals and reach the exit in 90 seconds, past
three enemies and a door. The flags save the game. R starts again.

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

## Add enemies

1. Turn on `can_attack` in the character, and add `"Attack": &"attack"` to the
   menu's `more_controls`. `can_roll` and `"Roll": &"roll"` add a roll, and
   nothing hits the character during it.
2. Put `combat/enemy.tscn` in the scene. How far it sees and its colour are in the
   enemy. Its health is in its `Health` node, and its blow in `Attack`.
3. Connect the character's `health.died` to what happens when the player loses.
   `revive()` gives a character all its health back.

Characters hit only those of another `team`. With a `WalkMap` node in
the level, an enemy finds a way around walls and through open doors. Without one
it walks straight at its target.

## Build a level

Add one of these nodes in the Godot editor, and set its size and the rest on the
right. They need no scene of their own.

| Node | What it does |
|---|---|
| `Door` | Opens while all its `switches` are on, or with `open()`. |
| `FloorSwitch` | On when someone steps on it. `stays_on` keeps it on. |
| `MovingPlatform` | Goes to `travel` and back, and carries who is on it. |
| `Checkpoint` | A flag that goes up when the player comes near. |
| `WalkMap` | Works out where enemies can walk, from the solid things beside it. |

`WalkMap` looks at the whole level again after a door moves. In the demo that takes
2 ms, and more in a larger level.

## Save the game

```gdscript
SaveGame.write(SaveGame.capture(self))   # on a checkpoint's `reached`
SaveGame.restore(self, SaveGame.read())  # on the menu's `continued`
```

- Turn on the menu's `can_continue` for its Continue and Try again buttons. Call
  `SaveGame.erase()` on `restarted`, and before `show_end` when the game is won.
- Characters and the nodes above are saved by themselves. For anything else, add
  the node to the group `saved` and give it `save_state()`, which returns a
  Dictionary, and `load_state(state)`.
- There is one saved game. A damaged file is not used.
- A node is found by its place in the scene, so renaming or moving one makes older
  saved games forget it.

`demo/main.gd` does all of this.

## Effects

`Burst.at(self, place, color)` throws a few sparks. `shake(0.5)` on the camera
shakes the picture, and its `shake_distance` at 0 turns all shaking off.

## The figure

The character is the mannequin of the
[Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html)
by Quaternius, under CC0. It has 46 animations. Selenyte uses ten, and a game can
play the others, such as `Dance`, `Swim_Fwd` or `Sword_Attack`.

## Change a sound

The players are under the character's `Sounds` node: give one another stream.
The sounds that come with Selenyte are made by `scripts/make_sounds.py`.

## Change a control

To change a control, define its action in the game's input map. The names are
in `default_input.gd`.
