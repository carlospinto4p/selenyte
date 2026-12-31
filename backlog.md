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

### 2026.12.31 (v0.25.0 scan)

Each item ends with its impact and effort. "Seen" means that it was run and happened;
the rest comes from reading the code.

#### Security

- [ ] **A changed settings file can run code when the game starts.** `_kept` and `_keep`
  in `addons/selenyte/menu/game_menu.gd` use `ConfigFile`, which can create objects
  with a script in them. Seen with a file made for it. It needs someone to put a foreign
  file in the player's folder. Keep the two settings as JSON or with `bytes_to_var`,
  and check that they are a number and a bool. Do not read old files with `ConfigFile`
  to bring them over. (MED, S)
- [ ] **A changed saved game can load any file as an item.** `load_state` in
  `addons/selenyte/items/inventory.gd` calls `load()` on the path in the save, and a
  script in that file runs before the check that it is an `Item`. Seen. Accept only
  `res://` paths that end in `.tres`, after `simplify_path()`, and add a test with a
  `user://` path. (MED, S)
- [ ] **`scripts/update_game.sh` can delete changes that git does not keep.** The check
  at line 57 passes when `git status` fails (the game is not a git repository) or when
  `addons/` is ignored, and `rm -rf` follows. Refuse in both cases, and test them in
  `tests/starter.sh`. (MED, S)
- [ ] **What is in a saved game is not checked.** `read` in `addons/selenyte/save_game.gd`,
  `load_state` in `progress/experience.gd` and in `demo/main.gd`: a level that does not
  exist leaves the demo without a level, a huge count of the health upgrade makes one
  heart for each, and a missing key restores half a game. Accidental damage is already
  caught by the checksum. Check the shape, the level and the counts. (LOW, M)
- [ ] **`scripts/update_game.sh:35` breaks on a path with `#` or `[`.** The path is
  pasted into `sed` and `|| true` hides the failure, so the list of what the game would
  lose is empty. Replace the text with bash, and let only exit code 1 of `diff` pass.
  (LOW, S)
- [ ] **`.gitignore` and `starter/.gitignore` do not ignore secret files:** `.env*`
  (except `.env.example`), `*.keystore`, `*.jks`, `*.pem`, `*.key`. None is committed.
  (LOW, S)
- [ ] **The folder that games copy has no licence file.** Selenyte is MIT, which asks for
  the notice in each copy, and `LICENSE` is only at the top. Add
  `addons/selenyte/LICENSE`. (LOW, S)
- [ ] **Comments in `scripts/changelog-add.sh` (6, 42, 46, 148) and
  `.pre-commit-scripts/check_changelog_headers.sh:23` name other projects and rules that
  are not in this repository.** Say the reason itself instead. The scripts look shared,
  so their source may need it too. (LOW, S)
- [ ] **The formatter in `.pre-commit-config.yaml` is fixed to a tag, which its owner can
  move,** and `uvx pre-commit` has no version. Optional:
  `uvx pre-commit autoupdate --freeze`. (LOW, S)
- [ ] **Say `--disable-autoexec` in `addons/selenyte/models/blend_to_gltf.sh`,** so that
  scripts inside a `.blend` never run. They should be off already; not checked. (LOW, S)
- [ ] **Decide whether new commits should use a GitHub noreply address.** The repository
  is public, and each commit shows the author's own. Old commits would stay as they are.
  (LOW, S)

#### Performance

- [ ] **Most of the time of the tests is a pause of 2 ms in each frame:** `_process` in
  `addons/selenyte/testing/play_test.gd`. The 11 suites without a window took about 99 s
  on 2026-12-31, on a busy machine. With 0.2 ms they took about 30 s, with none about
  21 s, and all passed. Use `OS.delay_usec(200)`: the comment there says that without a
  pause Jolt warns of too many jobs, which was not seen. Try it in a window too. (HIGH, S)
- [ ] **`tests/demo.gd` in a window may not fit in the 60 s of `run_in_window.sh`.** It
  took 26 to 36 s without one. Measure it after the item above. (LOW, S)
