<img src="icon/icon.svg" width="96" alt="">

# Selenyte

A shared base for 3D games, built as a layer on top of
[Godot 4.8](https://godotengine.org/).

It has just started. Today it holds a third-person character, a camera that
follows it, enemies to fight, items to carry, upgrades, magic, a boss, sounds, a menu, and a small game to try them in.

## Try it

With Godot 4.8 installed, from this folder:

```bash
godot --headless --path . --import   # once, after cloning
godot --path .                       # play the demo
tests/all.sh   # run the tests
godot --headless --fixed-fps 60 --path . --script res://tests/demo.gd   # play the demo by itself
addons/selenyte/testing/run_in_window.sh res://tests/window.gd   # mouse, pictures and speed
```

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Zoom | Mouse wheel | Up and down on the cross |
| Reset the camera | C | Press the right stick |
| Run | Shift | Left shoulder button |
| Jump | Space | Bottom button (A) |
| Attack, in the demo | Left mouse button | X |
| Roll, in the demo | Right mouse button | B |
| Magic, in the demo | E | Right shoulder button |
| Items and stats, in the demo | Tab | Y |
| Save again, at a flag that is up | F | Left on the cross |
| Menu | Escape | Start |

The demo has three levels. In each, collect the crystals and reach the exit in time,
past the enemies and a door. The last exit opens when its boss is defeated. The flags save the game, and a fall costs a heart. R starts the level again.
With the sword, an attack in the air strikes everyone around where you land.
A stronger, red sword lies in front of the last door.

## Make a game

```bash
scripts/new_game.sh ../my_game "My Game"
```

The new game has a floor, the character and its camera, a menu, tests that pass, and a
`CLAUDE.md`, so that Claude can build on it from prompts. It also has a changelog, a
backlog, a roadmap, and checks that run at each commit. The script turns those on with
`uvx`, which comes with [uv](https://docs.astral.sh/uv/). To change things by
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
   the list. For a screen of the game itself, call `GamePause.start(get_tree())` when it
   opens and `GamePause.stop(get_tree())` when it closes: the menu ignores its keys
   meanwhile.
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
`tests/window.gd` are examples. `-- --only=<text>` at the end of the command runs only
the tests with that text in their name. `try_picture` saves a picture only in a window,
for a test that also runs without one. `skip` says that a test leaves something out, and
the run says how many did. With `-- --no-skips`, those fail. Each test starts clean: what
the one before opened, pressed, paused, saved or set is undone, and random numbers are the
same in every run. `measure_speed` returns the time of a frame, for a limit.

The mouse and the pictures need a window. `run_in_window.sh` opens one that
nobody sees. It needs Linux and [cage](https://github.com/cage-kiosk/cage).

## Add enemies

1. Turn on `can_attack` in the character, and add `"Attack": &"attack"` to the
   menu's `more_controls`. `can_roll` and `"Roll": &"roll"` add a roll, and
   nothing hits the character during it.
2. Put `combat/enemy.tscn` in the scene. How far it sees and its colour are in the
   enemy. Its health is in its `Health` node, and its blow in `Attack`.
3. Connect the character's `health.died` to what happens when the player loses.
   `revive()` gives a character all its health back, and `put_at(place)` moves it to a
   place at once.

Characters hit only those of another `team`. With a `WalkMap` node in
the level, an enemy finds a way around walls and through open doors. Without one
it walks straight at its target.

Before a blow, an enemy pulls its arm back and waits for the `windup` of its `Attack`. For
a model of your own, `blow_hold` and `blow_turns` in the `Animation` node say how, and
`blow_hold` in a `Weapon`.

## Add items

1. Add `items/inventory_screen.tscn` to the scene, and set its `inventory` to the
   character's `Inventory` node. Set the menu's `items_screen` to it for an Items
   button, and add `"Items": &"items"` to the menu's `more_controls`.
2. Put a `Pickup` node in the level and set its `item`. `items/sword.tres` and
   `items/potion.tres` come with Selenyte.

For an item of the game, make a new `Item` resource, or a `Weapon`, and save it as a
`.tres` file. An `Item` has a picture, a model and how much it `heals`. A `Weapon`
also has its damage, its reach, its animations and its attack in the air.

An enemy fights with the weapon in the `held` of its `Inventory` node, such as
`demo/swordsman.tscn`.

## Add experience and upgrades

1. Add a node named `Experience` with the script `progress/experience.gd` under the
   player's character, and fill its `upgrades`. `health.tres`, `strength.tres` and
   `speed.tres` come with Selenyte, in `progress/`.
2. Add `progress/upgrade_screen.tscn` to the scene and set its `experience`. It
   opens after each new level.
3. For the star and the bar, add a `Control` with the script
   `progress/experience_bar.gd`, and set its `experience` too.

An enemy gives its `experience_given` to the character that hits it, when it is
defeated. For an upgrade of the game, make a new `Upgrade` resource: a picture, the
value of the character it raises, such as `jump_height`, and by how much. It is saved
with the character.

The items screen also shows the level and the value of each upgrade.

## Add magic

1. Add a node named `Magic` with the script `magic/magic.gd` under the player's
   character, and set its `spell` to `magic/fire.tres`. Add `"Magic": &"magic"` to the
   menu's `more_controls`.
2. To show the mana, add a `Control` with the script `magic/magic_bar.gd`, and set
   its `magic`.
3. For an upgrade of it, add `progress/magic.tres` to the `upgrades`.

For another spell, make a new `Spell` resource: a picture, what flies, its damage, its
speed and how much mana it uses.

## Add a boss

Add `combat/boss.tscn` to the level, on flat ground. It strikes with a sword, leaps to
where a ring shows, and throws fire. With half its health left, it does this more often.
For its health on the screen, add a `Control` with the script `combat/boss_bar.gd`.

## Let the player choose easy or hard

Turn on `has_difficulty` in the menu. Easy is the default, and the choice is kept. On
hard, enemies have more health, do more damage and warn for less time, and a new level
does not give the health back. The numbers are in `combat/difficulty.gd`, and
`Difficulty.is_hard` tells a game which one it is.

## Build a level

Add one of these nodes in the Godot editor, and set its size and the rest on the
right. They need no scene of their own.

| Node | What it does |
|---|---|
| `Door` | Opens while all its `switches` are on, or with `open()`. |
| `FloorSwitch` | On when someone steps on it. `stays_on` keeps it on. |
| `MovingPlatform` | Goes to `travel` and back, and carries who is on it. |
| `Checkpoint` | A flag that goes up when the player comes near, where they can save again. |
| `WalkMap` | Works out where enemies can walk, from the solid things beside it. |

`WalkMap` looks at the whole level again after a door moves. In the demo that takes
under 1 ms of a frame, and more in a larger level.

## Save the game

```gdscript
SaveGame.write(SaveGame.capture(self))   # on a checkpoint's `reached` and `save_chosen`
SaveGame.restore(self, SaveGame.read())  # on the menu's `continued`
```

- Turn on the menu's `can_continue` for its Continue and Try again buttons. If Restart
  does not go back to the very beginning, also turn on `can_start_new`, and connect
  `new_game_chosen`. Call `SaveGame.erase()` on it, or on `restarted`, and before `show_end` when the game is won.
- Characters and the nodes above are saved by themselves. For anything else, add
  the node to the group `saved` and give it `save_state()`, which returns a
  Dictionary, and `load_state(state)`. Read each value there with
  `SaveGame.value(state, "open", false)`: it gives the last one when a file that someone
  changed has none, or one of another type.
- What a character carries is saved too, by the file of each item.
- If `SaveGame.write` fails, it returns `false` and gives a warning, and a `Checkpoint`
  does not say "Saved".
- There is one saved game. A damaged file is not used. Raise `SaveGame.version` when
  the game has changed so much that older saved games no longer fit.
- With several levels, let the main scene save which one it is in, and open it in its
  `load_state`. It comes first, so the level is there for the rest.
- A node is found by its place in the scene, so renaming or moving one makes older
  saved games forget it.

`demo/main.gd` does all of this.

## Effects

`Burst.at(self, place, color)` throws a few sparks. `shake(0.5)` on the camera
shakes the picture, and its `shake_distance` at 0 turns all shaking off.

## The figure

The character is the mannequin of the
[Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html)
by Quaternius, under CC0. It has 46 animations. Selenyte uses thirteen, and a game
can play the others, such as `Dance` or `Swim_Fwd`. The attack in the air with a
sword is not in the pack: `scripts/make_sword_dive.gd` makes it.

## Change a sound

The players are under the character's `Sounds` node: give one another stream.
The sounds that come with Selenyte are made by `scripts/make_sounds.py`.

## Change a control

To change a control, define its action in the game's input map. The names are
in `default_input.gd`.
