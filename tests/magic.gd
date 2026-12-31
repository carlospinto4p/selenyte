extends "res://tests/playground_test.gd"
## The fire spell, the boss and the difficulty:
##   godot --headless --fixed-fps 60 --path . --script res://tests/magic.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const BOSS := "res://addons/selenyte/combat/boss.tscn"


func test_a_fireball_flies_and_hits() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(0.0, 0.0, -5.0))
	var near := _add_enemy(Vector3(1.0, 0.0, -5.0))
	var behind := _add_enemy(Vector3(0.0, 0.0, 13.0))
	enemy.sight = 1.0
	_player.rotation.y = PI
	await tap_key(KEY_E)
	await ticks(12)
	check(_balls().size() == 1, "one flies")
	await try_picture("fireball")
	check(enemy.health.current == 3, "it takes time to get there")
	await ticks(45)
	check(enemy.health.current == 1, "it hits who is straight ahead")
	check(near.health.current == 1, "and hits who is next to it")
	check(behind.health.current == 3, "but not who is behind")
	check(_player.magic.mana < 90.0, "it uses mana")
	check(enemy.is_fighting(), "who is hit from afar comes")
	await ticks(60)
	check(_balls().is_empty(), "nothing is left of it")
	await close_scene(_main)


func test_it_starts_at_the_hand() -> void:
	await _open()
	var boss := _add_boss(Vector3(0.0, 0.0, -4.0))
	boss._target = _player
	boss.set_physics_process(false)
	await ticks(5)
	for who: String in ["still", "player", "boss"]:
		var caster: ThirdPersonCharacter = boss if who == "boss" else _player
		var model := caster.get_node("Model")
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var hand := skeleton.find_bone("DEF-hand.L")
		caster.magic.cast()
		if who == "player":
			# Its magic came too late for the animation to know.
			(_player.get_node("Animation") as CharacterAnimation).act(_player.magic.spell.animation)
		var waited := 0
		while _balls().is_empty() and waited < 30:
			await ticks(1)
			waited += 1
		var ball: Fireball = _balls()[0]
		var start := ball.global_position
		await try_picture("fireball_starts_" + who)
		var palm := skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin
		var far := start.distance_to(palm)
		check(far < 0.45 or who == "still", "%s: it starts at the hand: %.2f m" % [who, far])
		var ahead := -caster.to_local(start).z
		check(ahead > 0.5, "%s: and in front of the body: %.2f m" % [who, ahead])
		ball.free()
		await ticks(40)
	await close_scene(_main)


## One spark was left on the floor in the middle of the level, where it is made.
func test_it_has_no_sparks_before_it_flies() -> void:
	await _open()
	var spell := _player.magic.spell
	var ball: Fireball = spell.projectile.instantiate()
	_main.add_child(ball)
	var trail: CPUParticles3D = ball.get_node("Trail")
	check(not trail.emitting, "none where it is made")
	ball.fly(_player, spell, 1, Vector3(0.0, 1.0, 3.0), Vector3.FORWARD)
	check(trail.emitting, "and then behind it")
	await close_scene(_main)


func test_the_player_has_to_aim() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(2.5, 0.0, -5.0))
	await tap_key(KEY_E)
	await ticks(80)
	check(enemy.health.current == 3, "it does not turn to who is beside its way")
	var camera: FollowCamera = _main.get_node("Camera")
	camera.turn(Vector2(angle_difference(atan2(-2.5, 10.0), camera.rotation.y), 0.0))
	await ticks(2)
	await tap_key(KEY_E)
	await ticks(80)
	check(enemy.health.current == 1, "it goes where the camera looks")
	await close_scene(_main)


func test_mana_runs_out_and_comes_back() -> void:
	await _open()
	_player.magic.recovery = 0.0
	for cast in 4:
		check(_player.magic.cast(), "there is mana for four")
		check(not _player.magic.cast(), "one at a time")
		await ticks(32)
	check(not _player.magic.cast(), "then none")
	_player.magic.recovery = 10.0
	await ticks(120)
	check(not _player.magic.cast(), "it takes time")
	await ticks(40)
	check(_player.magic.cast(), "until there is enough for another")
	await close_scene(_main)


