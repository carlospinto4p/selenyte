extends PlayTest
## The tests that need no window:
##   godot --headless --fixed-fps 60 --path . --script res://tests/run.gd


func test_a_scene_is_loaded_once() -> void:
	var path := "res://tests/samples/playground.tscn"
	await close_scene(await open_scene(path))
	check(ResourceLoader.has_cached(path), "it is kept for the next test")


func test_keyboard_walks_and_runs() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var start := character.position
	press_key(KEY_W, true)
	await ticks(30)
	check(character.position.z < start.z - 1.0, "W walks away from the camera")
	check(absf(character.position.x - start.x) < 0.01, "W walks straight")
	_check_speed(character, character.walk_speed, "W walks")
	press_key(KEY_SHIFT, true)
	await ticks(30)
	_check_speed(character, character.run_speed, "Shift runs")
	press_key(KEY_SHIFT, false)
	press_key(KEY_W, false)
	await ticks(30)
	_check_speed(character, 0.0, "the character stops")
	press_key(KEY_D, true)
	await ticks(30)
	check(character.velocity.x > 1.0, "D walks to the right")
	check(character.global_basis.z.x < -0.99, "the character faces where it goes")
	press_key(KEY_D, false)
	await close_scene(main)


func test_walks_where_the_camera_looks() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	camera.turn(Vector2(PI / 2.0, 0.0))
	await ticks(2)
	press_key(KEY_W, true)
	await ticks(30)
	check(character.velocity.x > 2.9, "after a turn to the right, W walks to the right")
	check(absf(character.velocity.z) < 0.1, "and only to the right")
	press_key(KEY_W, false)
	await close_scene(main)


func test_gamepad_walks_jumps_and_looks() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	move_stick(JOY_AXIS_LEFT_Y, -0.6)
	await ticks(30)
	# Half way between the dead zone, 0.2, and the full tilt.
	_check_speed(character, character.walk_speed / 2.0, "a half tilted stick walks slowly")
	move_stick(JOY_AXIS_LEFT_Y, -1.0)
	press_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await ticks(30)
	_check_speed(character, character.run_speed, "the left shoulder button runs")
	press_button(JOY_BUTTON_LEFT_SHOULDER, false)
	move_stick(JOY_AXIS_LEFT_Y, 0.0)
	press_button(JOY_BUTTON_A, true)
	await ticks(5)
	check(not character.is_on_floor(), "the A button jumps")
	press_button(JOY_BUTTON_A, false)
	move_stick(JOY_AXIS_RIGHT_X, 1.0)
	await ticks(15)
	move_stick(JOY_AXIS_RIGHT_X, 0.0)
	check(camera.global_rotation.y < -0.1, "the right stick turns the camera to the right")
	await close_scene(main)


func test_jump_reaches_its_height() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var top := 0.0
	var jumps: Array[bool] = []
	character.jumped.connect(
		func() -> void:
			jumps.append(true),
	)
	press_key(KEY_SPACE, true)
	for tick in 90:
		await physics_frame
		top = maxf(top, character.position.y)
	check(absf(top - character.jump_height) < 0.1, "a jump reaches its height, not %.2f" % top)
	check(character.is_on_floor(), "a held key jumps only once")
	check(jumps.size() == 1, "and `jumped` is sent once, not %d times" % jumps.size())
	press_key(KEY_SPACE, false)
	await close_scene(main)


func test_put_at_a_place_it_is_there_at_once() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	press_key(KEY_W, true)
	await ticks(30)
	press_key(KEY_W, false)
	var place := Transform3D(Basis(Vector3.UP, 1.0), Vector3(3.0, 0.0, 9.0))
	# Two frames for each tick, as on a fast screen: one of them is between two ticks.
	var rate := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 30
	await ticks(5)
	await physics_frame
	character.put_at(place)
	check(character.velocity == Vector3.ZERO, "it stands still")
	await process_frame
	for frame in 4:
		await process_frame
		var seen := character.get_global_transform_interpolated().origin
		check(
			seen.distance_to(place.origin) < 0.05,
			"it is seen there, not on its way at %s" % seen,
		)
	Engine.physics_ticks_per_second = rate
	await ticks(5)
	check(character.position.distance_to(place.origin) < 0.01, "and it stays")
	await close_scene(main)