- [ ] **Defeated enemies are hidden but still animated.** Stop their `Animation` node when
  `addons/selenyte/combat/enemy.gd` hides them, also in `load_state`, and start it in
  `revive()`. About 0.03 ms of each frame per enemy. Not for every hidden figure:
  `FollowCamera` hides the player and still reads its head. (LOW, S)
- [ ] **Each burst makes a new material, mesh and curve:** `addons/selenyte/burst.gd:20`.
  A game without the fireball may build the shader again each time. Share them between
  bursts. Whether it is visible was not measured. (LOW, S)

#### Refactoring and faults

- [ ] **On Hard, starting the level again brings enemies back wounded.** Seen in the demo:
  choose Hard, restart, and each enemy has 3 of its 5 health. The start of the level is
  kept before the player can choose, and a character saves its health as a number
  (`save_state` in `addons/selenyte/third_person_character.gd`, `apply_difficulty` in
  `combat/enemy.gd`). By reading, New game does the same, and so does a saved game after
  a change of difficulty. Save which part of its health an enemy has. Test both
  directions, in memory and from a file. (HIGH, S)
- [ ] **The flag says "Saved" even if saving failed.** `addons/selenyte/world/checkpoint.gd`
  shows it before the game writes, the demo ignores what `SaveGame.write` returns, and
  `write` gives no warning for a write or a rename that fails. Warn in each case, and
  decide how the flag learns the result. (MED, M)
- [ ] **An enemy shows no warning before an ordinary blow.** It stands still for the time
  of `windup`, and nothing uses the signal `wound_up` of `combat/attack.gd`, though the
  README says that on hard they "warn for less time". Decide with the owner what it
  looks like. (MED, S)
- [ ] **Each screen has to block the keys of the others.** `GameMenu` restarts or opens
  even while another screen has paused the game, so `inventory_screen.gd` and
  `upgrade_screen.gd` swallow its keys, and a game's own screen must copy that. Let
  `GameMenu` ignore them while it is hidden and the game is paused. (MED, S)
- [ ] **The tests repeat their setup.** `combat`, `items`, `magic`, `paths` and `world`
  each open the playground and place the player; seven files have the same `_picture()`.
  Make a base like `tests/demo_player.gd`, and move the picture part to `PlayTest`.
  (MED, M)
- [ ] **The advice to put a screen after `GameMenu` is wrong:** `upgrade_screen.gd:5`,
  `inventory_screen.gd:9` and the README. Those screens use `_input`, which comes before
  the menu's `_unhandled_input` in any order. (LOW, S)
- [ ] **`character_effects.gd:36` asks whether the character is a `Boss`** to shake the
  ground for all. Make it an `@export`, on in `boss.tscn`. (LOW, S)
- [ ] **Putting a character in a place takes three steps, repeated by hand** in
  `demo/main.gd:251`, `third_person_character.gd` and `combat/enemy.gd`. Without the
  last, it slides across the level. Add one function to `ThirdPersonCharacter`. (LOW, S)
- [ ] **The items screen works out damage and reach by itself,** apart from
  `combat/attack.gd`, so a change there would make it show wrong numbers. Ask `Attack`
  for them. (LOW, S)
- [ ] **A model without the hand bone or the fighting animations gives no warning:**
  `items/held_weapon.gd` and `act()` in `character_animation.gd`. The weapon is just not
  there. The README invites people to change the model. (LOW, S)
- [ ] **The physics layers have no names** in `project.godot` and `starter/project.godot`:
  1 is the world and the player, 2 is enemies. (LOW, S)
- [ ] **`ThirdPersonCharacter` has no `animation` property,** as it has for `health`,
  `attack` and `magic`. Four scripts look the node up by name. (LOW, S)
- [ ] **The boss overwrites its own `run_speed`** (`combat/boss.gd:114`), so the value in
  the editor does nothing. (LOW, S)
- [ ] **The height limit 1.2 is in both `combat/attack.gd` and `combat/enemy.gd`** and
  must be the same, or an enemy strikes at someone it cannot hit. (LOW, S)
- [ ] **Failing to read or save the settings gives no warning,** and a damaged file is
  replaced: `_keep` in `menu/game_menu.gd`. Do it with the first security item. (LOW, S)
