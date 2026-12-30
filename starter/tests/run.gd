extends PlayTest
## The tests that need no window:
##   godot --headless --fixed-fps 60 --path . --script res://tests/run.gd


func test_the_character_walks() -> void:
	var main := await open_scene("res://main.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	await tap_key(KEY_ENTER)
	press_key(KEY_W, true)
	await ticks(30)
	press_key(KEY_W, false)
	check(character.position.z < -1.0, "W walks away from the camera")
	check(character.is_on_floor(), "the character is on the floor")
	await close_scene(main)