func test_climbs_only_the_gentle_slope() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	character.position = Vector3(-7.0, 0.0, 0.0)
	press_key(KEY_W, true)
	await ticks(150)
	check(character.position.y > 2.0, "the character climbs 30 degrees")
	check(character.is_on_floor(), "and stays on the slope")
	var speed := character.get_real_velocity().length()
	check(absf(speed - character.walk_speed) < 0.1, "at its walking speed, not %.2f" % speed)
	press_key(KEY_W, false)
	await ticks(30)
	var rest := character.position
	await ticks(60)
	check(character.position.distance_to(rest) < 0.01, "it stands still on the slope")

	character.position = Vector3(7.0, 0.0, -1.0)
	press_key(KEY_W, true)
	press_key(KEY_SHIFT, true)
	var top := 0.0
	for tick in 180:
		await physics_frame
		top = maxf(top, character.position.y)
	check(character.position.z < -2.5, "the character reaches the steep slope")
	check(top < 0.5, "the character does not climb 60 degrees, but got to %.2f" % top)
	press_key(KEY_SHIFT, false)
	press_key(KEY_W, false)
	await close_scene(main)


func test_camera_stays_out_of_the_wall() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	check(absf(_camera_distance(camera) - camera.distance) < 0.05, "in the open, it is far")
	# The near side of the wall is at 11.75.
	press_key(KEY_S, true)
	press_key(KEY_SHIFT, true)
	var farthest := 0.0
	for tick in 120:
		await physics_frame
		await process_frame
		farthest = maxf(farthest, camera.global_position.z)
	press_key(KEY_SHIFT, false)
	press_key(KEY_S, false)
	check(character.position.z > 11.0, "the character backs up to the wall")
	check(farthest < 11.75 - camera.near, "the camera stays out of it, not at %.2f" % farthest)
	check(not character.visible, "the character does not fill the view")
	character.position.z = 4.0
	await ticks(120)
	check(absf(_camera_distance(camera) - camera.distance) < 0.05, "it goes back out")
	check(character.visible, "and shows the character again")
	await close_scene(main)


func test_camera_zooms() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var camera: FollowCamera = main.get_node("Camera")
	var start := camera.distance
	await _turn_wheel(MOUSE_BUTTON_WHEEL_UP, 2)
	await ticks(90)
	var near := start - 2.0 * camera.zoom_step
	check(absf(_camera_distance(camera) - near) < 0.05, "the wheel brings the camera nearer")
	await _turn_wheel(MOUSE_BUTTON_WHEEL_UP, 30)
	check(camera.distance == camera.nearest, "but not into the character")
	var character: Node3D = main.get_node("Character")
	await ticks(90)
	check(character.visible, "which still shows")
	camera.turn(Vector2(0.0, -2.0))
	await ticks(90)
	var way := camera.global_position - character.global_position
	way.y = 0.0
	check(way.length() > camera.nearest - 0.01, "nor from below: %.2f m" % way.length())
	camera.turn(Vector2(0.0, 1.3))
	await _turn_wheel(MOUSE_BUTTON_WHEEL_DOWN, 30)
	check(camera.distance == camera.farthest, "and not away for ever")
	press_button(JOY_BUTTON_DPAD_UP, true)
	press_button(JOY_BUTTON_DPAD_UP, false)
	await ticks(1)
	check(camera.distance == camera.farthest - camera.zoom_step, "the gamepad does it too")
	await close_scene(main)


func test_camera_stays_out_of_the_head() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var animation: CharacterAnimation = character.get_node("Animation")
	var camera: FollowCamera = main.get_node("Camera")
	var start := character.position
	camera.distance = camera.nearest
	await ticks(90)
	for tilt: float in [-65.0, -50.0, -35.0, -20.0]:
		camera.turn(Vector2(0.0, camera.global_rotation.x - deg_to_rad(tilt)))
		# Towards the camera, so that it sees the face, and jumps, which leans the most.
		press_key(KEY_S, true)
		press_key(KEY_SPACE, true)
		var least := INF
		for tick in 40:
			await ticks(1)
			camera._process(0.0) # Where it is for the picture of this moment.
			var place := character.get_global_transform_interpolated()
			var head := place * animation.head_place()
			least = minf(least, head.distance_to(camera.global_position))
		press_key(KEY_S, false)
		press_key(KEY_SPACE, false)
		check(least > 0.24, "at %d degrees it is %.2f m from the head" % [tilt, least])
		await ticks(40)
		character.position = start # Away from the wall.
	await close_scene(main)


