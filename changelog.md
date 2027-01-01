## Changelog - selenyte


### v0.32.0 - 1st January 2027

- A new game also has a changelog, a backlog, a roadmap, rules for committing, and settings
  that keep Claude from reading files with secrets.
- Each commit in it is checked: the changelog, NUL bytes, and the format and lint of the
  GDScript files. `new_game.sh` turns that on with `uvx`, and says what to do if it cannot.


### v0.31.0 - 1st January 2027

- Each test of a `PlayTest` starts with the same random numbers, so a test of something random
  does the same in every run.
- `measure_speed` of `PlayTest` returns how long a frame takes on average, in milliseconds. A
  test can set a limit for it.


### v0.30.0 - 1st January 2027

- Each test of a `PlayTest` starts clean. Before, only the saved game was erased, and a scene,
  a pressed key, a pause, the difficulty or a setting went on into the next test. A game whose
  test needs what the one before left has to do that in the test itself.
- A test with a parameter that has no default fails by its name. Before, the run never ended.


### v0.29.2 - 1st January 2027

- Rotated changelog: archived 19 entries to `changelog/2026.md`.


### v0.29.1 - 31st December 2026

- The test of the demo's exit with crystals left passed also when the exit was always open.
  It now checks that the first level is still there.
- Two tests are gone, and one is now part of another: a ball that falls on the floor, which
  tested only Godot; a suite without tests, which another test covers; and the color of an
  enemy before its blow, now checked for each hand and for a sword.
- The test scene no longer has a ball.


### v0.29.0 - 31st December 2026

- A weapon in the hand moves when `HeldWeapon.grip` changes, so a game that changes the
  figure no longer has to move it.
- `Attack.windup_left()` says how long the warning of a blow still lasts, and `Fireball` has
  `caster` and `is_flying()`. A test or an enemy can use them to get out of the way.
- `PlayTest` has `tap_mouse`, like `tap_key`. With `skip`, a test says that it leaves
  something out, and the run says how many did. With `-- --no-skips`, those fail.


### v0.28.4 - 31st December 2026

- `tests/blend_to_gltf.sh` makes the sample model from Blender in a copy of the project and
  checks it there, and what `blend_to_gltf.sh` refuses. It needs Blender.
- New tests: a blow in the same tick as the win, which does not count because the menu has
  already paused the game; and what `new_game.sh` and `update_game.sh` refuse.
- Two tests could pass without what they are for: the one where a hit stops an enemy's blow,
  and the one of the boss's ring. Three tests of sounds no longer fail on a busy computer.


### v0.28.3 - 31st December 2026

- An enemy that was hit before a restart no longer gives experience if it then dies without
  a hit, such as by falling.
- A test removes the saved games and settings that a killed one left more than an hour ago.
- New tests: a restart while the boss warns or leaps; a loose object on a floor switch; who
  takes an item, and three at once; a figure whose animations have other names; a fireball
  whose caster is gone, a camera whose target is gone, and a game without a camera.
- Three loops in the tests that could wait for ever now have a limit.


### v0.28.2 - 31st December 2026

- A push runs `tests/all.sh` first, and stops if a suite fails. One that changes only
  markdown skips it. On each clone, `uvx pre-commit@4.6.2 install` turns it on.


### v0.28.1 - 31st December 2026

- `tests/all.sh` runs the 11 suites that need no window, four at a time, in about 12
  seconds. It fails if one of them fails, stops early or takes more than 60 seconds.
- Two changes can make the tests of a game fail that passed before. A `PlayTest` without any
  `test_` method now fails, and `run_in_window.sh` fails if the test stopped before its end.
- New tests: a saved game with a node, an item or a weapon that the game no longer has;
  experience for the same enemy after a restart, and for one defeated only with magic; no
  health from a new level on hard; and an enemy or a boss that falls out of the level.
- `tests/starter.sh` checks that the preview of an update names the file that the game changed.


### v0.28.0 - 31st December 2026

- Two changes can break a game. `Checkpoint.CHECKPOINTS` is now `Checkpoint.GROUP`, as in the
  other classes. `ThirdPersonCharacter` has a new property `animation` and a new method
  `_speed`, so a script that extends it cannot have a variable called `animation`, and a
  method `_speed` of its own now sets how fast it goes.
