extends PlayTest
## Experience and upgrades:
##   godot --headless --fixed-fps 60 --path . --script res://tests/progress.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const DEMO := "res://demo/main.tscn"
const FOLDER := "res://addons/selenyte/progress/"

var _game: Node
var _player: ThirdPersonCharacter
var _experience: Experience
var _screen: UpgradeScreen


func test_a_defeated_enemy_counts_once() -> void:
	await _open()
	var enemy: Enemy = _game.get_node("Level/Enemies/Start")
	enemy.sight = 0.0
	enemy.global_position = Vector3(0.0, 0.0, 1.8)
	_player.rotation.y = 0.0
	for blow in 3:
		check(_experience.points == 0, "nothing for a hit")
		press_mouse(MOUSE_BUTTON_LEFT, true)
		await ticks(2)
		press_mouse(MOUSE_BUTTON_LEFT, false)
		await ticks(40)
		_player.global_position = enemy.global_position + Vector3.BACK * 1.2
	check(enemy.health.is_dead(), "it is defeated")
	check(_experience.points == 10, "it gives 10, not %d" % _experience.points)

	var other: Enemy = _game.get_node("Level/Enemies/Top")
	_experience.first_step = 100
	other.be_hit(1, Vector3.ZERO)
	_player.attack.hit.emit(other)
	other.health.take(9)
	check(_experience.points == 20, "one that falls after a hit counts")
	_game.get_node("Level/Enemies/End").health.take(9)
	check(_experience.points == 20, "one that nobody hit does not")
	await close_scene(_game)


func test_an_enemy_counts_again_after_a_restart() -> void:
	await _open()
	var first_moment := SaveGame.capture(_game)
	var enemy: Enemy = _game.get_node("Level/Enemies/Start")
	for time: String in ["first", "second"]:
		enemy.be_hit(9, Vector3.ZERO)
		_player.attack.hit.emit(enemy)
		check(_experience.points == 10, "the %s time: %d" % [time, _experience.points])
		SaveGame.restore(_game, first_moment)
		check(_experience.points == 0 and not enemy.health.is_dead(), "then all starts again")
	await close_scene(_game)


func test_a_hit_before_a_restart_does_not_count_after_it() -> void:
	await _open()
	var first_moment := SaveGame.capture(_game)
	var enemy: Enemy = _game.get_node("Level/Enemies/Start")
	enemy.be_hit(1, Vector3.ZERO)
	_player.attack.hit.emit(enemy)
	SaveGame.restore(_game, first_moment)
	enemy.health.take(9)
	check(_experience.points == 0, "nobody hit it since, so not %d" % _experience.points)
	SaveGame.restore(_game, first_moment)
	enemy.be_hit(1, Vector3.ZERO)
	_player.attack.hit.emit(enemy)
	enemy.health.take(9)
	check(_experience.points == 10, "a new hit counts again, not %d" % _experience.points)
	await close_scene(_game)


func test_an_enemy_defeated_with_magic_counts() -> void:
	await _open()
	var enemy: Enemy = _game.get_node("Level/Enemies/Start")
	enemy.sight = 0.0
	enemy.walk_speed = 0.0
	_player.rotation.y = 0.0
	for cast in 3:
		if enemy.health.is_dead():
			break
		check(_experience.points == 0, "nothing for a hit")
		enemy.global_position = _player.global_position + Vector3.FORWARD * 4.0
		await ticks(2)
		check(_player.magic.cast(), "there is mana")
		await ticks(60)
	check(enemy.health.is_dead(), "it is defeated")
	check(_experience.points == 10, "it gives 10, not %d" % _experience.points)
	await close_scene(_game)


func test_a_level_heals_only_on_easy() -> void:
	await _open()
	for hard: bool in [true, false]:
		Difficulty.choose(self, hard)
		_player.health.put(2)
		_experience.gain(_experience.step())
		_experience.choose(load(FOLDER + "speed.tres"))
		var now := _player.health.current
		check(now == (2 if hard else 5), "hard %s: %d hearts" % [hard, now])
	await close_scene(_game)


func test_each_level_needs_more() -> void:
	await _open()
	_experience.gain(19)
	check(_experience.level == 1, "19 is not enough")
	_experience.gain(1)
	check(_experience.level == 2 and _experience.points == 0, "20 is")
	_experience.gain(29)
	check(_experience.level == 2, "then it is 30")
	_experience.gain(1 + 40 + 5)
	check(_experience.level == 4 and _experience.points == 5, "two at once, and the rest is kept")
	check(_experience.choices == 3, "with a choice for each")
	await close_scene(_game)