func test_camera_resets() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var camera: FollowCamera = main.get_node("Camera")
	var pitch := camera.global_rotation.x
	var distance := camera.distance
	character.face(Vector3.RIGHT)
	camera.turn(Vector2(2.5, 0.4))
	camera.zoom(3.0)
	await ticks(5)
	await tap_key(KEY_C)
	await ticks(90)
	var off := angle_difference(camera.global_rotation.y, character.global_rotation.y)
	check(absf(off) < 0.01, "it is behind the character, not %.2f off" % off)
	check(absf(camera.global_rotation.x - pitch) < 0.01, "with the tilt it had")
	check(absf(_camera_distance(camera) - distance) < 0.05, "and as far as it was")

	camera.turn(Vector2(2.0, 0.0))
	press_button(JOY_BUTTON_RIGHT_STICK, true)
	press_button(JOY_BUTTON_RIGHT_STICK, false)
	await ticks(3)
	camera.turn(Vector2(0.1, 0.0))
	await ticks(1)
	var stopped := camera.global_rotation.y
	await ticks(30)
	check(is_equal_approx(camera.global_rotation.y, stopped), "the player can stop it")
	off = angle_difference(stopped, character.global_rotation.y)
	check(absf(off) > 0.1 and absf(off) < 2.0, "on its way: %.2f" % off)
	await close_scene(main)


func test_camera_stops_at_its_pitch_limits() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var camera: FollowCamera = main.get_node("Camera")
	camera.turn(Vector2(0.0, 10.0))
	await ticks(2)
	check(is_equal_approx(camera.global_rotation.x, camera.lowest_pitch), "the lowest pitch")
	camera.turn(Vector2(0.0, -10.0))
	await ticks(2)
	check(is_equal_approx(camera.global_rotation.x, camera.highest_pitch), "the highest pitch")
	check(camera.global_position.y > 0.0, "the camera stays above the floor")
	await close_scene(main)


func test_keeps_the_controls_of_the_game() -> void:
	InputMap.erase_action("jump")
	InputMap.add_action("jump")
	DefaultInput.add_missing()
	check(InputMap.action_get_events("jump").is_empty(), "an action of the game is not changed")
	InputMap.erase_action("jump")
	DefaultInput.add_missing()
	check(InputMap.action_get_events("jump").size() == 2, "a missing action is added")


func _turn_wheel(way: MouseButton, steps: int) -> void:
	for step in steps:
		press_mouse(way, true)
		press_mouse(way, false)
		await process_frame


func _camera_distance(camera: FollowCamera) -> float:
	var pivot := camera.target.global_position + Vector3.UP * camera.height
	return camera.global_position.distance_to(pivot)


func _check_speed(character: CharacterBody3D, expected: float, message: String) -> void:
	var speed := Vector2(character.velocity.x, character.velocity.z).length()
	check(absf(speed - expected) < 0.05, "%s at %.2f, not %.2f" % [message, expected, speed])


func test_notices_a_failure() -> void:
	var output: Array[String] = []
	var code := _run_failing([], output)
	check(code == 1, "a failed test exits with 1, not %d" % code)
	check("FAIL: sample check" in output[0], "it names the failed check")
	check("FAILED: 2" in output[0], "it counts the check and the script error: " + output[0])
	check("sample end" in output[0], "the tests after an error still run")


func test_runs_only_the_tests_with_a_name() -> void:
	var output: Array[String] = []
	var code := _run_failing(["--only=next_one"], output)
	check(code == 0 and "All tests passed" in output[0], "the failing ones are left out")
	check("sample end" in output[0], "and the chosen one runs")
	output.clear()
	code = _run_failing(["--only=nothing_like_this"], output)
	check(code == 1, "a name that no test has is a failure, not %d" % code)
	check("FAIL: there is a test" in output[0], "it says so: " + output[0])


func test_says_what_it_skips() -> void:
	var output: Array[String] = []
	var code := _run_sample("skipping", [], output)
	check(code == 0 and "All tests passed" in output[0], "a skip is no failure by itself")
	check("SKIPPED: test_a_part_is_left_out: sample reason" in output[0], "but it is named")
	check("in part: 1 of 2 tests" in output[0], "and counted once: " + output[0])
	check("sample end" in output[0], "the rest of that test still runs")
	output.clear()
	code = _run_sample("skipping", ["--no-skips"], output)
	check(code == 1 and "FAILED: 1" in output[0], "with --no-skips it fails: " + output[0])


func test_a_test_with_a_parameter_fails_and_the_run_ends() -> void:
	var output: Array[String] = []
	var code := _run_sample("with_parameter", [], output)
	check(code == 1 and "FAILED: 1" in output[0], "it is a failure: " + output[0])
	check("FAIL: test_needs_a_value needs a value" in output[0], "it is named: " + output[0])
	check("sample end 1" in output[0], "one whose parameter has a value runs")


