class_name Fireball
extends Node3D
## What a `Spell` throws. It flies straight, and bursts at a wall or an enemy of who
## threw it. One who rolls is not hit.

const GROUP := &"fireballs"

@export_range(0.05, 3.0, 0.05, "suffix:m") var radius := 0.25
@export var color := Color(1.0, 0.55, 0.15)

## Who threw it.
var caster: ThirdPersonCharacter

var _spell: Spell
var _damage := 0
var _way := Vector3.ZERO
var _left := 0.0
var _query := PhysicsShapeQueryParameters3D.new()

@onready var _sound: AudioStreamPlayer3D = $Blast


func fly(
	thrower: ThirdPersonCharacter,
	spell: Spell,
	damage: int,
	from: Vector3,
	way: Vector3,
) -> void:
	add_to_group(GROUP)
	caster = thrower
	_spell = spell
	_damage = damage
	_way = way
	_left = spell.distance
	var ball := SphereShape3D.new()
	ball.radius = radius
	_query.shape = ball
	_query.collision_mask = 3
	_query.exclude = [thrower.get_rid()]
	global_position = from
	reset_physics_interpolation()
	# Not before, or its first spark stays where the fireball was made.
	($Trail as CPUParticles3D).emitting = true


## Not once it has burst, while its sound still plays.
func is_flying() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	if not is_flying():
		return
	if not is_instance_valid(caster):
		queue_free()
		return
	global_position += _way * _spell.speed * delta
	_left -= _spell.speed * delta
	_query.transform.origin = global_position
	for touched in get_world_3d().direct_space_state.intersect_shape(_query):
		var other := touched.collider as ThirdPersonCharacter
		if other == null or (other.team != caster.team and not other.is_rolling()):
			_burst(other)
			return
	if _left <= 0.0:
		_burst(null)


func _burst(touched: ThirdPersonCharacter) -> void:
	_left = 0.0
	for other in caster.opponents():
		var way := other.middle() - global_position
		if other != touched and (way.length() > _spell.blast or other.is_rolling()):
			continue
		way.y = 0.0
		if other.be_hit(_damage, way.normalized() * _spell.push):
			caster.attack.hit.emit(other)
	for part in get_children():
		if part is Node3D and part != _sound:
			part.hide()
	Burst.at(get_parent(), global_position, color, 36, 6.0)
	_sound.finished.connect(queue_free)
	_sound.play()
