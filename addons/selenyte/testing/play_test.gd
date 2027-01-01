class_name PlayTest
extends SceneTree
## The base of a test that plays the game. It runs each method whose name starts
## with `test_`, and exits with 1 if a check fails or a script has an error. Each test starts
## clean: nothing is open, pressed, paused, saved or set by the one before, and the random
## numbers are the same in every run.
##
## Without a window, for everything that does not need a picture or the mouse:
##   godot --headless --fixed-fps 60 --path . --script res://tests/run.gd
## With one, that nobody sees: `run_in_window.sh`, next to this file.
##
## To run only the tests with some text in their name, add `-- --only=<text>`. With
## `-- --no-skips`, a test that calls `skip` fails.

## Where `save_picture` writes. `run_in_window.sh` sets it.
const PICTURES_ARGUMENT := "--pictures="
const ONLY_ARGUMENT := "--only="
const NO_SKIPS_ARGUMENT := "--no-skips"
## Files of a test start with these, and one that was stopped leaves them. After this many
## seconds, no test still uses them.
const FILES: Array[String] = ["test_settings_", "test_save_"]
const OLD_FILE := 3600

var _failures := 0
var _errors := ErrorCounter.new()
var _pauses := true
# The test that runs now, and those that left something out.
var _test := ""
var _skipped: Array[String] = []
# Godot forgets a scene that nobody uses, and would load it again for each test.
var _scenes: Dictionary[String, PackedScene] = { }
# How to let go of each key, button and stick that is held.
var _pressed_inputs: Dictionary[Array, Callable] = { }


func _initialize() -> void:
	OS.add_logger(_errors)
	_remove_old_files()
	WalkMap.at_once = true
	# Its own file, so that a test neither reads nor changes the player's volume.
	GameMenu.settings_path = "user://test_settings_%d.json" % OS.get_process_id()
	SaveGame.path = "user://test_save_%d.dat" % OS.get_process_id()
	var own_nodes := root.get_children()
	var only := _argument(ONLY_ARGUMENT)
	var ran := 0
	for method in get_method_list():
		var test: String = method.name
		if test.begins_with("test_") and (only.is_empty() or only in test):
			ran += 1
			_test = test
			if method.args.size() > method.default_args.size():
				# Calling it would end this method, and the run would never end.
				check(false, "%s needs a value, so it cannot run" % test)
				continue
			seed(1)
			await call(test)
			await _clean_up(own_nodes)
	check(ran > 0, "there is a test" + (" with %s in its name" % only if only else ""))
	OS.remove_logger(_errors)
	# The sound thread lets go of the last sounds a moment after they stop.
	for frame in 10:
		OS.delay_msec(10)
		await process_frame
	if _skipped:
		print("Skipped, whole or in part: %d of %d tests" % [_skipped.size(), ran])
	var failures := _failures + _errors.count
	print("FAILED: %d" % failures if failures else "All tests passed")
	quit(1 if failures else 0)


## With no pause at all, Jolt warns that it has too many jobs waiting.
func _process(_delta: float) -> bool:
	if _pauses:
		OS.delay_usec(200)
	return false


## Undoes what a test leaves behind. `own_nodes` are those that were there before any test.
func _clean_up(own_nodes: Array[Node]) -> void:
	for node in root.get_children():
		if node not in own_nodes:
			node.queue_free()
	await process_frame
	await process_frame
	for let_go: Callable in _pressed_inputs.values():
		let_go.call()
	Input.flush_buffered_events()
	paused = false
	Difficulty.is_hard = false
	SaveGame.erase()
	if FileAccess.file_exists(GameMenu.settings_path):
		DirAccess.remove_absolute(GameMenu.settings_path)


func check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


## Says that this test leaves something out, such as for a file that is not here. It does not
## end the test. Many times in one test count as one.
func skip(reason: String) -> void:
	if _test in _skipped:
		return
	_skipped.append(_test)
	print("SKIPPED: %s: %s" % [_test, reason])
	if NO_SKIPS_ARGUMENT in OS.get_cmdline_user_args():
		check(false, "%s is skipped" % _test)


