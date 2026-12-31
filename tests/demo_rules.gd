extends "res://tests/demo_player.gd"
## How the demo is lost, started again and continued:
##   godot --headless --fixed-fps 60 --path . --script res://tests/demo_rules.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const SWORD := "res://addons/selenyte/items/sword.tres"


func test_exit_needs_every_crystal() -> void:
	var game := await _open_game()
	game.get_node("Character").position = Vector3(29.0, 1.0, 1.0)
	await _run_to(game, Vector3(29.0, 1.0, -2.0))
	check(game.state == game.State.PLAYING, "the exit does nothing with crystals left")
	check(game._index == 0, "and it is still the first level")
	await close_scene(game)


func test_time_runs_out() -> void:
	var game := await _open_game()
	await ticks(60)
	check(game.time_left == game.get_node("Level").time_limit, "the time waits for the first step")
	await _run_to(game, Vector3(0.0, 0.0, 0.0))
	game.time_left = 10.1
	check(await hears(game.get_node("Sounds/Tick"), 10), "the last seconds tick")
	game.time_left = 0.5
	var heard := await hears(game.get_node("Sounds/Lose"), 40)
	check(game.state == game.State.LOST, "no time left loses the game")
	check(heard, "with its sound")
	var character: ThirdPersonCharacter = game.get_node("Character")
	var place := character.position
	press_key(KEY_W, true)
	await ticks(20)
	press_key(KEY_W, false)
	check(character.position.is_equal_approx(place), "and the character stops")
	await try_picture("lost")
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
	check(character.health.current == 4, "with a heart less, not %d" % character.health.current)
	character.position = Vector3(0.0, -7.9, 9.0)
	character.health.protect(5.0)
	await ticks(10)
	check(character.health.current == 3, "also just after a hit or a roll")
	await try_picture("fallen")
	character.health.put(1)
	character.position = Vector3(0.0, -7.9, 9.0)
	await ticks(10)
	check(character.health.is_dead(), "the last heart too")
	await ticks(120)
	check(game.get_node("Menu").visible, "and then the game is lost")
	await tap_key(KEY_ENTER)
	await ticks(5)
	check(character.health.current == 5, "Try again gives them back")
	await close_scene(game)


func test_enemies_start_with_all_their_health_after_hard_is_chosen() -> void:
	var game := await _open_game(true)
	Difficulty.choose(self, true)
	for again: String in ["Restart", "New game"]:
		if again == "Restart":
			await tap_key(KEY_R)
		else:
			game.start_new_game()
		await ticks(2)
		for enemy: Enemy in game.get_node("Level/Enemies").get_children():
			var health := enemy.health
			check(
				health.current == health.maximum,
				"%s: %s has %d of %d" % [again, enemy.name, health.current, health.maximum],
			)
	Difficulty.choose(self, false)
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
	await try_picture("saved")
	character.position = Vector3(0.0, 0.0, 9.0)
	await ticks(120)
	check(character.position.distance_to(Vector3(1.5, 2.7, -15.0)) < 0.2, "a fall ends there")
	game.time_left = 0.1
	await ticks(10)
	await try_picture("try_again")
	await tap_key(KEY_ENTER)
	check(absf(game.time_left - time) < 0.2, "Try again has the time of the checkpoint")
	check(game.crystals_left() == 5 and character.health.current == 5, "and its crystal")
	await close_scene(game)

	game = await open_scene(DEMO)
	await try_picture("continue")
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


func test_saves_again_at_a_checkpoint() -> void:
	var game := await _open_game()
	var character: ThirdPersonCharacter = game.get_node("Character")
	await _run_to(game, Vector3(3.0, 0.0, -3.0))
	character.position = Vector3(1.5, 2.8, -15.0)
	await ticks(200)
	character.health.take(2)
	await ticks(5)
	await try_picture("save_again")
	var time: float = game.time_left
	await tap_key(KEY_F)
	check(character.health.current == 3, "saving again gives no health back")
	await ticks(60)
	game.time_left = 0.1
	await ticks(10)
	await tap_key(KEY_ENTER)
	check(absf(game.time_left - time) < 0.2, "Try again goes back to the second time")
	check(character.health.current == 3, "with the health of then")
	await close_scene(game)


func test_goes_on_in_the_second_level() -> void:
	var game := await _open_game()
	var character: ThirdPersonCharacter = game.get_node("Character")
	character.inventory.add(load(SWORD))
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


