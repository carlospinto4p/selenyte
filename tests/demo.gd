extends PlayTest
## Plays the demo with the keyboard:
##   godot --headless --fixed-fps 60 --path . --script res://tests/demo.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const DEMO := "res://demo/main.tscn"


func test_can_be_won() -> void:
	var game := await _open_game(true)
	await _picture("start")
	await _fight(game, "Start")
	await _run_to(game, Vector3(3.0, 0.0, -3.0))
	check(game.crystals_left() == 5, "the first crystal is collected")
	await _run_to(game, Vector3(-3.0, 0.0, 0.0))
	await _run_to(game, Vector3(-10.5, 0.8, 0.0), true)
	await _run_to(game, Vector3(-10.5, 1.7, -6.5), true)
	var character: ThirdPersonCharacter = game.get_node("Character")
	check(character.inventory.held != null, "the sword is in the hand")
	await _picture("left")
	await _run_to(game, Vector3(-4.0, 0.0, -4.0), true)
	await _run_to(game, Vector3(0.0, 0.0, -5.0))
	await _run_to(game, Vector3(0.0, 2.7, -15.0))
	await _fight(game, "Top")
	await _run_to(game, Vector3(-2.0, 2.7, -19.0))
	await _run_to(game, Vector3(1.0, 2.7, -17.5))
	await _picture("top")
	await _run_to(game, Vector3(8.5, 3.4, -17.5), true)
	check(not game.get_node("Level/Exit/Light").visible, "the exit is dark with a crystal left")
	await _run_to(game, Vector3(8.5, 4.2, -11.0), true)
	check(game.crystals_left() == 0, "all are collected, not %d left" % game.crystals_left())
	check(game.get_node("Level/Exit/Light").visible, "the exit lights up")
	await _picture("exit")
	await _run_to(game, Vector3(10.0, 1.0, -4.5), true)
	await _fight(game, "End")
	check(SaveGame.exists(), "a checkpoint saves the game")
	await _run_to(game, Vector3(14.0, 1.0, -2.5))
	await _run_to(game, Vector3(13.8, 1.0, 1.0))
	check(game.get_node("Level/Door").is_open, "the switch opens the door")
	await _picture("switch")
	await _run_to(game, Vector3(13.8, 1.0, -2.0))
	var platform: MovingPlatform = game.get_node("Level/Platform")
	await _wait_for(platform, 0.0)
	await _run_to(game, Vector3(16.6, 1.0, -2.0))
	await _wait_for(platform, 1.0)
	await _picture("platform")
	await _run_to(game, Vector3(24.3, 1.0, -2.0))
	await _picture("door")
	await _run_to(game, Vector3(29.0, 1.0, -2.0))
	check(game.get_node("Level/Crystals").get_child_count() == 5, "it leads to the second level")
	print("Level 1: %.1f s and %d hearts left" % [game.time_left, character.health.current])
	check(character.inventory.held != null, "the sword comes along")
	check(SaveGame.exists(), "the start of the second level is saved")
	await ticks(60)
	await _picture("night")

	await _run_to(game, Vector3(3.0, 0.0, -2.0))
	await _run_to(game, Vector3(0.0, 0.0, -4.0))
	await _run_to(game, Vector3(0.0, 0.0, -15.0))
	await _picture("bridge")
	await _run_to(game, Vector3(1.5, 0.0, -18.5))
	await _fight(game, "Left")
	await _fight(game, "Right")
	await _fight(game, "Swordsman")
	print("After the arena: %d hearts" % character.health.current)
	await _run_to(game, Vector3(-5.5, 0.0, -30.5))
	await _run_to(game, Vector3(-6.0, 0.0, -25.5))
	await _run_to(game, Vector3(-13.0, 0.8, -26.0), true)
	await _run_to(game, Vector3(-14.0, 0.8, -25.0))
	await _picture("switch_left")
	var door: Door = game.get_node("Level/Door")
	check(not door.is_open, "one switch is not enough")
	await _run_to(game, Vector3(-6.0, 0.0, -25.0), true)
	await _run_to(game, Vector3(6.8, 0.0, -25.0))
	platform = game.get_node("Level/Platform")
	await _wait_for(platform, 0.0)
	await _run_to(game, Vector3(9.6, 0.0, -25.0))
	await _wait_for(platform, 1.0)
	await _run_to(game, Vector3(14.3, 3.0, -26.0))
	await _run_to(game, Vector3(15.0, 3.0, -25.0))
	check(door.is_open, "both switches open the door")
	check(game.crystals_left() == 0, "all are collected, not %d left" % game.crystals_left())
	await _picture("switch_right")
	await _run_to(game, Vector3(5.5, 0.0, -29.5), true)
	await _run_to(game, Vector3(0.0, 0.0, -32.5))
	await _picture("gate")
	await _run_to(game, Vector3(0.0, 0.0, -39.0))
	check(game.state == game.State.WON, "the exit wins the game")
	check(game.get_node("Sounds/Win").playing, "with its sound")
	check(game.get_node("Menu").visible, "the end is shown")
	print("Level 2: %.1f s and %d hearts left" % [game.time_left, character.health.current])
	await _picture("won")

	await tap_key(KEY_ESCAPE)
	check(game.get_node("Menu").visible, "Escape does not skip the end")
	await tap_key(KEY_R)
	await ticks(5)
	check(game.state == game.State.READY, "R starts again")
	check(game.crystals_left() == 6, "in the first level, with every crystal back")
	check(character.inventory.items.is_empty(), "and empty hands")
	check(not SaveGame.exists(), "and nothing saved")
	check(not game.get_node("Level/Door").is_open, "and the door shut")
	check(game.time_left == game.get_node("Level").time_limit, "and all the time")
	for enemy: Enemy in game.get_node("Level/Enemies").get_children():
		check(enemy.visible and enemy.health.current == 3, "and every enemy")
	check(not game.get_node("Menu").visible, "and no end on the screen")
	press_key(KEY_W, true)
	await ticks(20)
	press_key(KEY_W, false)
	check(game.state == game.State.PLAYING, "and the character moves again")
	await close_scene(game)


