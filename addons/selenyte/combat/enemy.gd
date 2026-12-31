class_name Enemy
extends ThirdPersonCharacter
## A character that goes after the nearest one of another team, and hits it.
##
## It does not notice anyone behind a wall, but follows whom it has noticed. With a
## `WalkMap` in the level it finds a way around walls, and without one it walks in a
## straight line. It does not step off an edge, and goes back to its place when its
## target is far away.

## How long it goes after someone who hit it from far away.
const ANGER_TIME := 6.0
## How often it looks for the way again, in seconds.
const PATH_TIME := 0.25

## How far away, and how much higher or lower, it notices someone.
@export_range(0.0, 50.0, 0.5, "or_greater", "suffix:m") var sight := 7.0
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m") var sight_height := 1.5
@export_range(0.1, 10.0, 0.05, "suffix:m") var attack_distance := 1.2
## How long it lies on the ground before it is gone.
@export_range(0.0, 20.0, 0.1, "suffix:s") var lie_time := 3.0
## What defeating it gives to a character with an `Experience`.
@export_range(0, 1000, 1, "or_greater") var experience_given := 10
## The colour of the first material of its model.
@export var color := Color(0.75, 0.16, 0.14)

## The paint, by the material it is made from and its colour. Enemies share it.
static var _paints := { }

var _home: Transform3D
var _anger := 0.0
var _path := PackedVector3Array()
var _path_age := INF
var _target: ThirdPersonCharacter
var _way := Vector3.ZERO
var _lying := 0.0
var _easy_health := 0
var _easy_strength := 0
var _easy_windup := 0.0
var _easy_magic := 0
# How much of its health it has, 0 to 1, before any rounding for the difficulty.
var _health_part := 1.0


func _ready() -> void:
	super()
	_home = global_transform
	_easy_health = health.maximum
	_easy_strength = attack.strength
	_easy_windup = attack.windup
	_easy_magic = magic.strength if magic else 0
	health.changed.connect(
		func() -> void:
			_health_part = float(health.current) / health.maximum,
	)
	apply_difficulty()
	var mesh: MeshInstance3D = $Model.find_children("*", "MeshInstance3D", true, false).pop_front()
	if mesh:
		mesh.set_surface_override_material(0, _painted(mesh.get_active_material(0)))


func _physics_process(delta: float) -> void:
	if global_position.y < _home.origin.y - 20.0:
		health.take(health.current)
		_lying = lie_time
	if health.is_dead():
		_lying += delta
		if _lying >= lie_time:
			_set_gone(true)
			return
	else:
		_path_age += delta
		_anger = maxf(_anger - delta, 0.0)
		_think()
	super(delta)


## It keeps the same part of its health, also after several changes.
func apply_difficulty() -> void:
	var hard := Difficulty.is_hard
	var part := _health_part
	health.maximum = ceili(_easy_health * (Difficulty.HEALTH if hard else 1.0))
	health.put(ceili(health.maximum * part))
	_health_part = part # Not the rounded one, or each change would heal it a little.
	attack.strength = _easy_strength + (Difficulty.DAMAGE if hard else 0)
	if magic:
		magic.strength = _easy_magic + (Difficulty.DAMAGE if hard else 0)
	attack.windup = _easy_windup * (Difficulty.WARNING if hard else 1.0)


func is_fighting() -> bool:
	return _target != null and not health.is_dead()


## Whoever is nearest did it, even out of its sight. Without any `sight`, it does
## not mind.
func be_hit(damage: int, push: Vector3) -> bool:
	if not super(damage, push):
		return false
	if sight > 0.0:
		_anger = ANGER_TIME
	if _anger and _target == null:
		for other in opponents():
			if _target == null or _nearer(other, _target):
				_target = other
	return true


func aim_from(place: Vector3) -> Vector3:
	return (_target.middle() - place).normalized() if _target else -global_basis.z


## Puts it back in its place, alive.
func revive() -> void:
	super()
	global_transform = _home
	velocity = Vector3.ZERO
	_target = null
	_anger = 0.0
	_path_age = INF
	_lying = 0.0
	_set_gone(false)
	reset_physics_interpolation()


func load_state(state: Dictionary) -> void:
	super(state)
	if health.is_dead():
		_set_gone(true)


## One that is gone neither moves nor is animated, until it is revived.
func _set_gone(gone: bool) -> void:
	visible = not gone
	set_physics_process(not gone)
	$Animation.set_process(not gone)


func _painted(material: BaseMaterial3D) -> BaseMaterial3D:
	var key := [material, color]
	if not _paints.has(key):
		var paint: BaseMaterial3D = material.duplicate()
		paint.albedo_color = color
		_paints[key] = paint
	return _paints[key]


func _think() -> void:
	_way = Vector3.ZERO
	_target = _find_target()
	if attack.is_busy() or not is_on_floor():
		return
	var goal := _target.global_position if _target else _home.origin
	var way := goal - global_position
	var height := absf(way.y)
	way.y = 0.0
	if _target and way.length() < attack_distance and height < 1.2:
		face(way)
		attack.start()
	elif way.length() > 0.3:
		way = _next_place(goal) - global_position
		way.y = 0.0
		if way.length() > 0.1 and _has_ground(way.normalized()):
			_way = way.normalized()


## Where to walk now to get to `goal`, or as near as it can.
func _next_place(goal: Vector3) -> Vector3:
	if _path_age > PATH_TIME:
		_path_age = 0.0
		var map := get_world_3d().navigation_map
		_path = NavigationServer3D.map_get_path(map, global_position, goal, true)
	while _path.size() > 1 and _is_at(_path[0]):
		_path.remove_at(0)
	return _path[0] if _path else goal


func _is_at(place: Vector3) -> bool:
	return Vector2(place.x - global_position.x, place.z - global_position.z).length() < 0.3


## The one it already follows is lost only at half as far again, at any height.
func _find_target() -> ThirdPersonCharacter:
	var nearest: ThirdPersonCharacter = null
	var best := INF
	for other in opponents():
		var way := other.global_position - global_position
		var limit := sight * (1.5 if other == _target else 1.0)
		if other == _target and _anger > 0.0:
			limit = INF
		if way.length() >= minf(limit, best):
			continue
		if other == _target or (absf(way.y) < sight_height and _sees(other)):
			nearest = other
			best = way.length()
	return nearest


func _nearer(one: Node3D, other: Node3D) -> bool:
	var place := global_position
	return place.distance_to(one.global_position) < place.distance_to(other.global_position)


func _sees(other: ThirdPersonCharacter) -> bool:
	var eyes := Vector3.UP * 1.6
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + eyes,
		other.global_position + eyes,
		1,
		[get_rid(), other.get_rid()],
	)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _has_ground(way: Vector3) -> bool:
	var from := global_position + way * 0.7 + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.1, 1)
	ray.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _wanted_direction() -> Vector3:
	return _way


func _wants_to_run() -> bool:
	return false


func _wants_to_jump() -> bool:
	return false


func _wants_to_attack() -> bool:
	return false # `_think` attacks.


func _wants_to_roll() -> bool:
	return false


func _wants_to_cast() -> bool:
	return false
