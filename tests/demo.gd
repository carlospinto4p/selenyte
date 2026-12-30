extends PlayTest
## Plays the demo with the keyboard:
##   godot --headless --fixed-fps 60 --path . --script res://tests/demo.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const DEMO := "res://demo/main.tscn"


func test_can_be_won() -> void:
	var game := await _open_game()
	await _picture("start")
	await _run_to(game, Vector3(3.0, 0.0, -3.0))
	check(game.crystals_left() == 5, "the first crystal is collected")
	await _run_to(game, Vector3(-3.0, 0.0, 0.0))
	await _run_to(game, Vector3(-10.5, 0.8, 0.0), true)
	await _run_to(game, Vector3(-10.5, 1.7, -6.5), true)
	await _picture("left")
	await _run_to(game, Vector3(-4.0, 0.0, -4.0), true)
	await _run_to(game, Vector3(0.0, 0.0, -5.0))
	await _run_to(game, Vector3(0.0, 2.7, -15.0))
	await _run_to(game, Vector3(-2.0, 2.7, -19.0))
	await _run_to(game, Vector3(1.0, 2.7, -17.5))
	await _picture("top")
	await _run_to(game, Vector3(8.5, 3.4, -17.5), true)
	check(not game.get_node("Exit/Light").visible, "the exit is dark with a crystal left")
	await _run_to(game, Vector3(8.5, 4.2, -11.0), true)
	check(game.crystals_left() == 0, "all are collected, not %d left" % game.crystals_left())
	check(game.get_node("Exit/Light").visible, "the exit lights up")
	await _picture("exit")
	await _run_to(game, Vector3(10.0, 1.0, -4.5), true)
	await _run_to(game, Vector3(11.0, 1.0, -2.0))
	check(game.state == game.State.WON, "the exit wins the game")
	check(game.get_node("Sounds/Win").playing, "with its sound")
	check(game.get_node("Menu").visible, "the end is shown")
	print("Won with %.1f s left of %.0f" % [game.time_left, game.time_limit])
	await _picture("won")

	await tap_key(KEY_ESCAPE)
	check(game.get_node("Menu").visible, "Escape does not skip the end")
	await tap_key(KEY_R)
	await ticks(5)
	check(game.state == game.State.READY, "R starts again")
	check(game.crystals_left() == 6, "with every crystal back")
	check(game.time_left == game.time_limit, "and all the time")
	check(not game.get_node("Menu").visible, "and no end on the screen")
	press_key(KEY_W, true)
	await ticks(20)
	press_key(KEY_W, false)
	check(game.state == game.State.PLAYING, "and the character moves again")
	await close_scene(game)


func test_exit_needs_every_crystal() -> void:
	var game := await _open_game()
	game.get_node("Character").position = Vector3(11.0, 1.0, 1.0)
	await _run_to(game, Vector3(11.0, 1.0, -2.0))
	check(game.state == game.State.PLAYING, "the exit does nothing with crystals left")
	await close_scene(game)


func test_time_runs_out() -> void:
	var game := await _open_game()
	await ticks(60)
	check(game.time_left == game.time_limit, "the time waits for the first step")
	await _run_to(game, Vector3(0.0, 0.0, 0.0))
	game.time_left = 10.1
	check(await hears(game.get_node("Sounds/Tick"), 10), "the last seconds tick")
	game.time_left = 0.5
	await ticks(40)
	check(game.state == game.State.LOST, "no time left loses the game")
	check(game.get_node("Sounds/Lose").playing, "with its sound")
	var character: ThirdPersonCharacter = game.get_node("Character")
	var place := character.position
	press_key(KEY_W, true)
	await ticks(20)
	press_key(KEY_W, false)
	check(character.position.is_equal_approx(place), "and the character stops")
	await _picture("lost")
	press_button(JOY_BUTTON_A, true)
	await ticks(1)
	press_button(JOY_BUTTON_A, false)
	await ticks(5)
	check(game.state == game.State.READY, "A on the gamepad chooses Play again")
	await close_scene(game)


func test_a_fall_goes_back_to_the_start() -> void:
	var game := await _open_game()
	await _run_to(game, Vector3(3.0, 0.0, -3.0))
	var character: ThirdPersonCharacter = game.get_node("Character")
	character.position = Vector3(0.0, 0.0, 9.0)
	await ticks(120)
	check(character.position.distance_to(Vector3(0.0, 0.0, 3.0)) < 0.1, "it is at the start")
	check(game.crystals_left() == 5, "with the crystal it had")
	check(game.state == game.State.PLAYING, "and the game goes on")
	await close_scene(game)


## Opens the demo and chooses Play.
func _open_game() -> Node:
	var game := await open_scene(DEMO)
	check(game.get_node("Menu").visible, "the demo starts with its menu")
	await tap_key(KEY_ENTER)
	check(not game.get_node("Menu").visible, "Enter chooses Play")
	return game


## Runs straight to a place, by turning the camera to it and holding W. With
## `jump`, it jumps at the edge of what it stands on.
func _run_to(game: Node, place: Vector3, jump := false) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	press_key(KEY_SHIFT, true)
	press_key(KEY_W, true)
	for tick in 300:
		var way := place - character.position
		way.y = 0.0
		if way.length() < 0.4 and character.is_on_floor():
			break
		if way.length() < 0.4 or game.state in [game.State.WON, game.State.LOST]:
			press_key(KEY_W, false)
			if not character.is_on_floor():
				await ticks(1)
				continue
			break
		camera.turn(Vector2(angle_difference(atan2(-way.x, -way.z), camera.rotation.y), 0.0))
		if jump and character.is_on_floor() and _at_an_edge(character, way.normalized()):
			press_key(KEY_SPACE, true)
			jump = false
		await ticks(1)
	press_key(KEY_SPACE, false)
	press_key(KEY_W, false)
	press_key(KEY_SHIFT, false)
	await ticks(20)
	var missed := Vector2(place.x - character.position.x, place.z - character.position.z)
	check(missed.length() < 1.5, "it gets to %s, not %s" % [place, character.position])


func _at_an_edge(character: ThirdPersonCharacter, way: Vector3) -> bool:
	var from := character.position + way * 0.4 + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0)
	ray.exclude = [character.get_rid()]
	return character.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)