- [ ] **`Checkpoint.CHECKPOINTS` is called `GROUP` in the other classes.** It breaks games
  that use it, so only together with another such change. (LOW, S)
- [ ] **The README is behind in two places:** the table of controls lacks Save, and
  Selenyte uses thirteen animations, not twelve. (LOW, S)
- [ ] **Nothing uses the signal `jumped` of `ThirdPersonCharacter`.** Keep it for games
  and describe it, or remove it. (LOW, S)

#### Tests

- [ ] **No command runs all the tests, and nothing runs them by itself.** "Run the tests"
  in `CLAUDE.md`, which `.claude/rules/committing.md` points to, is only `tests/run.gd`:
  no fights, saving, menu, items, magic or demo. Add one script for the 11 suites, with
  a time limit for each, that fails if one does, and point both files to it. Then decide
  whether it runs before each commit or push. (HIGH, S)
- [ ] **`run_in_window.sh:33` accepts a test that stopped early.** With exit code 0, one
  "Picture" line is enough. Ask for "All tests passed", and test it with a suite that
  fails. (MED, S)
- [ ] **What is no longer in the game is left out of a saved game, but no test says so:**
  a node, a node outside the group `saved`, an item, and the held weapon. (MED, S)
- [ ] **No test defeats the same enemy again after a restart,** which must give experience
  again. (MED, S)
- [ ] **No test checks the experience for an enemy defeated only with magic.** (MED, S)
- [ ] **No test checks that a new level gives no health back on hard.** (MED, S)
- [ ] **No test lets an enemy fall out of the level** (`combat/enemy.gd:56`). If that
  broke, a boss that falls would keep the last exit shut. (MED, S)
- [ ] **`tests/starter.sh:56` does not check which file the preview names.** `grep -q`
  looks only at the heading. Look for `follow_camera.gd` after it. (MED, S)
- [ ] **A suite without any `test_` method passes.** Seen. Make it fail in
  `testing/play_test.gd`. (LOW, S)
- [ ] **Two loops have no limit:** `tests/items.gd:97` and `tests/demo_player.gd:133`. If
  what they wait for breaks, the suite hangs. (LOW, S)
- [ ] **A test run that is killed leaves its `test_save_*` and `test_settings_*` files**
  in the player's folder. (LOW, S)
- [ ] **No test restarts while the boss warns or leaps:** the ring must go. (LOW, S)
- [ ] **No test puts a loose object on a floor switch,** which is documented. (LOW, S)
- [ ] **No test checks that enemies and the dead take no items,** or a `Pickup` with a
  `count` above 1. (LOW, S)
- [ ] **No test uses a figure whose animations have other names,** which the README
  invites. `tests/samples/model.glb` would do. (LOW, S)
- [ ] **No test covers what is gone or missing:** a caster freed while its fireball flies,
  a freed target of the camera, and walking and casting without a camera. (LOW, S)
- [ ] **`test_a_hit_stops_the_enemys_blow` in `tests/combat.gd:157` does not check that a
  blow began,** so it passes if the enemy never attacks. (LOW, S)
- [ ] **The test of the boss's ring in `tests/magic.gd:199` would accept an ordinary
  blow.** Check the health when `dive_landed` comes. (LOW, S)
- [ ] **Three tests ask `.playing` some ticks after a sound began,** and can fail on a
  busy machine: `tests/world.gd:49`, `tests/demo.gd:140`, `tests/demo_rules.gd:27`. Use
  `hears()` of `PlayTest`. (LOW, S)
- [ ] **No test checks what `new_game.sh` and `update_game.sh` refuse:** a name with
  quotes, a folder that is not a Godot project, and Selenyte itself. (LOW, S)
- [ ] **Winning and dying in the same tick of the demo is not tested.** By reading, the
  menu says "You made it!" and Play again starts only level 3. (LOW, M)
- [ ] **`scripts/changelog-add.sh` and `.pre-commit-scripts/` have no tests.** They look
  shared with other projects, so the tests may belong there. (LOW, M)
- [ ] **Nothing tests `blend_to_gltf.sh` by itself.** A broken export shows only after
  running `tests/samples/make_model.sh` by hand. (LOW, M)
