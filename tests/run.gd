extends SceneTree
## Runs the tests and exits with 1 if any fails:
##   godot --headless --fixed-fps 60 --path . --script res://tests/run.gd
## `--fixed-fps` runs the same ticks without waiting for the clock.

var _failures := 0


func _initialize() -> void:
	await _test_ball_lands_on_the_floor()
	await _test_keyboard_walks_and_runs()
	await _test_walks_where_the_camera_looks()
	await _test_gamepad_walks_jumps_and_looks()
	await _test_jump_reaches_its_height()
	await _test_climbs_only_the_gentle_slope()
	await _test_camera_stays_out_of_the_wall()
	await _test_camera_stops_at_its_pitch_limits()
	_test_keeps_the_controls_of_the_game()
	print("FAILED: %d" % _failures if _failures else "All tests passed")
	quit(1 if _failures else 0)


## With no pause at all, Jolt warns that it has too many jobs waiting.
func _process(_delta: float) -> bool:
	OS.delay_msec(2)
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _test_ball_lands_on_the_floor() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene := load(path) as PackedScene
	_check(scene != null, "the main scene loads")
	if scene == null:
		return
	var main := scene.instantiate()
	root.add_child(main)
	var ball: RigidBody3D = main.get_node("Ball")
	var start := ball.position.y
	for tick in 180:
		await physics_frame
	_check(ball.position.y < start - 1.0, "the ball falls")
	# The floor's top is at 0 and the ball's radius is 0.5.
	_check(absf(ball.position.y - 0.5) < 0.05, "the ball rests on the floor")
	main.queue_free()


func _test_keyboard_walks_and_runs() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	var start := character.position
	_press_key(KEY_W, true)
	await _ticks(30)
	_check(character.position.z < start.z - 1.0, "W walks away from the camera")
	_check(absf(character.position.x - start.x) < 0.01, "W walks straight")
	_check_speed(character, character.walk_speed, "W walks")
	_press_key(KEY_SHIFT, true)
	await _ticks(30)
	_check_speed(character, character.run_speed, "Shift runs")
	_press_key(KEY_SHIFT, false)
	_press_key(KEY_W, false)
	await _ticks(30)
	_check_speed(character, 0.0, "the character stops")
	_press_key(KEY_D, true)
	await _ticks(30)
	_check(character.velocity.x > 1.0, "D walks to the right")
	_check(character.global_basis.z.x < -0.99, "the character faces where it goes")
	_press_key(KEY_D, false)
	await _close(main)


func _test_walks_where_the_camera_looks() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	camera.turn(Vector2(PI / 2.0, 0.0))
	await _ticks(2)
	_press_key(KEY_W, true)
	await _ticks(30)
	_check(character.velocity.x > 2.9, "after a turn to the right, W walks to the right")
	_check(absf(character.velocity.z) < 0.1, "and only to the right")
	_press_key(KEY_W, false)
	await _close(main)


func _test_gamepad_walks_jumps_and_looks() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	_move_stick(JOY_AXIS_LEFT_Y, -0.6)
	await _ticks(30)
	# Half way between the dead zone, 0.2, and the full tilt.
	_check_speed(character, character.walk_speed / 2.0, "a half tilted stick walks slowly")
	_move_stick(JOY_AXIS_LEFT_Y, -1.0)
	_press_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await _ticks(30)
	_check_speed(character, character.run_speed, "the left shoulder button runs")
	_press_button(JOY_BUTTON_LEFT_SHOULDER, false)
	_move_stick(JOY_AXIS_LEFT_Y, 0.0)
	_press_button(JOY_BUTTON_A, true)
	await _ticks(5)
	_check(not character.is_on_floor(), "the A button jumps")
	_press_button(JOY_BUTTON_A, false)
	_move_stick(JOY_AXIS_RIGHT_X, 1.0)
	await _ticks(15)
	_move_stick(JOY_AXIS_RIGHT_X, 0.0)
	_check(camera.global_rotation.y < -0.1, "the right stick turns the camera to the right")
	await _close(main)


func _test_jump_reaches_its_height() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	var top := 0.0
	_press_key(KEY_SPACE, true)
	for tick in 90:
		await physics_frame
		top = maxf(top, character.position.y)
	_check(absf(top - character.jump_height) < 0.1, "a jump reaches its height, not %.2f" % top)
	_check(character.is_on_floor(), "a held key jumps only once")
	_press_key(KEY_SPACE, false)
	await _close(main)


