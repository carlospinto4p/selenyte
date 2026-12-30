## Changelog - selenyte


### v0.3.0 - 30th December 2026

- Added a third-person character, `addons/selenyte/third_person_character.tscn`.
  It walks, runs, jumps, climbs slopes up to 45 degrees and faces where it goes.
- Added a camera that follows it, `addons/selenyte/follow_camera.gd`. It moves
  closer instead of going through a wall, and hides the character when it is
  too close to see past it.
- Both work with keyboard and mouse, and with a gamepad. The default controls
  are in `addons/selenyte/default_input.gd`, and a game can replace any of them.
- The test scene has the character, a gentle slope, a steep slope and a wall.
- The test command has `--fixed-fps 60`, so the tests do not wait for the clock.


### v0.2.0 - 30th December 2026

- Added the icon, `icon/icon.svg`: a crystal with a crescent moon cut out.
- Added `LICENSE`: Selenyte is under the MIT licence.


### v0.1.1 - 30th December 2026

- Added `README.md`: what Selenyte is and how to run it.


### v0.1.0 - 30th December 2026

- Created the project on Godot 4.8, with the Forward+ renderer and Jolt
  physics.
- Added `demo/main.tscn`: a floor, a light, a camera and a falling ball.
- Added `tests/run.gd`: checks that the ball lands on the floor.
