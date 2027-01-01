extends PlayTest
## The tests that need a window:
##   addons/selenyte/testing/run_in_window.sh res://tests/window.gd


func test_mouse_turns_the_camera_while_captured() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var camera: FollowCamera = main.get_node("Camera")
	var start := camera.global_rotation
	move_mouse(Vector2(200.0, 100.0))
	await ticks(2)
	var turned := camera.global_rotation - start
	var expected := Vector3(-100.0, -200.0, 0.0) * camera.mouse_speed
	check(turned.is_equal_approx(expected), "the mouse turns the camera right and down")

	press_key(KEY_ESCAPE, true)
	press_key(KEY_ESCAPE, false)
	await ticks(2)
	start = camera.global_rotation
	move_mouse(Vector2(200.0, 100.0))
	await ticks(2)
	check(camera.global_rotation.is_equal_approx(start), "Escape frees the mouse")
	await close_scene(main)


func test_pictures_and_speed() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	await ticks(60)
	await save_picture("start")
	var speed := await measure_speed("the test scene")
	check(speed > 0.0 and speed < 1000.0, "a frame takes a while: %.2f ms" % speed)
	character.position = Vector3(-7.0, 1.6, -5.0)
	await ticks(60)
	await save_picture("slope")
	character.position = Vector3(3.0, 0.0, 11.0)
	await ticks(60)
	await save_picture("wall")
	character.position = Vector3(3.0, 0.0, 4.0)
	character.rotation.y = deg_to_rad(150.0)
	var model := (load("res://tests/samples/model.glb") as PackedScene).instantiate()
	for part in character.get_node("Model").get_children():
		part.queue_free()
	character.get_node("Model").add_child(model)
	await ticks(120)
	await save_picture("model")
	await close_scene(main)