- A leap of the boss no longer changes its `run_speed`.
- How much higher or lower someone can be and still be hit is `Attack.HEIGHT`, for the blow
  and for the enemy that decides to strike.
- The physics layers have names in the editor, here and in a new game: "World and players" and
  "Enemies".
- `jumped` of `ThirdPersonCharacter` is described and has a test. It is for games to use.
- The README lists the control to save, and counts the animations right.


### v0.27.3 - 31st December 2026

- A character out of the camera's view moves its model in one of four frames. Its steps still
  sound on time. With twelve such enemies, a frame takes about 0.3 ms less of the processor.
- A fireball makes its query once, not in every tick. The bars of the boss and of the magic
  keep their style. The bar finds the boss by the group `bosses`, which every `Boss` is in.
- `tick` of `PlayTest` waits for exactly one physics tick. `ticks(1)` takes about two. `hears`
  uses it, so it now waits for the number of ticks it is given.


### v0.27.2 - 31st December 2026

- `put_at` of a character moves it to a place at once, standing still, with no slide across
  the level.
- `shakes_ground` in the `Effects` of a character shakes the camera of everyone when it lands
  after an attack in the air. It is on in `boss.tscn`. A boss that a game made without that
  scene has to turn it on.
- The items screen asks `Attack` for the damage and the reach, with `damage_with`,
  `dive_damage_with` and `reach_with`, so it shows what a blow does.
- `try_picture` of `PlayTest` saves a picture in a window, and does nothing without one.
- The tests in the test scene share one base, `tests/playground_test.gd`.


### v0.27.1 - 31st December 2026

- Changing between easy and hard and back no longer heals a wounded enemy. It keeps its exact
  part of the health until someone hits it.
- The menu ignores its keys while another screen has paused the game. A screen of a game needs
  only `GamePause`, and no longer has to block Escape and R.
- A model without the bone of the hand gives a warning when it should hold a weapon, and one
  without an animation for the fights when it is needed, once for each.
- The items and upgrade screens can be anywhere in the scene. The advice to put them after the
  menu was wrong.


### v0.27.0 - 31st December 2026

- An enemy pulls its arm back before a blow, and waits like that until it strikes. A sword
  goes up over the head. When the blow is stopped, it does not swing. For another model or
  weapon, there are `blow_hold` and `blow_turns`.
- Enemies no longer come back wounded when the level starts again, or a saved game goes on,
  after a change to hard. They keep the same part of their health. Older saved games still
  work.
- A flag no longer says "Saved" when saving failed, and the player can try again there.
  `SaveGame.write` gives a warning for a full disk and for a file it cannot replace, and
  keeps the older saved game.
- Every burst of sparks or dust shares one mesh, material and curve.
- Scripts inside a `.blend` are turned off by name when it becomes a model. They did not run
  before either.
- The tests wait 0.2 ms in each frame, not 2 ms: the 11 suites without a window take about
  26 s, not 99 s.


### v0.26.0 - 31st December 2026

- `-- --only=<text>` after the command of a test runs only the tests with that text in their
  name. `run_in_window.sh` takes `--only=<text>` too. A text that no test has is a failure.
- A game can keep settings of its own, with `GameMenu.keep_setting` and
  `GameMenu.kept_setting`.


### v0.25.2 - 31st December 2026

- The settings are in `settings.json`, not `settings.cfg`: a changed file of the old kind could
  run a script when the game started. The volume and the difficulty go back to their first
  values once. Settings that cannot be read or saved give a warning.
- A changed saved game no longer restores half a game: what is missing or of another type gets
  its first value, and levels and upgrades have a limit of 1000. In the demo, one from a level
  that does not exist starts the first level. For the `load_state` of a game, there is
  `SaveGame.value`.
- `scripts/update_game.sh --apply` refuses a game that is not in git, and files in
  `addons/selenyte/` that git ignores or does not show. It deleted them before.
- `scripts/update_game.sh` lists what would be lost for a path with `#` or `[` too.
- Git ignores files with secrets, such as `.env` and `*.keystore`, here and in new games.
- The formatter is fixed to a commit, and `pre-commit` to a version.
- The comments of the changelog scripts name only what is in this repository.


### v0.25.1 - 31st December 2026

- A saved game loads only items that are files of the game. A changed one could name any
  file on the computer, and run a script in it.