func test_the_screen_gives_what_is_chosen() -> void:
	await _open()
	_player.health.take(3)
	_experience.gain(50)
	await ticks(20)
	check(not _screen.is_open(), "the last blow is seen first")
	await ticks(35)
	check(_screen.is_open() and paused, "then the game waits")
	await tap_key(KEY_ENTER)
	check(_experience.choices == 2, "a click meant for the fight does not choose")
	await ticks(35)
	await try_picture("upgrades")
	for key: Key in [KEY_ESCAPE, KEY_TAB, KEY_R]:
		await tap_key(key)
	check(_screen.is_open() and not _game.get_node("Menu").visible, "nothing else opens")
	await tap_key(KEY_ENTER)
	check(_player.health.maximum == 6 and _player.health.current == 6, "one more heart, all full")
	check(_game.get_node("Screen/Hearts").get_child_count() == 6, "which shows")
	check(_screen.is_open(), "there is one more to choose")
	await tap_key(KEY_RIGHT)
	await tap_key(KEY_ENTER)
	await ticks(3)
	check(_player.attack.strength == 1, "stronger blows")
	check(not _screen.is_open() and not paused, "and the game goes on")
	await try_picture("after")
	await close_scene(_game)


func test_strength_adds_to_every_blow() -> void:
	await _open()
	var enemy: Enemy = _game.get_node("Level/Enemies/Start")
	enemy.sight = 0.0
	enemy.health.maximum = 10
	enemy.health.refill()
	enemy.global_position = Vector3(0.0, 0.0, 1.8)
	_player.rotation.y = 0.0
	_player.attack.strength = 1
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(2)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	await ticks(40)
	check(enemy.health.current == 8, "a fist takes 2")
	await close_scene(_game)


func test_upgrades_are_saved() -> void:
	await _open()
	var first_moment := SaveGame.capture(_game)
	_experience.gain(20 + 30 + 40 + 7)
	for name: String in ["health", "health", "speed"]:
		_experience.choose(load(FOLDER + name + ".tres"))
	check(_player.health.current == 7, "two more hearts")
	SaveGame.write(SaveGame.capture(_game))
	SaveGame.restore(_game, first_moment)
	check(_player.health.maximum == 5 and _player.health.current == 5, "none at first")
	check(is_equal_approx(_player.run_speed, 6.0), "and the first speed")
	check(_experience.level == 1 and _experience.points == 0, "and no experience")
	SaveGame.restore(_game, SaveGame.read())
	check(_player.health.maximum == 7 and _player.health.current == 7, "all 7 hearts are back")
	check(is_equal_approx(_player.run_speed, 6.4), "and the speed")
	check(_experience.level == 4 and _experience.points == 7, "and the experience")

	var older := SaveGame.read()
	older["Character"].erase("experience")
	SaveGame.restore(_game, older)
	check(_experience.level == 1 and _player.health.current == 5, "a file without it still works")
	await close_scene(_game)


func test_a_changed_file_gives_no_endless_upgrades() -> void:
	await _open()
	var huge := 1 << 40
	var most := Experience.MOST_SAVED
	var chosen := { FOLDER + "health.tres": huge, FOLDER + "speed.tres": "fast" }
	_experience.load_state({ "level": huge, "points": huge, "choices": huge, "chosen": chosen })
	check(_player.health.maximum == 5 + most, "%d hearts" % _player.health.maximum)
	check(is_equal_approx(_player.run_speed, 6.0), "a word is no count")
	check(_experience.level == most and _experience.choices == most, "levels have a limit too")
	check(_experience.points < _experience.step(), "and points")
	_experience.load_state({ "level": -4, "points": -4, "choices": -4, "chosen": [] })
	check(_experience.level == 1 and _experience.points == 0, "nothing is below the start")
	check(_experience.choices == 0 and _player.health.maximum == 5, "of anything")
	await close_scene(_game)


func test_a_choice_left_open_comes_back() -> void:
	await _open()
	_experience.gain(20)
	var moment := SaveGame.capture(_game)
	_experience.choose(load(FOLDER + "speed.tres"))
	SaveGame.restore(_game, moment)
	await ticks(60)
	check(_screen.is_open(), "it is asked again")
	await close_scene(_game)
	check(not paused, "a closed game leaves nothing paused")


func _open() -> void:
	_game = await open_scene(DEMO)
	await tap_key(KEY_ENTER)
	await ticks(3)
	_player = _game.get_node("Character")
	_experience = _player.experience
	_screen = _game.get_node("Upgrades")