func test_a_level_that_does_not_exist() -> void:
	var game := await _open_game()
	game._start_level(1)
	var saved := SaveGame.capture(game)
	await close_scene(game)
	for level: Variant in [99, -1, "two", null]:
		var changed := saved.duplicate(true)
		changed["."].level = level
		SaveGame.write(changed)
		game = await open_scene(DEMO)
		await tap_key(KEY_ENTER)
		await ticks(5)
		check(game._index == 0 and game.crystals_left() == 6, "level %s: the first one" % level)
		check(not paused and SaveGame.exists(), "it is played, and the file is kept")
		await close_scene(game)
	for start: Variant in [
		{ "a": 1 },
		{ ".": { "level": 99 } },
		7,
		{ ".": { "level": 1 }, "Character": 7 },
	]:
		var changed := saved.duplicate(true)
		changed["."].start = start
		changed["."].erase("time_left")
		changed["."].erase("taken")
		SaveGame.write(changed)
		game = await open_scene(DEMO)
		await tap_key(KEY_ENTER)
		await ticks(5)
		check(game._index == 1 and game.crystals_left() == 5, "the second level is there")
		check(game.time_left == game.get_node("Level").time_limit, "with all its time")
		await tap_key(KEY_R)
		await ticks(5)
		check(game._index == 1 and game.state == game.State.READY, "Restart works")
		await close_scene(game)


func test_a_new_game_from_any_level() -> void:
	var game := await _open_game()
	var character: ThirdPersonCharacter = game.get_node("Character")
	for lost: bool in [false, true]:
		character.inventory.add(load(SWORD))
		character.experience.gain(5)
		game._start_level(1)
		SaveGame.write(game._level_start)
		await ticks(5)
		if lost:
			await _run_to(game, Vector3(3.0, 0.0, -2.0))
			game.time_left = 0.1
			await ticks(10)
		else:
			await tap_key(KEY_ESCAPE)
		var button: Button = game.get_node_or_null("Menu/%New")
		check(button != null and button.is_visible_in_tree(), "the menu offers a new game")
		if button == null:
			break
		await try_picture("new_game_lost" if lost else "new_game")
		button.grab_focus()
		await tap_key(KEY_ENTER)
		await ticks(5)
		check(not game.get_node("Menu").visible and game._index == 0, "it is in the first level")
		check(game.crystals_left() == 6, "with every crystal")
		check(game.time_left == game.get_node("Level").time_limit, "and all the time")
		check(character.inventory.held == null, "with empty hands")
		check(character.experience.points == 0, "and no experience")
		check(not SaveGame.exists(), "the saved game is forgotten")
	await close_scene(game)


## An enemy's blow comes in the tick in which the player gets to the last exit. With a
## crystal left the exit is shut, which shows that the blow is in time.
func test_a_blow_in_the_tick_of_the_win() -> void:
	var game := await _open_game(true)
	var character: ThirdPersonCharacter = game.get_node("Character")
	for wins: bool in [false, true]:
		game._start_level(2)
		game.get_node("Level/Enemies/Boss").free()
		for crystal: Node3D in game._crystals:
			crystal.hide()
		game._crystals[0].visible = not wins
		await ticks(5)
		var enemy: Enemy = game.get_node("Level/Enemies/YardRight")
		await tick()
		game.state = game.State.PLAYING
		character.health.put(1)
		character.put_at(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.74, -61.6)))
		enemy.put_at(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.74, -60.5)))
		enemy.attack._go(Attack.Step.SWING, 0.001)
		await tick()
		if not wins:
			check(character.health.is_dead(), "the blow comes in this tick")
			check(game.state == game.State.LOST, "and loses the game with the exit shut")
			game.start_new_game()
			await ticks(5)
			continue
		check(game.state == game.State.WON, "with the exit open, the game is won")
		await ticks(120)
		check(game.state == game.State.WON and not character.health.is_dead(), "and stays won")
		check(game.get_node("Menu/%Title").text == "You made it!", "as the menu says")
		await tap_key(KEY_ENTER)
		await ticks(5)
		check(game._index == 0 and game.crystals_left() == 6, "Play again is the whole game")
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
	await try_picture("defeated")
	await ticks(60)
	check(game.get_node("Menu").visible, "then the end is shown")
	await tap_key(KEY_ENTER)
	await ticks(5)
	check(character.health.current == 5, "and a new game gives all the health back")
	await close_scene(game)
