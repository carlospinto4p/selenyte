class_name Magic
extends Node
## Lets the character it is a child of throw a spell. Name it `Magic`.
##
## Each spell uses mana, which comes back with time. It flies straight where the
## character aims: the player with the camera, an enemy at its target. It starts at the
## hand of the character, or in front of its chest if that hand is not stretched out.

signal cast_started

## How far in front of the middle of the body a hand is at least, stretched out.
const REACH := 0.3

@export var spell: Spell
## The most mana it can have, and how much comes back each second.
@export_range(1.0, 1000.0, 1.0, "or_greater") var maximum := 100.0
@export_range(0.0, 1000.0, 0.5, "or_greater") var recovery := 10.0
## Added to the damage of the spell.
@export_range(-100, 100, 1) var strength := 0

var mana := 0.0
## The damage it does now.
var power: int:
	get:
		return spell.damage + strength

var _left := 0.0
var _count := 1

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	refill()


func _physics_process(delta: float) -> void:
	mana = minf(mana + recovery * delta, maximum)
	if _left <= 0.0:
		return
	var before := _left
	_left -= delta
	if before > spell.recovery and _left <= spell.recovery:
		_throw()


## Starts the spell. With a `count`, that many fly out like a fan.
func cast(count := 1) -> bool:
	if is_busy() or mana < spell.cost:
		return false
	mana -= spell.cost
	_count = count
	_left = spell.contact + spell.recovery
	_character.face(_character.aim_from(_chest()))
	cast_started.emit()
	return true


## Stops a spell that does not fly yet.
func cancel() -> void:
	_left = minf(_left, spell.recovery)


func is_busy() -> bool:
	return _left > 0.0


func refill() -> void:
	mana = maximum
	_left = 0.0


func _throw() -> void:
	var from := _from()
	var way := _character.aim_from(from)
	for index in _count:
		var turn := (index - (_count - 1) / 2.0) * deg_to_rad(18.0)
		var ball: Fireball = spell.projectile.instantiate()
		_character.get_parent().add_child(ball)
		ball.fly(_character, spell, power, from, way.rotated(Vector3.UP, turn))


func _from() -> Vector3:
	var chest := _chest()
	var animation: CharacterAnimation = _character.get_node_or_null("Animation")
	var hand := animation.casting_place() if animation else Vector3.ZERO
	if -hand.z < REACH:
		hand = _character.to_local(chest) + Vector3.FORWARD * 0.5
	# A hand can be in a wall, or on the other side of it.
	var way := _character.global_transform * hand - chest
	var ball := SphereShape3D.new()
	ball.radius = 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = chest
	query.motion = way
	query.collision_mask = 3
	query.exclude = [_character.get_rid()]
	return chest + way * _character.get_world_3d().direct_space_state.cast_motion(query)[0]


func _chest() -> Vector3:
	return _character.middle() + Vector3.UP * 0.35
