extends "res://tests/playground_test.gd"
## The fights:
##   godot --headless --fixed-fps 60 --path . --script res://tests/combat.gd
## In a window, with `run_in_window.sh`, it also saves pictures.


func test_a_blow_hits_only_in_front_and_near() -> void:
	await _open()
	var near := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	var behind := await _add_enemy(Vector3(0.0, 0.0, 1.2))
	var far := await _add_enemy(Vector3(0.0, 0.0, -4.0))
	await _punch()
	check(near.health.current == 2, "one in front loses one")
	check(behind.health.current == 3, "one behind loses nothing")
	check(far.health.current == 3, "one out of reach loses nothing")
	check(near.global_position.z < _player.global_position.z - 1.5, "and it is thrown back")
	await close_scene(_main)


func test_a_blow_points_where_it_was_made_to() -> void:
	await _open()
	var figure: Node = load("res://addons/selenyte/character/mannequin.glb").instantiate()
	root.add_child(figure)
	var made: Skeleton3D = figure.get_node("Rig/Skeleton3D")
	var player: AnimationPlayer = figure.get_node("AnimationPlayer")
	var animation: CharacterAnimation = _player.get_node("Animation")
	var skeleton: Skeleton3D = _player.get_node("Model/Mannequin/Rig/Skeleton3D")
	var chest := skeleton.find_bone("DEF-spine.003")
	for runs: bool in [false, true]:
		press_key(KEY_W, runs)
		press_key(KEY_SHIFT, runs)
		await ticks(30)
		await tap_mouse(MOUSE_BUTTON_LEFT)
		await ticks(6)
		player.play(animation._action)
		player.seek(animation._action_time, true)
		var wanted := made.get_bone_global_pose(chest).basis.get_rotation_quaternion()
		var now := skeleton.get_bone_global_pose(chest).basis.get_rotation_quaternion()
		var off := rad_to_deg(now.angle_to(wanted))
		var how := "running" if runs else "standing"
		check(off < 4.0, "%s, the chest is %.0f degrees off" % [how, off])
		await ticks(40)
	press_key(KEY_W, false)
	press_key(KEY_SHIFT, false)
	figure.free()
	await close_scene(_main)


func test_a_warning_says_how_long_it_lasts() -> void:
	await _open()
	var attack := _player.attack
	attack.windup = 0.5
	check(attack.windup_left() == 0.0, "nothing is left before it starts")
	attack.start()
	check(is_equal_approx(attack.windup_left(), 0.5), "all of it is left when it starts")
	await ticks(10)
	var left := attack.windup_left()
	check(left > 0.1 and left < 0.4, "then less, not %.2f s" % left)
	await ticks(30)
	check(attack.windup_left() == 0.0, "and nothing during the blow and after it")
	await close_scene(_main)


func test_an_enemy_keeps_its_color_before_a_blow() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	var mesh: MeshInstance3D = enemy.get_node("Model").find_children(
		"*",
		"MeshInstance3D",
		true,
		false,
	)[0]
	var before := _player.health.current
	enemy.face(Vector3.BACK)
	enemy.attack.start()
	await ticks(5)
	check(_player.health.current == before, "it waits before the blow")
	check(mesh.material_overlay == null, "in its own color")
	await ticks(50)
	check(_player.health.current < before, "then it hits")
	await close_scene(_main)


func test_a_punch_needs_permission_and_time() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	enemy.attack.push = 0.0
	_player.can_attack = false
	await _punch()
	check(enemy.health.current == 3, "a game without combat has no punch")
	_player.can_attack = true
	_player.attack.push = 0.0
	for press in 3:
		await tap_mouse(MOUSE_BUTTON_LEFT)
		await ticks(1)
	await ticks(10)
	check(
		enemy.health.current == 2,
		"fast presses are one blow, not %d" % (3 - enemy.health.current),
	)
	await close_scene(_main)


func test_turns_to_a_near_enemy() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(1.0, 0.0, -0.8))
	await _punch()
	check(enemy.health.current == 2, "a blow turns to the one beside it")
	check(_player.global_basis.z.x < -0.5, "and so does the character")
	await close_scene(_main)


