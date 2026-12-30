extends PlayTest
## The fights:
##   godot --headless --fixed-fps 60 --path . --script res://tests/combat.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const SCENE := "res://tests/samples/playground.tscn"
const ENEMY := "res://addons/selenyte/combat/enemy.tscn"

var _main: Node3D
var _player: ThirdPersonCharacter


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
		press_mouse(MOUSE_BUTTON_LEFT, true)
		await ticks(2)
		press_mouse(MOUSE_BUTTON_LEFT, false)
		await ticks(2)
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
	await _picture("fallen")
	await ticks(120)
	check(not enemy.visible, "then it is gone")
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
			await _picture("warning")
		if _player.health.current < 5:
			break
	check(warned[0], "it warns before the blow")
	check(_player.health.current == 4, "then it hits")
	check(_player.get_node("Sounds/Hit").playing, "with a sound")
	await ticks(3)
	await _picture("hit")
	check(not _player.be_hit(1, Vector3.ZERO), "a second hit at once does not count")
	await close_scene(_main)


func test_a_hit_stops_the_enemys_blow() -> void:
	await _open()
	var enemy := await _add_enemy(Vector3(0.0, 0.0, -1.1), true)
	for tick in 60:
		await ticks(1)
		if enemy.attack.is_busy():
			break
	await _punch()
	await ticks(30)
	check(enemy.health.current == 2 and _player.health.current == 5, "the first to hit wins")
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


func _open() -> void:
	_main = await open_scene(SCENE)
	_player = _main.get_node("Character")
	_player.can_attack = true
	_player.global_position = Vector3(0.0, 0.0, 5.0)
	_player.reset_physics_interpolation()
	await ticks(5)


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
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(2)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	await ticks(12)


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)
