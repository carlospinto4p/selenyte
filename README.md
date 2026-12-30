<img src="icon/icon.svg" width="96" alt="">

# Selenyte

A shared base for 3D games, built as a layer on top of
[Godot 4.8](https://godotengine.org/).

It has just started. Today it holds a small 3D test scene and an automated
test. The parts that games will share are not written yet.

## Try it

With Godot 4.8 installed, from this folder:

```bash
godot --headless --path . --import   # once, after cloning
godot --path .                       # open the test scene
godot --headless --path . --script res://tests/run.gd   # run the tests
```