func open_scene(path: String) -> Node:
	if path not in _scenes:
		_scenes[path] = load(path)
	var scene := _scenes[path].instantiate()
	root.add_child(scene)
	await ticks(10)
	return scene


func close_scene(scene: Node) -> void:
	scene.queue_free()
	await process_frame


## Waits for physics ticks, and for the camera to follow them. `process_frame`
## comes before the nodes are updated, so the second one is the first after it.
func ticks(count: int) -> void:
	for index in count:
		await tick()
	await process_frame
	await process_frame


## Waits for one physics tick and no more, for a loop that counts them: `ticks(1)` takes
## about two. The camera may be a tick behind.
func tick() -> void:
	await physics_frame


## The key by its place on the keyboard.
func press_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	_remember_input(["key", key], pressed, press_key.bind(key, false))
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


## Waits for physics ticks, and says if the player sounds at any time in them. Sounds play in real
## time, so on a busy computer a short one can start and end within one tick.
func hears(player: Node, count: int) -> bool:
	var ended := [false]
	var on_end := func() -> void:
		ended[0] = true
	player.finished.connect(on_end)
	var heard := false
	for index in count:
		await tick()
		heard = heard or player.playing
	player.finished.disconnect(on_end)
	return heard or ended[0]


## Presses a key and lets it go.
func tap_key(key: Key) -> void:
	press_key(key, true)
	await ticks(1)
	press_key(key, false)
	await ticks(1)


func press_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	_remember_input(["button", button], pressed, press_button.bind(button, false))
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func press_mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	_remember_input(["mouse", button], pressed, press_mouse.bind(button, false))
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


## Presses a mouse button and lets it go.
func tap_mouse(button: MouseButton) -> void:
	press_mouse(button, true)
	await ticks(1)
	press_mouse(button, false)
	await ticks(1)


func move_stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	_remember_input(["stick", axis], value != 0.0, move_stick.bind(axis, 0.0))
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


## Moves the mouse by some pixels. A game can only capture it in a window.
func move_mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)


## Saves what the window shows as `<name>.png`.
func save_picture(name: String) -> void:
	var folder := _argument(PICTURES_ARGUMENT)
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		check(false, "the picture %s needs run_in_window.sh" % name)
		return
	await RenderingServer.frame_post_draw
	var path := folder.path_join(name + ".png")
	check(root.get_texture().get_image().save_png(path) == OK, "the picture is saved: " + path)
	print("Picture: " + path)


## Saves a picture in a window, and does nothing without one, for a test that runs in both.
func try_picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)


## Prints how long a frame takes now, with one physics tick in each, and returns the average
## in milliseconds, for a test to set a limit.
func measure_speed(name: String, frames := 120) -> float:
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	_pauses = false
	await ticks(10)
	var slowest := 0.0
	var graphics := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	for frame in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		slowest = maxf(slowest, (now - last) / 1000.0)
		last = now
		graphics += RenderingServer.viewport_get_measured_render_time_gpu(view)
	_pauses = true
	RenderingServer.viewport_set_measure_render_time(view, false)
	var average := (last - start) / 1000.0 / frames
	print(
		"Speed of %s: frame %.2f ms, slowest %.2f ms, graphics card %.2f ms, %d draw calls, %d MB"
		% [
			name,
			average,
			slowest,
			graphics / frames,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6,
		]
	)
	return average


func _remember_input(what: Array, is_held: bool, let_go: Callable) -> void:
	if is_held:
		_pressed_inputs[what] = let_go
	else:
		_pressed_inputs.erase(what)


func _remove_old_files() -> void:
	var folder := DirAccess.open("user://")
	for file in folder.get_files():
		if not FILES.any(file.begins_with) or folder.is_link(file):
			continue
		var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time("user://" + file)
		if age > OLD_FILE:
			folder.remove(file)


## What comes after `name` among the arguments after `--`, or nothing.
func _argument(name: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(name):
			return argument.trim_prefix(name)
	return ""


## A script error ends the test it is in, which would then look like a pass.
class ErrorCounter:
	extends Logger

	var count := 0
	var warnings := 0


	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_backtraces: Array[ScriptBacktrace],
	) -> void:
		if error_type == ERROR_TYPE_WARNING:
			warnings += 1
		else:
			count += 1
