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

#### Bugs

- [ ] **An enemy hit before a restart gives experience if it then dies without a hit,**
  such as by falling. Seen. `progress/experience.gd` stays connected to `died` of an enemy
  that was hit, and `load_state` does not undo it. Remember who was hit, forget it in
  `load_state`, and let `_count` ask for it. (LOW, S)

#### Tests

- [ ] **Decide whether `tests/all.sh` runs before each commit or push.** It takes about 12
  seconds. Today only `.claude/rules/committing.md` asks for it. (MED, S)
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