func test_exit_needs_every_crystal() -> void:
	var game := await _open_game()
	game.get_node("Character").position = Vector3(29.0, 1.0, 1.0)
	await _run_to(game, Vector3(29.0, 1.0, -2.0))
	check(game.state == game.State.PLAYING, "the exit does nothing with crystals left")
	await close_scene(game)


func test_time_runs_out() -> void:
	var game := await _open_game()
	await ticks(60)
	check(game.time_left == game.get_node("Level").time_limit, "the time waits for the first step")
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


func test_goes_on_from_a_checkpoint() -> void:
	var game := await _open_game()
	var character: ThirdPersonCharacter = game.get_node("Character")
	await _run_to(game, Vector3(3.0, 0.0, -3.0))
	character.health.take(2)
	character.position = Vector3(1.5, 2.8, -15.0)
	await ticks(5)
	var time: float = game.time_left
	check(character.health.current == 5, "a checkpoint gives the health back")
	await ticks(30)
	await _picture("saved")
	character.position = Vector3(0.0, 0.0, 9.0)
	await ticks(120)
	check(character.position.distance_to(Vector3(1.5, 2.7, -15.0)) < 0.2, "a fall ends there")
	game.time_left = 0.1
	await ticks(10)
	await _picture("try_again")
	await tap_key(KEY_ENTER)
	check(absf(game.time_left - time) < 0.2, "Try again has the time of the checkpoint")
	check(game.crystals_left() == 5 and character.health.current == 5, "and its crystal")
	await close_scene(game)

	game = await open_scene(DEMO)
	await _picture("continue")
	await tap_key(KEY_ENTER)
	await ticks(5)
	check(game.crystals_left() == 5, "Continue brings it back another day")
	character = game.get_node("Character")
	check(character.position.distance_to(Vector3(1.5, 2.7, -15.0)) < 0.2, "at the checkpoint")
	await close_scene(game)

	game = await open_scene(DEMO)
	await tap_key(KEY_DOWN)
	await tap_key(KEY_ENTER)
	await ticks(5)
	check(game.crystals_left() == 6 and not SaveGame.exists(), "New game forgets it")
	await close_scene(game)


