# selenyte Backlog

### 2026.12.30 (project start)

- [ ] **Ready-to-play downloads** of a game for Windows and Linux, so that someone
  without Godot can play it. Proposed on 2026-12-31 and left for later by the
  owner.
- [ ] **Later shared parts,** each built when a game needs it: music,
  more settings than the volume, and more than one saved game.
- [ ] **A user interface for changing a game by hand.** Asked for by the owner on
  2026-12-30, for later: games are built with Claude prompts for now. Today the
  Godot editor does this, through the `@export` values. Decide what it should
  do that the editor does not.
- [ ] **Review a move from Godot to Bevy.** Asked for by the owner on
  2026-12-30, for some time in the future; no date set. As of 2026-12-30,
  against Bevy 0.20:
  - No official editor, and a release with breaking changes about every 3
    months (https://bevy.org/learn/quick-start/introduction/). The 0.19 to
    0.20 migration guide has 75 sections.
  - In its favour: all code in Rust, can render to an image without a
    window, and the Avian physics library supports 0.20.
  - Check again: whether Bevy has an editor, how often it still breaks,
    and which finished 3D games use it.

### 2026.12.31 (prune-tests review)

Every break named here was already tried in a copy, with the result given. Try it again
when making the change, then undo it.

**Tests that prove nothing about Selenyte**

- [ ] **Make `test_exit_needs_every_crystal` (`tests/demo_rules.gd:9`) able to fail.** It checks
  only that the state is `PLAYING`. With the exit always open, the second level starts, the
  player still walks, and the state is `PLAYING` there too. Add
  `check(game._index == 0, "and it is still the first level")`.
  - Check: in `demo/main.gd:139`, leave out `_is_exit_open() and`. Today the test passes; with
    the new line it fails.
- [ ] **Remove `test_ball_lands_on_the_floor` (`tests/run.gd:12`).** It tests Godot's physics on
  a ball of the test scene, and no code of Selenyte. Remove the `Ball` from
  `tests/samples/playground.tscn` with it, and the lines that free it first:
  `tests/playground_test.gd:14-15`, `tests/combat.gd:367` and `tests/character.gd:175`.
  - Check: give `Floor` in `playground.tscn` `collision_layer = 0`.
    `test_a_loose_object_presses_a_switch` and `test_jump_reaches_its_height` fail.

**Covered by another test**

- [ ] **Remove `test_a_suite_without_tests_fails` (`tests/run.gd:336`)** with
  `tests/samples/empty.gd` and its `.uid`. `test_runs_only_the_tests_with_a_name` gets to the
  same line, by asking for a name that no test has. Move the check of the words
  `FAIL: there is a test` there. `CLAUDE.md` counts the suites in `tests/samples/`: correct it.
  - Check: in `addons/selenyte/testing/play_test.gd`, change `check(ran > 0,` to
    `check(true,`. `test_runs_only_the_tests_with_a_name` fails.
- [ ] **Move the color check of `test_an_enemy_keeps_its_color_before_a_blow`
  (`tests/combat.gd:64`) into `test_an_enemy_pulls_its_arm_back_before_a_blow`,** and remove
  the first. The second already checks that the blow waits and then hits, with each hand and
  with a sword. Put `material_overlay == null` next to `the blow is still to come`.
  - Check: in `addons/selenyte/character_animation.gd`, call `flash(Color.RED, 1.0)` where
    `wound_up` sets `_winds = true`. The second test fails with the check in it.
- [ ] **Remove the check `and it has not landed` (`tests/menu.gd:212`).** The loop just before it
  checks that every sound is silent, `Land` too, and no time passes between them.
  - Check: in `addons/selenyte/character_sounds.gd`, also connect `jumped` to `_land.play`.
    The loop fails, naming `Land`.