func test_each_test_starts_clean() -> void:
	var output: Array[String] = []
	var code := _run_sample("untidy", [], output)
	check(code == 0 and "sample end" in output[0], "nothing is left behind: " + output[0])


func test_all_suites_fail_if_one_does() -> void:
	var script := ProjectSettings.globalize_path("res://tests/all.sh")
	for sample: String in ["failing", "stops_early"]:
		var output: Array[String] = []
		var suite := "tests/samples/%s.gd" % sample
		check(OS.execute(script, [suite], output, true) == 1, "%s fails: %s" % [sample, output[0]])
		check("FAILED  " + suite in output[0], "and it is named")


func _run_failing(options: Array[String], output: Array[String]) -> int:
	return _run_sample("failing", options, output)


func _run_sample(sample: String, options: Array[String], output: Array[String]) -> int:
	var arguments: Array[String] = [
		"--headless",
		"--fixed-fps",
		"60",
		"--path",
		ProjectSettings.globalize_path("res://"),
		"--script",
		"res://tests/samples/%s.gd" % sample,
		"--",
	]
	return OS.execute(OS.get_executable_path(), arguments + options, output, true)


func test_model_from_blender() -> void:
	var model := await open_scene("res://tests/samples/model.glb") as Node3D
	var body: MeshInstance3D = model.find_child("Body")
	var arms: MeshInstance3D = model.find_child("Arms")
	var nose: MeshInstance3D = model.find_child("Nose")
	var size := (body.global_transform * body.get_aabb()).size
	check(size.is_equal_approx(Vector3(0.6, 2.0, 0.4)), "it is 2 m tall, not %s" % size)
	check(absf((body.global_transform * body.get_aabb()).position.y) < 0.001, "it stands on 0")
	check(is_equal_approx(arms.get_aabb().size.x, 1.0), "the mirrored arm is there")
	check(nose.get_aabb().get_center().z > 0.2, "it faces +Z")
	var paint := nose.mesh.surface_get_material(0) as BaseMaterial3D
	check(paint.albedo_color.is_equal_approx(Color.RED), "the nose is red")
	var player: AnimationPlayer = model.find_child("AnimationPlayer")
	check(player != null and player.has_animation("Nod"), "its animation is there")
	check(model.find_children("*", "Camera3D").is_empty(), "the camera is left out")
	check(model.find_children("*", "Light3D").is_empty(), "the light is left out")
	await close_scene(model)


func test_model_faces_where_the_character_walks() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var model := (load("res://tests/samples/model.glb") as PackedScene).instantiate()
	character.get_node("Model").add_child(model)
	press_key(KEY_D, true)
	await ticks(30)
	press_key(KEY_D, false)
	var nose: MeshInstance3D = model.find_child("Nose")
	var ahead := nose.to_global(nose.get_aabb().get_center()) - character.global_position
	check(ahead.x > 0.2, "the nose points to where it walks, not %s" % ahead)
	await close_scene(main)


func test_a_camera_stays_when_its_target_is_gone() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var camera: FollowCamera = main.get_node("Camera")
	var place := camera.global_position
	main.get_node("Character").free()
	camera.reset()
	camera.zoom(1.0)
	await ticks(10)
	check(camera.global_position.is_equal_approx(place), "it stays where it was")
	await close_scene(main)


## Those of a test that was killed.
func test_old_files_of_tests_are_removed() -> void:
	var files := {
		"user://test_save_old.dat": true,
		"user://test_settings_old.json": true,
		"user://test_save_new.dat": false,
		"user://other_old.dat": true,
	}
	for path: String in files:
		FileAccess.open(path, FileAccess.WRITE).close()
		if files[path]:
			OS.execute("touch", ["-d", "2 hours ago", ProjectSettings.globalize_path(path)])
	_remove_old_files()
	check(not FileAccess.file_exists("user://test_save_old.dat"), "an old saved game goes")
	check(not FileAccess.file_exists("user://test_settings_old.json"), "old settings too")
	check(FileAccess.file_exists("user://test_save_new.dat"), "one in use now stays")
	check(FileAccess.file_exists("user://other_old.dat"), "and what is not of a test")
	for path: String in files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_a_tick_is_one_tick() -> void:
	var start := Engine.get_physics_frames()
	for index in 10:
		await tick()
	var count := Engine.get_physics_frames() - start
	check(count == 10, "10 ticks are 10, not %d" % count)