func _test_climbs_only_the_gentle_slope() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	character.position = Vector3(-7.0, 0.0, 0.0)
	_press_key(KEY_W, true)
	await _ticks(150)
	_check(character.position.y > 2.0, "the character climbs 30 degrees")
	_check(character.is_on_floor(), "and stays on the slope")
	var speed := character.get_real_velocity().length()
	_check(absf(speed - character.walk_speed) < 0.1, "at its walking speed, not %.2f" % speed)
	_press_key(KEY_W, false)
	await _ticks(30)
	var rest := character.position
	await _ticks(60)
	_check(character.position.distance_to(rest) < 0.01, "it stands still on the slope")

	character.position = Vector3(7.0, 0.0, -1.0)
	_press_key(KEY_W, true)
	_press_key(KEY_SHIFT, true)
	var top := 0.0
	for tick in 180:
		await physics_frame
		top = maxf(top, character.position.y)
	_check(character.position.z < -2.5, "the character reaches the steep slope")
	_check(top < 0.5, "the character does not climb 60 degrees, but got to %.2f" % top)
	_press_key(KEY_SHIFT, false)
	_press_key(KEY_W, false)
	await _close(main)


func _test_camera_stays_out_of_the_wall() -> void:
	var main := await _open_demo()
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	_check(absf(_camera_distance(camera) - camera.distance) < 0.05, "in the open, it is far")
	# The near side of the wall is at 11.75.
	_press_key(KEY_S, true)
	_press_key(KEY_SHIFT, true)
	var farthest := 0.0
	for tick in 120:
		await physics_frame
		await process_frame
		farthest = maxf(farthest, camera.global_position.z)
	_press_key(KEY_SHIFT, false)
	_press_key(KEY_S, false)
	_check(character.position.z > 11.0, "the character backs up to the wall")
	_check(farthest < 11.75 - camera.near, "the camera stays out of it, not at %.2f" % farthest)
	_check(not character.visible, "the character does not fill the view")
	character.position.z = 4.0
	await _ticks(120)
	_check(absf(_camera_distance(camera) - camera.distance) < 0.05, "it goes back out")
	_check(character.visible, "and shows the character again")
	await _close(main)


func _test_camera_stops_at_its_pitch_limits() -> void:
	var main := await _open_demo()
	var camera: FollowCamera = main.get_node("Camera")
	camera.turn(Vector2(0.0, 10.0))
	await _ticks(2)
	_check(is_equal_approx(camera.global_rotation.x, camera.lowest_pitch), "the lowest pitch")
	camera.turn(Vector2(0.0, -10.0))
	await _ticks(2)
	_check(is_equal_approx(camera.global_rotation.x, camera.highest_pitch), "the highest pitch")
	_check(camera.global_position.y > 0.0, "the camera stays above the floor")
	await _close(main)


func _test_keeps_the_controls_of_the_game() -> void:
	InputMap.erase_action("jump")
	InputMap.add_action("jump")
	DefaultInput.add_missing()
	_check(InputMap.action_get_events("jump").is_empty(), "an action of the game is not changed")
	InputMap.erase_action("jump")
	DefaultInput.add_missing()
	_check(InputMap.action_get_events("jump").size() == 2, "a missing action is added")


func _open_demo() -> Node:
	var main := (load("res://demo/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _ticks(10)
	return main


func _close(main: Node) -> void:
	main.queue_free()
	await process_frame


## Waits for physics ticks, and for the camera to follow them. `process_frame`
## comes before the nodes are updated, so the second one is the first after it.
func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame
	await process_frame
	await process_frame


func _camera_distance(camera: FollowCamera) -> float:
	var pivot := camera.target.global_position + Vector3.UP * camera.height
	return camera.global_position.distance_to(pivot)


func _check_speed(character: CharacterBody3D, expected: float, message: String) -> void:
	var speed := Vector2(character.velocity.x, character.velocity.z).length()
	_check(absf(speed - expected) < 0.05, "%s at %.2f, not %.2f" % [message, expected, speed])


func _press_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _press_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _move_stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