- A saved game that holds something else than a saved game is refused, with a warning, and
  no longer stops the script.
- Defeated enemies that are gone are no longer animated.
- The licence is in `addons/selenyte/` too, so each game that copies the folder has it.
- `open_scene` of `PlayTest` keeps the scenes it has loaded, so the tests of a game load them
  once.


### v0.25.0 - 31st December 2026

- The demo has a second sword, a red one, in front of the last door. It does 3 damage and
  not 2, reaches further, and does 5 in the attack from the air.


### v0.24.3 - 31st December 2026

- The fingers close around the sword. It lay on the back of the hand, for enemies and the
  boss too. For a weapon of a game, `grip` of `HeldWeapon` is now the middle of the fist.
- In the attack from the air, the left hand holds the sword too. The handle is longer, for
  two hands, and thinner.


### v0.24.2 - 31st December 2026

- `WalkMap` no longer makes Godot warn about slow meshes in a level with `CSGBox3D` nodes.
  A look at the level takes under 1 ms of a frame in the demo, not 2 to 3.
- `update()` of `WalkMap` looks at the end of the frame, once for all who asked in it.


### v0.24.1 - 31st December 2026

- Landings are quieter, by 6 dB.


### v0.24.0 - 31st December 2026

- The player can save again at the flag that is up, with F or left on the D-pad: connect
  the new signal `save_chosen` of `Checkpoint`. The flag shows the key to whoever stands
  there. In the demo, only reaching a flag gives the health back.
- A weapon that is picked up goes to the hand, also when there is another one in it.
- A jump has no sound any more, only its landing. The character has no `Sounds/Jump` node.


### v0.23.1 - 31st December 2026

- The menu is less high, so that it still fits with the Items button.


### v0.23.0 - 31st December 2026

- The items screen shows what the chosen item does: its damage, its attack in the air, its
  reach or how much it heals. Another weapon is compared with the one in the hand. The
  mouse chooses an item by pointing at it.
- The menu has an Items button that opens that screen, once a game sets `items_screen`.
- A fireball no longer leaves a spark on the floor in the middle of the level.
- Steps are quieter, by 10 dB.


### v0.22.2 - 31st December 2026

- A fireball starts at the hand that throws it, not inside the body. `casting_hand` of
  `CharacterAnimation` says which hand. If that hand is not stretched out, it starts in
  front of the chest.


### v0.22.1 - 31st December 2026

- The camera no longer goes into the head at the closest zoom. It follows where the head
  is, also when the character leans.


### v0.22.0 - 31st December 2026

- The camera zooms closer still: to 0.3 m, not 1 m. The character stays in sight, and from
  below the camera stays behind the body.
- Enemies keep their color before they hit, and so does the boss before it leaps. The
  short wait before a blow is still there, and so is the ring of the boss.


### v0.21.0 - 31st December 2026

- The controls have a page of their own in the menu.
- The camera zooms closer: to 1 m, not 2 m.
- Punches, spells and sword blows on the move go where they were made to go. They leaned
  with the hips, so a punch went 19 degrees too low, and more for some figures.


### v0.20.0 - 31st December 2026

- C, or a press of the right stick, resets the camera: behind the character, with the
  tilt and the zoom it started with. `FollowCamera.reset` does the same from a script.
- Two tests could fail on a busy computer: one missed a short sound, and in the other the
  enemies got their map late. `PlayTest.hears` and `WalkMap.at_once` fix them.


### v0.19.0 - 31st December 2026

- The camera zooms with the mouse wheel, and with up and down on the gamepad's cross:
  `FollowCamera.nearest`, `farthest` and `zoom_step`.
- The upgrade of the magic has a picture of its own, a flame on a burst like the one of
  the sword, since it adds damage and not mana.


### v0.18.0 - 31st December 2026

- The menu can offer New game at any time, with `GameMenu.can_start_new`. In the demo
  it starts from the first level and forgets the saved game.


### v0.17.0 - 31st December 2026

- A spell now uses mana, shown in a bar, instead of one of three charges. The mana
  comes back with time: `Magic.maximum`, `Magic.recovery` and `Spell.cost`.
- In the demo, a fall costs a heart. The last one loses the game.
- `Health.take` can count even while the character is safe from hits.
