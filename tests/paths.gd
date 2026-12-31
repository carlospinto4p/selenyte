extends PlayTest
## How enemies find their way:
##   godot --headless --fixed-fps 60 --path . --script res://tests/paths.gd

const SCENE := "res://tests/samples/playground.tscn"
const ENEMY := "res://addons/selenyte/combat/enemy.tscn"

var _main: Node3D
var _player: ThirdPersonCharacter
var _enemy: Enemy


func test_goes_around_a_wall() -> void:
	for has_map: bool in [false, true]:
		await _open()
		# It opens towards the enemy, so a straight line ends inside it.
		_add_wall(Vector3(0.0, 1.0, 2.0), Vector3(6.0, 2.0, 0.4))
		_add_wall(Vector3(-3.0, 1.0, 0.5), Vector3(0.4, 2.0, 3.0))
		_add_wall(Vector3(3.0, 1.0, 0.5), Vector3(0.4, 2.0, 3.0))
		if has_map:
			await _add_map()
		_notice()
		var got_there := await _reaches_player(500)
		check(got_there == has_map, "with a map it gets around, without one it does not")
		await close_scene(_main)


func test_a_door_opens_the_way() -> void:
	await _open()
	_add_wall(Vector3(-11.5, 1.5, 2.0), Vector3(20.0, 3.0, 0.4))
	_add_wall(Vector3(11.5, 1.5, 2.0), Vector3(20.0, 3.0, 0.4))
	var door := Door.new()
	door.size = Vector3(3.0, 3.0, 0.4)
	door.position = Vector3(0.0, 1.5, 2.0)
	_main.add_child(door)
	await _add_map()
	_enemy.global_position = Vector3(4.0, 0.0, -1.0)
	_notice()
	check(not await _reaches_player(200), "a closed door keeps it out")
	door.open()
	check(await _reaches_player(300), "an open one lets it in")
	await close_scene(_main)


func test_does_not_notice_through_a_wall() -> void:
	await _open()
	var wall := _add_wall(Vector3(0.0, 1.5, 2.0), Vector3(6.0, 3.0, 0.4))
	await ticks(60)
	check(_enemy.global_position.z < -0.8, "it stays in its place")
	wall.free()
	await ticks(60)
	check(_enemy.global_position.z > 0.0, "it comes once it sees the player")
	await close_scene(_main)


func test_climbs_after_the_player_and_goes_home() -> void:
	await _open()
	await _add_map()
	# The gentle slope goes up from z -2.5 to -9.5 at x -7.
	_enemy.global_position = Vector3(-7.0, 0.0, 1.0)
	_player.global_position = Vector3(-7.0, 2.2, -6.5)
	_player.reset_physics_interpolation()
	_notice()
	check(await _reaches_player(400), "it goes up the slope")
	_player.global_position = Vector3(15.0, 0.0, 15.0)
	await ticks(700)
	var left := _enemy.global_position.distance_to(Vector3(0.0, 0.0, -1.0))
	check(left < 0.6, "and back to its place, not %.1f m from it" % left)
	await close_scene(_main)


func test_stays_out_of_reach_of_a_gap() -> void:
	await _open()
	_add_wall(Vector3(0.0, -0.5, 26.0), Vector3(6.0, 1.0, 6.0))
	var platform := MovingPlatform.new()
	platform.position = Vector3(0.0, -0.25, 21.5)
	platform.travel = Vector3(20.0, 0.0, 0.0)
	_main.add_child(platform)
	await _add_map()
	_enemy.global_position = Vector3(0.0, 0.0, 17.0)
	_player.global_position = Vector3(0.0, 0.0, 24.0)
	_player.reset_physics_interpolation()
	_notice()
	await ticks(300)
	check(_enemy.global_position.y > -0.1, "it does not fall")
	check(_enemy.global_position.z > 18.5, "but waits at the edge")
	check(_enemy.global_position.z < 20.5, "and not on the platform")
	await close_scene(_main)


func test_goes_around_boxes_made_in_the_editor() -> void:
	await _open()
	for part: Array in [
		[Vector3(0.0, 1.0, 2.0), Vector3(6.0, 2.0, 0.4)],
		[Vector3(-3.0, 1.0, 0.5), Vector3(0.4, 2.0, 3.0)],
		[Vector3(3.0, 1.0, 0.5), Vector3(0.4, 2.0, 3.0)],
	]:
		var box := CSGBox3D.new()
		box.position = part[0]
		box.size = part[1]
		box.use_collision = true
		_main.add_child(box)
	# This one is not solid, so it is in nobody's way.
	var picture := CSGBox3D.new()
	picture.position = Vector3(4.5, 1.0, 1.0)
	picture.size = Vector3(2.5, 2.0, 8.0)
	_main.add_child(picture)
	await ticks(2)
	var warnings := WarningCounter.new()
	OS.add_logger(warnings)
	await _add_map()
	OS.remove_logger(warnings)
	check(warnings.count == 0, "the map is made without a warning")
	_notice()
	check(await _reaches_player(500), "and it gets around them")
	await close_scene(_main)


func test_looks_again_at_a_box_that_was_just_added() -> void:
	await _open()
	await _add_map()
	var map: WalkMap = get_first_node_in_group(WalkMap.GROUP)
	var before := map.navigation_mesh.get_polygon_count()
	var box := CSGBox3D.new()
	box.size = Vector3(6.0, 2.0, 0.4)
	box.position = Vector3(0.0, 1.0, 2.0)
	box.use_collision = true
	_main.add_child(box)
	map.update()
	map.update()
	await ticks(3)
	check(map.navigation_mesh.get_polygon_count() > before, "the way now goes around it")
	await close_scene(_main)


func _open() -> void:
	_main = await open_scene(SCENE)
	_player = _main.get_node("Character")
	_main.get_node("Ball").free()
	_player.global_position = Vector3(0.0, 0.0, 5.0)
	_player.reset_physics_interpolation()
	_enemy = load(ENEMY).instantiate()
	_enemy.position = Vector3(0.0, 0.0, -1.0)
	_enemy.sight = 0.0
	_main.add_child(_enemy)
	await ticks(3)
	_enemy.sight = 9.0
	_enemy.set_physics_process(false)
	await ticks(1)
	_enemy.set_physics_process(true)


## It follows the player from now on, as if it had seen them.
func _notice() -> void:
	_enemy._target = _player


func _reaches_player(count: int) -> bool:
	for tick in count:
		await ticks(1)
		if _enemy.global_position.distance_to(_player.global_position) < 1.3:
			return true
	return false


func _add_map() -> void:
	var map := WalkMap.new()
	_main.add_child(map)
	for tick in 200:
		await ticks(1)
		if map.navigation_mesh and map.navigation_mesh.get_polygon_count() > 0:
			break
	await ticks(3)


func _add_wall(place: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	wall.add_child(shape)
	wall.position = place
	_main.add_child(wall)
	return wall


class WarningCounter:
	extends Logger

	var count := 0


	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_backtraces: Array[ScriptBacktrace],
	) -> void:
		if error_type == ERROR_TYPE_WARNING:
			count += 1
