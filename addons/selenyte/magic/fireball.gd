class_name Fireball
extends Node3D
## What a `Spell` throws. It flies straight, and bursts at a wall or an enemy of who
## threw it. One who rolls is not hit.

const GROUP := &"fireballs"

@export_range(0.05, 3.0, 0.05, "suffix:m") var radius := 0.25
@export var color := Color(1.0, 0.55, 0.15)

var _caster: ThirdPersonCharacter
var _spell: Spell
var _damage := 0
var _way := Vector3.ZERO
var _left := 0.0
var _query := PhysicsShapeQueryParameters3D.new()

@onready var _sound: AudioStreamPlayer3D = $Blast


func fly(
	caster: ThirdPersonCharacter,
	spell: Spell,
	damage: int,
	from: Vector3,
	way: Vector3,
) -> void:
	add_to_group(GROUP)
	_caster = caster
	_spell = spell
	_damage = damage
	_way = way
	_left = spell.distance
	var ball := SphereShape3D.new()
	ball.radius = radius
	_query.shape = ball
	_query.collision_mask = 3
	_query.exclude = [caster.get_rid()]
	global_position = from
	reset_physics_interpolation()
	# Not before, or its first spark stays where the fireball was made.
	($Trail as CPUParticles3D).emitting = true


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	if not is_instance_valid(_caster):
		queue_free()
		return
	global_position += _way * _spell.speed * delta
	_left -= _spell.speed * delta
	_query.transform.origin = global_position
	for touched in get_world_3d().direct_space_state.intersect_shape(_query):
		var other := touched.collider as ThirdPersonCharacter
		if other == null or (other.team != _caster.team and not other.is_rolling()):
			_burst(other)
			return
	if _left <= 0.0:
		_burst(null)


func _burst(touched: ThirdPersonCharacter) -> void:
	_left = 0.0
	for other in _caster.opponents():
		var way := other.middle() - global_position
		if other != touched and (way.length() > _spell.blast or other.is_rolling()):
			continue
		way.y = 0.0
		if other.be_hit(_damage, way.normalized() * _spell.push):
			_caster.attack.hit.emit(other)
	for part in get_children():
		if part is Node3D and part != _sound:
			part.hide()
	Burst.at(get_parent(), global_position, color, 36, 6.0)
	_sound.finished.connect(queue_free)
	_sound.play()