func test_a_wall_stops_it_and_a_hit_too() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(0.0, 0.0, -3.0))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4.0, 3.0, 0.4)
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, 0.0)
	_main.add_child(wall)
	await ticks(2)
	_player.magic.cast()
	await ticks(60)
	check(enemy.health.current == 3, "it does not go through a wall")
	_player.global_position = Vector3(0.0, 0.0, 0.55)
	enemy.global_position.z = -1.9
	await ticks(40)
	_player.magic.cast()
	await ticks(60)
	check(enemy.health.current == 3, "nor when the hand is in the wall")
	_player.global_position = Vector3(0.0, 0.0, 5.0)
	wall.free()
	await ticks(40)
	_player.magic.cast()
	await ticks(3)
	_player.be_hit(1, Vector3.ZERO)
	await ticks(60)
	check(enemy.health.current == 3, "a hit stops it before it flies")
	await close_scene(_main)


func test_a_roll_goes_under_it() -> void:
	await _open()
	_player.can_roll = true
	for rolls: bool in [false, true]:
		var before := _player.health.current
		var boss := _add_boss(Vector3(0.0, 0.0, -4.0))
		boss._target = _player
		boss.set_physics_process(false)
		boss.magic.cast()
		await ticks(35)
		if rolls:
			_player._roll(Vector3.FORWARD)
		await ticks(40)
		var lost := before - _player.health.current
		check(lost == (0 if rolls else 1), "it takes %d" % lost)
		boss.free()
		await ticks(40)
		_player.global_position = Vector3(0.0, 0.0, 5.0)
	await close_scene(_main)


func test_the_boss_leaps_where_the_ring_is() -> void:
	await _open()
	var boss := _add_boss(Vector3(0.0, 0.0, -3.0))
	boss.cast_pause = 60.0
	boss._cast_wait = 60.0
	boss._leap_wait = 0.0
	await ticks(5)
	check(boss.is_fighting() and boss._ring.visible, "a ring warns")
	var ring := boss._ring.global_position
	check(ring.distance_to(_player.global_position) < 0.3, "where the player is")
	await try_picture("ring")
	_player.global_position = Vector3(6.0, 0.0, 5.0)
	var highest := 0.0
	var dived := false
	for tick in 150:
		await ticks(1)
		if boss.global_position.y > highest + 0.01:
			highest = boss.global_position.y
			if highest > 2.0 and highest < 2.1:
				await try_picture("leap")
		dived = dived or boss.attack.is_diving()
		if dived and boss.is_on_floor():
			break
	await try_picture("slam")
	check(highest > 2.0 and dived, "it jumps %.1f m and dives" % highest)
	var missed := boss.global_position.distance_to(Vector3(ring.x, 0.0, ring.z))
	check(missed < 0.8, "and lands in the ring, not %.1f m from it" % missed)
	check(_player.health.current == 5, "who has left it is not hit")
	await ticks(3)
	check(not boss._ring.visible, "the ring is gone")
	check(is_equal_approx(boss.run_speed, 6.0), "it still runs at 6, not %.1f" % boss.run_speed)

	_player.global_position = boss.global_position + Vector3(0.0, 0.0, 6.0)
	boss._leap_wait = 0.0
	# An ordinary blow, before or after the dive, does not count.
	var hearts: Array[int] = []
	var note_hearts := func() -> void:
		hearts.append(_player.health.current)
	boss.attack.dived.connect(note_hearts)
	boss.attack.dive_landed.connect(note_hearts)
	for tick in 200:
		await ticks(1)
		if hearts.size() == 2:
			break
	check(hearts.size() == 2, "it dives again and lands")
	check(hearts.size() == 2 and hearts[0] == 5 and hearts[1] < 5, "who stays in it is hit")
	await close_scene(_main)


func test_a_restart_stops_a_leap() -> void:
	await _open()
	var home := Vector3(0.0, 0.0, -3.0)
	var boss := _add_boss(home)
	var first_moment := SaveGame.capture(_main)
	for phase: Boss.Phase in [Boss.Phase.WARN, Boss.Phase.LEAP]:
		var name: String = Boss.Phase.find_key(phase)
		boss._leap_wait = 0.0
		boss._cast_wait = 60.0
		for tick in 120:
			await ticks(1)
			if boss._phase == phase and (phase == Boss.Phase.WARN or boss.attack.is_diving()):
				break
		check(boss._phase == phase and boss._ring.visible, "%s: the ring is there" % name)
		SaveGame.restore(_main, first_moment)
		check(not boss._ring.visible, "%s: a restart takes it away" % name)
		await ticks(20)
		check(not boss._ring.visible, "%s: and it stays away" % name)
		check(boss.is_on_floor() and not boss.attack.is_diving(), "%s: the boss stands" % name)
		var far := boss.global_position.distance_to(home)
		check(far < 1.5, "%s: near its place, not %.1f m away" % [name, far])
		check(_player.health.current == 5, "%s: nobody is hit" % name)
	await close_scene(_main)


