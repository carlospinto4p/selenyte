extends "res://tests/playground_test.gd"
## Doors, switches, platforms, checkpoints and saving:
##   godot --headless --fixed-fps 60 --path . --script res://tests/world.gd


func test_a_platform_carries_the_player() -> void:
	await _open()
	var platform := MovingPlatform.new()
	platform.travel = Vector3(4.0, 0.0, 0.0)
	platform.travel_time = 1.0
	platform.wait_time = 0.5
	platform.position = Vector3(0.0, 0.25, 5.0)
	_main.add_child(platform)
	_put_player(Vector3(0.0, 0.6, 5.0))
	await ticks(20)
	check(absf(_player.global_position.x) < 0.05, "it waits first")
	await ticks(85)
	check(absf(platform.global_position.x - 4.0) < 0.05, "it gets there")
	check(absf(_player.global_position.x - 4.0) < 0.2, "with the player on it")
	check(_player.is_on_floor(), "who stands on it")
	await ticks(80)
	check(absf(_player.global_position.x) < 0.2, "and back again")
	await close_scene(_main)


func test_a_door_follows_its_switches() -> void:
	await _open()
	var first := _add_switch(Vector3(3.0, 0.0, 5.0), true)
	var second := _add_switch(Vector3(-3.0, 0.0, 5.0), false)
	var door := _add_door([first, second])
	await ticks(5)
	_put_player(Vector3(0.0, 0.0, 3.0))
	press_key(KEY_W, true)
	await ticks(60)
	press_key(KEY_W, false)
	check(_player.global_position.z > 0.5, "a closed door stops the player")
	_put_player(first.position)
	await ticks(5)
	check(first.is_on and not door.is_open, "one switch of two does not open it")
	_put_player(second.position)
	await ticks(5)
	check(first.is_on and second.is_on, "a switch can stay on without anyone")
	check(door.is_open and door.get_child(2, true).playing, "both open it, with a sound")
	await ticks(60)
	check(absf(door.position.y - 4.5) < 0.05, "all the way up")
	_put_player(Vector3(0.0, 0.0, 5.0))
	await ticks(5)
	check(not second.is_on and not door.is_open, "the other needs someone on it")
	await close_scene(_main)


func test_a_loose_object_presses_a_switch() -> void:
	await _open()
	var switch := _add_switch(Vector3(3.0, 0.0, 5.0), false)
	var door := _add_door([switch])
	var box := RigidBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * 0.6
	box.add_child(shape)
	box.position = switch.position + Vector3.UP
	_main.add_child(box)
	check(not switch.is_on, "nothing is on it yet")
	await ticks(60)
	check(switch.is_on and door.is_open, "a box that falls on it opens the door")
	for tick in 300:
		if box.sleeping:
			break
		await ticks(1)
	await ticks(5)
	check(box.sleeping and switch.is_on, "it stays on when the box no longer moves")
	box.position = Vector3(-6.0, 1.0, 5.0)
	box.sleeping = false
	await ticks(10)
	check(not switch.is_on and not door.is_open, "without the box it is off")
	await close_scene(_main)


func test_a_door_does_not_close_on_anyone() -> void:
	await _open()
	var door := _add_door([])
	door.open()
	await ticks(70)
	_put_player(Vector3(0.0, 0.0, 0.0))
	await ticks(5)
	door.close()
	await ticks(70)
	check(door.position.y > 3.0, "it stops above the player, not at %.2f" % door.position.y)
	check(_player.global_position.length() < 0.05, "who is not pushed")
	_put_player(Vector3(0.0, 0.0, 5.0))
	await ticks(70)
	check(absf(door.position.y - 1.5) < 0.05, "and closes after")
	await close_scene(_main)


func test_only_the_last_checkpoint_is_up() -> void:
	await _open()
	var first := _add_checkpoint(Vector3(3.0, 0.0, 5.0))
	var second := _add_checkpoint(Vector3(-3.0, 0.0, 5.0))
	var count := [0]
	first.reached.connect(
		func() -> void:
			count[0] += 1,
	)
	var enemy: Enemy = load(ENEMY).instantiate()
	enemy.sight = 0.0
	enemy.position = second.position
	_main.add_child(enemy)
	await ticks(5)
	check(Checkpoint.last(_main) == null, "an enemy raises no flag")
	_put_player(first.position)
	await ticks(5)
	check(Checkpoint.last(_main) == first and count[0] == 1, "the player does")
	_put_player(Vector3(0.0, 0.0, 9.0))
	await ticks(5)
	_put_player(first.position)
	await ticks(5)
	check(count[0] == 1, "once")
	_put_player(second.position + Vector3.BACK)
	await ticks(5)
	check(second.is_up and not first.is_up, "the next one takes over")
	await close_scene(_main)