func test_an_enemy_falls_and_comes_back() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	var place := enemy.global_position
	enemy.health.take(2)
	await _punch()
	check(enemy.health.is_dead(), "the last blow defeats it")
	check(_player.opponents().is_empty(), "nobody aims at it any more")
	await ticks(90)
	var skeleton: Skeleton3D = enemy.find_children("*", "Skeleton3D", true, false)[0]
	var head := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-head")).origin.y
	check(head < 0.4, "it lies on the ground, not at %.2f" % head)
	await try_picture("fallen")
	await ticks(120)
	check(not enemy.visible, "then it is gone")
	var animation: Node = enemy.get_node("Animation")
	check(not animation.is_processing(), "and nothing moves its limbs")
	var state := enemy.save_state()
	enemy.revive()
	check(animation.is_processing(), "until it comes back")
	enemy.load_state(state)
	check(not enemy.visible and not animation.is_processing(), "a saved game has it gone too")
	enemy.revive()
	await ticks(20)
	head = skeleton.get_bone_global_pose(skeleton.find_bone("DEF-head")).origin.y
	check(enemy.visible and head > 1.2, "it stands again")
	check(enemy.global_position.distance_to(place) < 0.3, "in its place")
	await close_scene(_main)


func test_an_enemy_comes_warns_and_hits() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -5.0), true)
	var warned := [false]
	enemy.attack.wound_up.connect(
		func() -> void:
			warned[0] = _player.health.current == 5,
	)
	var pictured := false
	for tick in 400:
		await ticks(1)
		if warned[0] and not pictured:
			pictured = true
			await ticks(8)
			await try_picture("warning")
		if _player.health.current < 5:
			break
	check(warned[0], "it warns before the blow")
	check(_player.health.current == 4, "then it hits")
	check(_player.get_node("Sounds/Hit").playing, "with a sound")
	await ticks(3)
	await try_picture("hit")
	check(not _player.be_hit(1, Vector3.ZERO), "a second hit at once does not count")
	await close_scene(_main)


func test_an_enemy_pulls_its_arm_back_before_a_blow() -> void:
	await _open()
	for hand: String in ["DEF-hand.L", "DEF-hand.R", "sword"]:
		var armed := hand == "sword"
		var bone := "DEF-hand.R" if armed else hand
		var enemy: Enemy = load("res://demo/swordsman.tscn" if armed else ENEMY).instantiate()
		enemy.position = _player.global_position + Vector3(0.0, 0.0, -1.2)
		enemy.sight = 0.0
		_main.add_child(enemy)
		enemy.face(Vector3.BACK)
		await ticks(20)
		if hand == "DEF-hand.R":
			enemy.attack.start() # The second blow is with the right.
			await ticks(100)
		_player.revive()
		_player.global_position = enemy.global_position + Vector3(0.0, 0.0, 1.2)
		var before := _player.health.current
		enemy.attack.start()
		await ticks(20)
		var back := _place_of(enemy, bone)
		check(_player.health.current == before, "%s: the blow is still to come" % hand)
		await try_picture("arm_back_" + hand)
		await ticks(4)
		var moved := _place_of(enemy, bone).distance_to(back)
		check(moved < 0.02, "%s: the arm waits there, and moves %.2f m" % [hand, moved])
		check(back.y > 1.2, "%s: it is up, at %.2f m" % [hand, back.y])
		# The front of a character is -Z.
		check(back.z > (0.5 if armed else -0.05), "%s: and back, at %.2f m" % [hand, back.z])
		for tick in 120:
			if _player.health.current < before or not enemy.attack.is_busy():
				break
			await ticks(1)
		var front := _place_of(enemy, bone)
		check(_player.health.current < before, "%s: then it hits" % hand)
		check(front.z < back.z - 0.35, "%s: with the arm in front, at %.2f" % [hand, front.z])
		await try_picture("arm_front_" + hand)
		enemy.free()
	await close_scene(_main)


