extends PlayTest
## The first test leaves everything as it is not at the start, on purpose. `tests/run.gd` runs it
## to see that the second one starts clean.

var _first_random := 0


func test_a_leaves_everything() -> void:
	_first_random = randi()
	await open_scene("res://tests/samples/playground.tscn")
	GameMenu.keep_setting("own", "left behind")
	SaveGame.write({ "Character": { } })
	Difficulty.is_hard = true
	press_key(KEY_W, true)
	press_key(KEY_E, true)
	press_mouse(MOUSE_BUTTON_LEFT, true)
	press_button(JOY_BUTTON_A, true)
	move_stick(JOY_AXIS_LEFT_X, 1.0)
	await ticks(2)
	check(_is_anything_pressed(), "sample: the keys are pressed")
	paused = true


func test_b_starts_clean() -> void:
	check(root.get_child_count() == 0, "sample: no scene is left: %s" % [root.get_children()])
	check(GameMenu.kept_setting("own", "") == "", "sample: no setting is left")
	check(not SaveGame.exists(), "sample: no saved game is left")
	check(not Difficulty.is_hard, "sample: it is not hard")
	check(not paused, "sample: it is not paused")
	check(not _is_anything_pressed(), "sample: nothing is pressed")
	check(randi() == _first_random, "sample: the random numbers start again")
	print("sample end")


func _is_anything_pressed() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_E)
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		or Input.get_joy_axis(0, JOY_AXIS_LEFT_X) != 0.0
		or Input.is_action_pressed("move_forward") or Input.is_action_pressed("attack")
	)