func test_the_player_saves_again_at_a_flag() -> void:
	await _open()
	var flag := _add_checkpoint(Vector3(3.0, 0.0, 5.0))
	_put_player(flag.position)
	await ticks(110)
	check(not flag._prompt.visible, "no key is shown in a game that does not use it")
	var count := [0]
	flag.save_chosen.connect(
		func() -> void:
			count[0] += 1,
	)
	await ticks(2)
	check(flag._prompt.visible, "the key is shown")
	await tap_key(KEY_F)
	check(count[0] == 1 and flag._words.visible, "it saves, and says so")
	await tap_key(KEY_F)
	check(count[0] == 1, "once, while it says so")
	await ticks(110)
	press_button(JOY_BUTTON_DPAD_LEFT, true)
	await ticks(2)
	press_button(JOY_BUTTON_DPAD_LEFT, false)
	check(count[0] == 2, "and later again, with the gamepad")
	await ticks(110)
	_put_player(flag.position + Vector3.UP)
	await ticks(3)
	check(not flag._prompt.visible, "not in the air")
	_put_player(Vector3(-3.0, 0.0, 5.0))
	await ticks(10)
	await tap_key(KEY_F)
	check(not flag._prompt.visible and count[0] == 2, "not from afar")
	await close_scene(_main)


func test_the_flag_does_not_say_saved_when_it_is_not() -> void:
	await _open()
	var flag := _add_checkpoint(Vector3(3.0, 0.0, 5.0))
	var save := func() -> void:
		SaveGame.write(SaveGame.capture(_main))
	flag.reached.connect(save)
	flag.save_chosen.connect(save)
	var place := SaveGame.path
	SaveGame.path = "user://no_such_folder/save.dat"
	_put_player(flag.position)
	await ticks(5)
	check(flag.is_up and not flag._words.visible, "the flag is up, and says nothing")
	await ticks(60)
	var bursts := _main.find_children("*", "CPUParticles3D", true, false).size()
	await tap_key(KEY_F)
	check(not flag._words.visible, "nor when the player saves again")
	var more := _main.find_children("*", "CPUParticles3D", true, false).size() - bursts
	check(more == 0, "and nothing looks as if it had")
	await ticks(2)
	SaveGame.path = place
	check(flag._prompt.visible, "the player can try again")
	await tap_key(KEY_F)
	check(flag._words.visible and SaveGame.exists(), "and then it says so")
	await close_scene(_main)


func test_a_save_that_fails_warns_and_keeps_the_old_one() -> void:
	var place := SaveGame.path
	SaveGame.write({ "a": { "b": 1 } })
	var before := _errors.warnings
	# Writing to this device always fails, as on a full disk.
	var disk := DirAccess.open("user://")
	check(disk.create_link("/dev/full", place + ".new") == OK, "there is a full disk")
	check(not SaveGame.write({ "a": { "b": 2 } }), "a full disk: it says so")
	check(_errors.warnings == before + 1, "with a warning")
	disk.remove(place + ".new")
	check(SaveGame.read() == { "a": { "b": 1 } }, "and the old one is still there")
	# A file cannot take the place of a folder.
	SaveGame.path = place + "_folder"
	disk.make_dir(SaveGame.path)
	before = _errors.warnings
	check(not SaveGame.write({ "a": { } }), "no rename: it says so")
	check(_errors.warnings == before + 1, "with a warning too")
	disk.remove(SaveGame.path + ".new")
	disk.remove(SaveGame.path)
	SaveGame.path = place


func test_everything_comes_back_from_the_file() -> void:
	await _open()
	var switch := _add_switch(Vector3(3.0, 0.0, 5.0), true)
	var door := _add_door([switch])
	var checkpoint := _add_checkpoint(Vector3(3.0, 0.0, 5.0))
	var platform := MovingPlatform.new()
	platform.position = Vector3(12.0, 1.0, 0.0)
	_main.add_child(platform)
	var enemies: Array[Enemy] = []
	for x: float in [-8.0, -12.0]:
		var enemy: Enemy = load(ENEMY).instantiate()
		enemy.sight = 0.0
		enemy.position = Vector3(x, 0.0, 10.0)
		_main.add_child(enemy)
		enemies.append(enemy)
	await ticks(5)
	var first_moment := SaveGame.capture(_main)
	_put_player(switch.position)
	await ticks(90)
	_player.be_hit(2, Vector3.ZERO)
	enemies[0].health.take(3)
	enemies[1].health.take(1)
	await ticks(10)
	var place := _player.global_position
	var amount := platform.amount
	check(SaveGame.write(SaveGame.capture(_main)), "it is written")

	SaveGame.restore(_main, first_moment)
	await ticks(2)
	check(not switch.is_on and not door.is_open and door.amount == 0.0, "the door is shut")
	check(not checkpoint.is_up and _player.health.current == 5, "the first moment is back")
	check(enemies[0].visible and enemies[0].health.current == 3, "with its enemies")

	SaveGame.restore(_main, SaveGame.read())
	check(absf(platform.amount - amount) < 0.01, "a platform is where it was")
	await ticks(2)
	check(_player.global_position.distance_to(place) < 0.05, "the player too")
	check(_player.health.current == 3, "with its health")
	check(switch.is_on and door.is_open and door.amount == 1.0, "the door is open")
	check(checkpoint.is_up, "the flag is up")
	check(enemies[0].health.is_dead() and not enemies[0].visible, "the dead are gone")
	check(enemies[1].health.current == 2, "the hurt are hurt")
	await close_scene(_main)


