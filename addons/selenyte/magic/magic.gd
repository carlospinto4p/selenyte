class_name Magic
extends Node
## Lets the character it is a child of throw a spell. Name it `Magic`.
##
## Each spell uses mana, which comes back with time. It flies straight where the
## character aims: the player with the camera, an enemy at its target.

signal cast_started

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
	_character.face(_character.aim_from(_from()))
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
	var way := _character.aim_from(_from())
	for index in _count:
		var turn := (index - (_count - 1) / 2.0) * deg_to_rad(18.0)
		var ball: Fireball = spell.projectile.instantiate()
		_character.get_parent().add_child(ball)
		ball.fly(_character, spell, power, _from(), way.rotated(Vector3.UP, turn))


func _from() -> Vector3:
	return _character.middle() + Vector3.UP * 0.35