func test_a_stopped_warning_ends_in_no_swing() -> void:
	await _open()
	var enemy: Enemy = load("res://demo/swordsman.tscn").instantiate()
	enemy.position = _player.global_position + Vector3(0.0, 0.0, -1.2)
	enemy.sight = 0.0
	_main.add_child(enemy)
	await ticks(20)
	var rest := _place_of(enemy, "DEF-hand.R")
	enemy.attack.start()
	await ticks(20)
	check(_place_of(enemy, "DEF-hand.R").distance_to(rest) > 0.5, "the sword is up")
	enemy.attack.cancel()
	var lowest := INF
	for tick in 40:
		await ticks(1)
		lowest = minf(lowest, _place_of(enemy, "DEF-hand.R").y)
	check(lowest > 0.8, "it does not swing, down to %.2f m" % lowest)
	check(_place_of(enemy, "DEF-hand.R").distance_to(rest) < 0.05, "and goes back")
	check(_player.health.current == 5, "nobody is hit")
	await close_scene(_main)


func test_a_hit_stops_the_enemys_blow() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.1), true)
	# Thrown back, it would miss also if its blow went on.
	_player.attack.push = 0.0
	for tick in 60:
		await ticks(1)
		if enemy.attack.is_busy():
			break
	check(enemy.attack.is_winding_up(), "its blow has begun")
	await _punch()
	check(enemy.health.current == 2, "the player hits it first")
	await ticks(25)
	check(_player.health.current == 5, "and its blow never comes")
	await close_scene(_main)


func test_an_enemy_stays_on_its_ground() -> void:
	await _open()
	# The floor ends at 20.
	var enemy := await _add_enemy(Vector3(0.0, 0.0, 0.0), true)
	enemy.global_position = Vector3(0.0, 0.0, 17.0)
	_player.global_position = Vector3(0.0, 0.0, 23.0)
	_player.set_physics_process(false)
	await ticks(180)
	check(enemy.global_position.z > 18.0, "it goes after the player")
	check(enemy.global_position.y > -0.1, "but not over the edge")
	_player.global_position = Vector3(0.0, 0.0, -50.0)
	await ticks(60)
	check(enemy.global_position.z < 18.0, "and goes home when it loses it")
	await close_scene(_main)


func test_the_camera_ignores_enemies() -> void:
	await _open()
	var camera: FollowCamera = _main.get_node("Camera")
	await ticks(30)
	var before := camera.global_position.distance_to(_player.global_position)
	await _add_enemy(Vector3(0.0, 0.0, 2.0))
	await ticks(30)
	var now := camera.global_position.distance_to(_player.global_position)
	check(absf(now - before) < 0.05, "an enemy behind the player does not move it")
	await close_scene(_main)


func test_a_roll_avoids_a_blow() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	_player.can_roll = false
	await _roll(1)
	check(not _player.is_rolling(), "a game without a roll has none")
	_player.can_roll = true
	var start := _player.global_position
	press_key(KEY_D, true)
	await _roll(2)
	press_key(KEY_D, false)
	check(_player.is_rolling(), "the right mouse button rolls")
	check(not _player.be_hit(1, Vector3.ZERO), "and nothing hits it meanwhile")
	await _punch()
	check(not enemy.attack.is_busy() and not _player.attack.is_busy(), "nor does it punch")
	await try_picture("roll")
	await ticks(40)
	var way := _player.global_position - start
	check(way.x > 3.5 and way.x < 5.5, "it rolls 4 to 5 m to the right, not %.1f" % way.x)
	check(absf(way.z) < 0.3, "and only there")
	check(_player.be_hit(1, Vector3.ZERO), "after it, a hit counts again")
	await close_scene(_main)


func test_hits_are_felt() -> void:
	await _open()
	var camera: FollowCamera = _main.get_node("Camera")
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.2))
	var forward := camera.global_basis
	await _punch()
	check(_bursts() == 1, "a hit makes sparks, not %d times" % _bursts())
	var others := [Burst.at(_main, Vector3.UP, Color.RED), Burst.at(_main, Vector3.UP, Color.BLUE)]
	check(others[0].mesh == others[1].mesh, "every burst has the same bits")
	check(others[0].color != others[1].color, "in its own color")
	for other: Burst in others:
		other.free()
	check(camera.h_offset != 0.0, "and shakes the picture")
	check(camera.global_basis.is_equal_approx(forward), "but does not turn the camera")
	await try_picture("sparks")
	await ticks(60)
	check(_bursts() == 0 and camera.h_offset == 0.0, "for a moment")
	enemy.be_hit(1, Vector3.ZERO)
	await ticks(2)
	check(camera.h_offset == 0.0, "only what the player does shakes it")
	camera.shake_distance = 0.0
	_player.be_hit(1, Vector3.ZERO)
	await ticks(2)
	check(camera.h_offset == 0.0, "and it can be turned off")
	await close_scene(_main)