func test_a_fireball_without_its_caster_is_gone() -> void:
	await _open()
	var boss := _add_boss(Vector3(0.0, 0.0, -4.0))
	boss.set_physics_process(false)
	boss._target = _player
	boss.magic.cast()
	for tick in 30:
		if _balls():
			break
		await ticks(1)
	check(_balls().size() == 1, "it flies")
	boss.free()
	await ticks(3)
	check(get_nodes_in_group(Fireball.GROUP).is_empty(), "nothing is left of it")
	await ticks(60)
	check(_player.health.current == 5, "and nobody is hit")
	await close_scene(_main)


func test_it_walks_and_casts_without_a_camera() -> void:
	await _open()
	_main.get_node("Camera").free()
	check(root.get_camera_3d() == null, "there is no camera")
	_player.rotation.y = 0.0
	press_key(KEY_D, true)
	await ticks(30)
	press_key(KEY_D, false)
	var place := _player.global_position
	check(place.x > 0.5 and absf(place.z - 5.0) < 0.1, "right is +X, not %s" % place)
	await ticks(20)
	var enemy := _add_enemy(_player.global_position + Vector3(5.0, 0.0, 0.0))
	await tap_key(KEY_E)
	await ticks(60)
	check(enemy.health.current == 1, "it casts to where it faces")
	await close_scene(_main)


func test_the_boss_is_not_thrown_back_and_gets_angry() -> void:
	await _open()
	var boss := _add_boss(Vector3(0.0, 0.0, -2.0))
	await ticks(5)
	boss.be_hit(1, Vector3(0.0, 0.0, -20.0))
	await ticks(5)
	check(boss.global_position.z > -2.3, "a blow does not move it")
	check(not boss.is_angry(), "it is calm at first")
	boss.health.take(19)
	check(boss.is_angry(), "but not with half its health")
	boss._leap_wait = 60.0
	boss._cast_wait = 0.0
	for tick in 90:
		await ticks(1)
		if _balls().size() == 3:
			break
	check(_balls().size() == 3, "it throws three at once")
	await try_picture("angry")
	var moment := SaveGame.capture(_main)
	SaveGame.restore(_main, moment)
	await ticks(2)
	check(_balls().is_empty(), "a restart takes them away")
	await close_scene(_main)


func test_the_boss_shakes_the_ground_for_all() -> void:
	await _open()
	var camera: FollowCamera = _main.get_node("Camera")
	var enemy := _add_enemy(Vector3(0.0, 0.0, -5.0))
	var boss := _add_boss(Vector3(0.0, 0.0, -15.0))
	boss.set_physics_process(false)
	await ticks(5)
	enemy.attack.dive_landed.emit()
	await ticks(2)
	check(camera.h_offset == 0.0, "another enemy that lands does not shake the camera")
	boss.attack.dive_landed.emit()
	await ticks(2)
	check(camera.h_offset != 0.0, "the boss does")
	await close_scene(_main)


func test_hard_changes_the_enemies() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(0.0, 0.0, -5.0))
	await ticks(2)
	enemy.health.take(1)
	Difficulty.choose(self, true)
	check(enemy.health.maximum == 5 and enemy.health.current == 4, "more health, the same part")
	check(enemy.attack.power == 2 and enemy.attack.windup < 0.4, "stronger and faster")
	check(_player.health.maximum == 5 and _player.attack.power == 1, "the player is the same")
	var later := _add_enemy(Vector3(3.0, 0.0, -5.0))
	await ticks(2)
	check(later.health.current == 5, "who comes later too")
	var boss := _add_boss(Vector3(-20.0, 0.0, -20.0))
	check(boss.magic.power == 2 and boss.health.maximum == 60, "and the boss, with its magic")
	Difficulty.choose(self, false)
	check(enemy.health.maximum == 3 and enemy.attack.power == 1, "easy again")
	check(is_equal_approx(enemy.attack.windup, 0.45), "with the first warning")
	await close_scene(_main)


func test_changing_the_difficulty_and_back_heals_nobody() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(0.0, 0.0, -5.0))
	await ticks(2)
	for hard: bool in [false, true]:
		Difficulty.choose(self, hard)
		for left in range(1, enemy.health.maximum + 1):
			enemy.health.put(left)
			for change in 3:
				Difficulty.choose(self, not hard)
				check(enemy.health.current > 0, "it does not die of it")
				Difficulty.choose(self, hard)
			var now := enemy.health.current
			check(now == left, "hard %s: %d is still %d, not %d" % [hard, left, left, now])
	# Now 5 of 5 on hard.
	enemy.health.take(1)
	Difficulty.choose(self, false)
	enemy.revive()
	Difficulty.choose(self, true)
	check(enemy.health.current == 5, "who comes back is whole, not %d" % enemy.health.current)
	Difficulty.choose(self, false)
	await close_scene(_main)


