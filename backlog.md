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

### 2027.01.01 (from a game made from the demo)

- [ ] **Show the level behind the first menu of the demo.** It is over a black screen: the menu
  stops the game, and with it the fade in `start_level` of `demo/main.gd`. A tween with
  `set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)` runs while the game is stopped. By reading: the
  game that copied the demo had it. LOW, S
