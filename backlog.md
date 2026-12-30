# selenyte Backlog

### 2026.12.30 (project start)

- [ ] **Third-person character and camera.** A character that walks, runs,
  jumps and climbs slopes, and a camera that follows it without going
  through walls. Keyboard and mouse, and gamepad.
- [ ] **Later shared parts,** each built when a game needs it: saving,
  settings, sound and menus.
- [ ] **Build the tools Claude needs to check a 3D game alone:** automated
  play tests, screenshots and speed checks.
- [ ] **Import 3D models from Blender by script,** as glTF files. Blender has
  to be installed first.
- [ ] **Make a starter game** that a new game is created from, using a fixed
  version of Selenyte. Decide how a game gets that version.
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