func test_a_saved_enemy_keeps_the_same_part_of_its_health() -> void:
	await _open()
	var whole := _add_enemy(Vector3(0.0, 0.0, -5.0))
	var hurt := _add_enemy(Vector3(3.0, 0.0, -5.0))
	var dead := _add_enemy(Vector3(-3.0, 0.0, -5.0))
	await ticks(2)
	hurt.health.take(2)
	dead.health.take(3)
	for from_file: bool in [false, true]:
		for hard: bool in [true, false]:
			var moment := SaveGame.capture(_main)
			if from_file:
				SaveGame.write(moment)
				moment = SaveGame.read()
			Difficulty.choose(self, hard)
			SaveGame.restore(_main, moment)
			var now := [whole.health.current, hurt.health.current, dead.health.current]
			check(now == ([5, 2, 0] if hard else [3, 2, 0]), "hard %s: %s" % [hard, now])
			hurt.health.put(1 if not hard else 2)
	var old := hurt.save_state()
	old.erase("most_health")
	hurt.health.refill()
	hurt.load_state(old)
	check(hurt.health.current == 1, "an older saved game still works")
	await close_scene(_main)


func test_the_menu_keeps_the_difficulty() -> void:
	var game := await open_scene("res://demo/main.tscn")
	check(game.get_node("Menu/%Easy").button_pressed and not Difficulty.is_hard, "easy at first")
	await try_picture("menu")
	game.get_node("Menu/%Hard").grab_focus()
	await tap_key(KEY_ENTER)
	check(Difficulty.is_hard and not game.get_node("Menu/%Easy").button_pressed, "hard is chosen")
	check(game.get_node("Level/Enemies/Start").health.maximum == 5, "for the level that is there")
	await close_scene(game)
	Difficulty.is_hard = false
	game = await open_scene("res://demo/main.tscn")
	check(Difficulty.is_hard and game.get_node("Menu/%Hard").button_pressed, "and kept")
	check(game.get_node("Level/Enemies/Start").health.maximum == 5, "with its enemies")
	game.get_node("Menu/%Easy").grab_focus()
	await tap_key(KEY_ENTER)
	check(not Difficulty.is_hard, "easy again")
	await close_scene(game)


func test_the_page_shows_the_stats() -> void:
	var game := await open_scene("res://demo/main.tscn")
	var player: ThirdPersonCharacter = game.get_node("Character")
	await tap_key(KEY_ENTER)
	await ticks(3)
	player.inventory.add(load("res://addons/selenyte/items/sword.tres"))
	player.experience.gain(27)
	player.experience.choose(load("res://addons/selenyte/progress/magic.tres"))
	await tap_key(KEY_TAB)
	check(
		_stats(game) == ["5", "2", "3", "6"],
		"hearts, damage, magic and speed: %s" % [_stats(game)],
	)
	check(game.get_node("Items/%Level").get_child(1).text == "7 / 30", "and the experience")
	await try_picture("stats")
	await tap_key(KEY_ENTER)
	check(_stats(game)[1] == "1", "without the sword it is less")
	await close_scene(game)


func _stats(game: Node) -> Array:
	return game.get_node("Items/%Stats").get_children().map(
		func(stat: Node) -> String:
			return stat.get_child(1).text,
	)


func _open() -> void:
	await super()
	var magic := Magic.new()
	magic.name = "Magic"
	magic.spell = load("res://addons/selenyte/magic/fire.tres")
	_player.add_child(magic)
	_player.magic = magic
	await ticks(1)


func _add_enemy(place: Vector3) -> Enemy:
	var enemy: Enemy = load(ENEMY).instantiate()
	enemy.sight = 0.0
	enemy.walk_speed = 0.0
	enemy.position = place
	_main.add_child(enemy)
	return enemy


func _add_boss(place: Vector3) -> Boss:
	var boss: Boss = load(BOSS).instantiate()
	boss.position = place
	boss.rotation.y = PI
	_main.add_child(boss)
	return boss


func _balls() -> Array[Node]:
	return get_nodes_in_group(Fireball.GROUP).filter(
		func(ball: Fireball) -> bool:
			return ball.is_flying() and not ball.is_queued_for_deletion(),
	)