func test_goes_on_in_the_second_level() -> void:
	var game := await _open_game()
	var character: ThirdPersonCharacter = game.get_node("Character")
	character.inventory.add(load("res://addons/selenyte/items/sword.tres"))
	game._start_level(1)
	SaveGame.write(game._level_start)
	await ticks(5)
	await _run_to(game, Vector3(3.0, 0.0, -2.0))
	check(game.crystals_left() == 4, "a crystal is taken")
	await tap_key(KEY_R)
	await ticks(5)
	check(game.crystals_left() == 5, "Restart starts this level again")
	check(character.inventory.held != null, "with what the player brought")
	character.position = Vector3(2.0, 0.1, -18.5)
	await ticks(5)
	await close_scene(game)

	game = await open_scene(DEMO)
	await tap_key(KEY_ENTER)
	await ticks(5)
	character = game.get_node("Character")
	check(game.crystals_left() == 5 and game._index == 1, "Continue is in the second level")
	check(character.position.distance_to(Vector3(2.0, 0.0, -18.5)) < 0.2, "at its checkpoint")
	check(character.inventory.held != null, "with the sword")
	await tap_key(KEY_R)
	await ticks(5)
	check(character.position.distance_to(Vector3(0.0, 0.0, 3.0)) < 0.1, "and Restart its start")
	check(game._index == 1 and not game.get_node("Level/CheckpointArena").is_up, "with no flag up")
	await close_scene(game)


func test_losing_the_fight() -> void:
	var game := await _open_game(true)
	var character: ThirdPersonCharacter = game.get_node("Character")
	character.position = Vector3(-3.0, 0.0, -2.0)
	for tick in 1200:
		await ticks(1)
		if character.health.is_dead():
			break
	check(character.health.is_dead(), "an enemy defeats who does nothing")
	check(not game.get_node("Menu").visible, "the fall is seen first")
	await ticks(60)
	await _picture("defeated")
	await ticks(60)
	check(game.get_node("Menu").visible, "then the end is shown")
	await tap_key(KEY_ENTER)
	await ticks(5)
	check(character.health.current == 5, "and a new game gives all the health back")
	await close_scene(game)


## Opens the demo and chooses Play. The enemies would disturb most of the tests.
func _open_game(with_enemies := false) -> Node:
	var game := await open_scene(DEMO)
	if not with_enemies:
		for enemy in game.get_node("Level/Enemies").get_children():
			enemy.free()
	check(game.get_node("Menu").visible, "the demo starts with its menu")
	await tap_key(KEY_ENTER)
	check(not game.get_node("Menu").visible, "Enter chooses Play")
	return game


## Runs straight to a place, by turning the camera to it and holding W. With
## `jump`, it jumps at the edge of what it stands on.
func _run_to(game: Node, place: Vector3, jump := false) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	var level: Node = game.get_node("Level")
	press_key(KEY_SHIFT, true)
	press_key(KEY_W, true)
	for tick in 300:
		if game.get_node("Level") != level: # Through the exit.
			press_key(KEY_W, false)
			press_key(KEY_SHIFT, false)
			return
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


func _wait_for(platform: MovingPlatform, amount: float) -> void:
	for tick in 600:
		if platform.amount == amount:
			return
		await ticks(1)
	check(false, "the platform never gets to %.0f" % amount)


## Walks up to an enemy and hits it with the mouse button until it falls.
func _fight(game: Node, name: String) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	var enemy: Enemy = game.get_node("Level/Enemies/" + name)
	for tick in 600:
		var way := enemy.global_position - character.global_position
		way.y = 0.0
		camera.turn(Vector2(angle_difference(atan2(-way.x, -way.z), camera.rotation.y), 0.0))
		press_key(KEY_W, way.length() > 1.3)
		press_mouse(MOUSE_BUTTON_LEFT, way.length() < 1.7 and tick % 4 < 2)
		await ticks(1)
		if enemy.health.is_dead():
			break
	press_key(KEY_W, false)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	await _picture("fight_" + name.to_lower())
	check(enemy.health.is_dead(), "the enemy %s is defeated" % name)
	await ticks(20)


func _at_an_edge(character: ThirdPersonCharacter, way: Vector3) -> bool:
	var from := character.position + way * 0.4 + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0)
	ray.exclude = [character.get_rid()]
	return character.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)