func test_a_damaged_file_is_not_used() -> void:
	check(not SaveGame.exists() and SaveGame.read().is_empty(), "there is none at first")
	SaveGame.write({ "a": { "b": Vector3.ONE } })
	check(SaveGame.read() == { "a": { "b": Vector3.ONE } }, "what goes in comes out")
	SaveGame.version = 2
	check(not SaveGame.exists(), "a game that has changed too much does not use it")
	SaveGame.version = 1
	var bytes := FileAccess.get_file_as_bytes(SaveGame.path)
	for damaged: PackedByteArray in [
		bytes.slice(0, bytes.size() - 4),
		bytes.slice(0, 10),
		PackedByteArray(),
		_with_a_change(bytes),
	]:
		var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_buffer(damaged)
		file.close()
		check(not SaveGame.exists(), "a file of %d bytes is refused" % damaged.size())
	# Whole files, with something else in them.
	for other: Variant in [
		[],
		[1],
		[1, 2],
		["1", { "a": { } }],
		[1, { "a": { } }, 3],
		[1, { "a": 1 }],
		[1, { 5: { } }],
		{ "a": 1 },
		5,
	]:
		var inside := var_to_bytes(other)
		var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_buffer(SaveGame._checksum(inside))
		file.store_buffer(inside)
		file.close()
		check(SaveGame.read().is_empty(), "a file with %s is refused" % [other])
	var place := SaveGame.path
	SaveGame.path = "user://no_such_folder/save.dat"
	check(not SaveGame.write({ "a": { } }), "it says when it cannot write")
	SaveGame.path = place


func test_what_is_no_longer_in_the_game_is_left_out() -> void:
	await _open()
	var gone := _add_switch(Vector3(3.0, 0.0, 5.0), true)
	var plain := _add_switch(Vector3(-3.0, 0.0, 5.0), true)
	var flag := _add_checkpoint(Vector3(0.0, 0.0, 8.0))
	await ticks(5)
	for place: Vector3 in [gone.position, plain.position, flag.position]:
		_put_player(place)
		await ticks(5)
	check(gone.is_on and plain.is_on and flag.is_up, "all three are on")
	SaveGame.write(SaveGame.capture(_main))
	gone.free()
	plain.load_state({ })
	plain.remove_from_group(SaveGame.GROUP)
	flag.load_state({ })
	_put_player(Vector3(0.0, 0.0, 5.0))
	var errors := _errors.count
	SaveGame.restore(_main, SaveGame.read())
	check(_errors.count == errors, "a node that is gone is no error")
	check(not plain.is_on, "one that is no longer saved stays as it is")
	check(flag.is_up, "and the rest comes back")
	check(_player.global_position.distance_to(flag.position) < 0.1, "with the player")
	await close_scene(_main)


func test_what_is_missing_starts_again() -> void:
	await _open()
	var switch := _add_switch(Vector3(3.0, 0.0, 5.0), true)
	var door := _add_door([switch])
	var flag := _add_checkpoint(Vector3(-3.0, 0.0, 5.0))
	var platform := MovingPlatform.new()
	platform.position = Vector3(12.0, 1.0, 0.0)
	_main.add_child(platform)
	var pickup := Pickup.new()
	pickup.item = load("res://addons/selenyte/items/potion.tres")
	pickup.position = Vector3(-12.0, 0.0, 0.0)
	_main.add_child(pickup)
	await ticks(5)
	for wrong: Dictionary in [{ }, { "open": 1, "on": "yes", "up": [], "time": "now", "taken": 1 }]:
		for node: Node in [switch, door, flag, platform, pickup]:
			node.load_state(wrong)
		check(not switch.is_on and not door.is_open and not flag.is_up, "all is as at first")
		check(platform.amount == 0.0 and pickup.visible, "the rest too")
	_player.health.take(2)
	var place := _player.global_position
	for wrong: Dictionary in [{ }, { "place": 3, "health": "all", "experience": 1 }]:
		_player.load_state(wrong)
		check(_player.global_position.is_equal_approx(place), "the player stays")
		check(_player.health.current == 5, "with all the health")
	await close_scene(_main)


func _with_a_change(bytes: PackedByteArray) -> PackedByteArray:
	var changed := bytes.duplicate()
	changed[-1] ^= 1
	return changed


func _add_switch(place: Vector3, stays_on: bool) -> FloorSwitch:
	var switch := FloorSwitch.new()
	switch.stays_on = stays_on
	switch.position = place
	_main.add_child(switch, true)
	return switch


func _add_door(switches: Array[FloorSwitch]) -> Door:
	var door := Door.new()
	door.size = Vector3(3.0, 3.0, 0.4)
	door.position = Vector3(0.0, 1.5, 0.0)
	door.switches = switches
	_main.add_child(door, true)
	return door


func _add_checkpoint(place: Vector3) -> Checkpoint:
	var checkpoint := Checkpoint.new()
	checkpoint.position = place
	_main.add_child(checkpoint, true)
	return checkpoint
