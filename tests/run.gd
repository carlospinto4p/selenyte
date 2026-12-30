extends SceneTree
## Runs the tests and exits with 1 if any fails:
##   godot --headless --path . --script res://tests/run.gd

var _failures := 0


func _initialize() -> void:
	await _test_ball_lands_on_the_floor()
	print("FAILED: %d" % _failures if _failures else "All tests passed")
	quit(1 if _failures else 0)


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