## Where a bone is, seen from the character.
func _place_of(character: ThirdPersonCharacter, bone: String) -> Vector3:
	var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return character.to_local(skeleton.global_transform * pose.origin)


func _bursts() -> int:
	return _main.find_children("*", "CPUParticles3D", true, false).size()


func _roll(wait: int) -> void:
	press_mouse(MOUSE_BUTTON_RIGHT, true)
	await ticks(wait)
	press_mouse(MOUSE_BUTTON_RIGHT, false)


func _open() -> void:
	await super()
	_player.can_attack = true


## An enemy at a place from the player. It does nothing unless it is `awake`.
func _add_enemy(from_player: Vector3, awake := false) -> Enemy:
	var enemy: Enemy = load(ENEMY).instantiate()
	enemy.position = _player.global_position + from_player
	if not awake:
		enemy.sight = 0.0
	_main.add_child(enemy)
	await ticks(2)
	return enemy


func _punch() -> void:
	await tap_mouse(MOUSE_BUTTON_LEFT)
	await ticks(10)


func test_nobody_stands_on_a_head() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	main.get_node("Ball").free()
	var player: ThirdPersonCharacter = main.get_node("Character")
	var enemy: Enemy = load("res://addons/selenyte/combat/enemy.tscn").instantiate()
	enemy.sight = 0.0
	enemy.position = Vector3(0.0, 0.0, 5.0)
	main.add_child(enemy)
	for place: Vector3 in [Vector3(0.0, 2.2, 5.0), Vector3(0.2, 2.2, 5.1)]:
		player.global_position = place
		player.velocity = Vector3.ZERO
		await ticks(60)
		var height := player.global_position.y
		check(height < 0.1, "from %s it slides to the ground, not to %.1f m" % [place, height])
		var way := player.global_position - enemy.global_position
		check(way.length() < 2.5, "next to the enemy, not %.1f m away" % way.length())
	check(enemy.global_position.distance_to(Vector3(0.0, 0.0, 5.0)) < 0.1, "who is not moved")
	await close_scene(main)


func test_an_enemy_that_falls_out_of_the_level_is_defeated() -> void:
	await _open()
	var boss: Boss = load("res://addons/selenyte/combat/boss.tscn").instantiate()
	boss.sight = 0.0
	boss.position = Vector3(5.0, 0.0, -10.0)
	_main.add_child(boss)
	for enemy: Enemy in [await _add_enemy(Vector3(0.0, 0.0, -5.0)), boss]:
		var home := enemy.global_position
		enemy.global_position.y = home.y - 19.0
		await tick()
		check(not enemy.health.is_dead(), "%s: not at 19 m" % enemy.name)
		enemy.global_position.y = home.y - 21.0
		await ticks(2)
		check(enemy.health.is_dead() and not enemy.visible, "%s: gone at 21 m" % enemy.name)
		var height := enemy.global_position.y
		await ticks(10)
		check(enemy.global_position.y == height, "%s: it falls no more" % enemy.name)
		enemy.revive()
		await ticks(10)
		var back := enemy.global_position.distance_to(home) < 0.1
		check(back and enemy.visible and not enemy.health.is_dead(), "%s: it is back" % enemy.name)
	await close_scene(_main)


func test_a_dive_on_a_head_hits() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -0.1))
	_player.inventory.add(load("res://addons/selenyte/items/sword.tres"))
	_player.global_position.y = 3.0
	await ticks(2)
	_player.attack.start()
	await ticks(60)
	check(enemy.health.is_dead(), "with %d left" % enemy.health.current)
	check(_player.global_position.y < 0.1, "and it slides off")
	await close_scene(_main)
