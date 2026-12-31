class_name Attack
extends Node
## A blow at whoever is in front of the character it is a child of.
##
## It hits every character of another team within reach, and turns to the nearest
## one first. A weapon in the character's hand brings its own numbers, and with one
## that has a dive, an attack in the air strikes everyone around where it lands.

## The warning before the blow starts. Not sent without a `windup`.
signal wound_up
signal swung
## An attack in the air starts, and lands.
signal dived
signal dive_landed
signal hit(target: ThirdPersonCharacter)

@export_range(0, 100, 1, "or_greater") var damage := 1
## Added to every blow, with a weapon too.
@export_range(0, 100, 1, "or_greater") var strength := 0
@export_range(0.1, 10.0, 0.05, "or_greater", "suffix:m") var reach := 1.5
## How wide in front of it the blow hits.
@export_range(0.0, 360.0, 1.0, "radians_as_degrees") var arc := deg_to_rad(110.0)
## It turns to someone this near, if they are more or less in front.
@export_range(0.0, 10.0, 0.05, "or_greater", "suffix:m") var aim_distance := 2.5
## How fast the target is thrown back.
@export_range(0.0, 30.0, 0.5, "or_greater", "suffix:m/s") var push := 6.0
@export_group("Times")
## The warning, then from the start of the blow to the hit, then until the next.
@export_range(0.0, 3.0, 0.05, "suffix:s") var windup := 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var contact := 0.08
@export_range(0.0, 5.0, 0.05, "suffix:s") var recovery := 0.35

## How much higher or lower someone can be and still be hit, in metres.
const HEIGHT := 1.2
## A dive hangs in the air for this long, in seconds, then falls this fast, in m/s.
const DIVE_PAUSE := 0.2
const DIVE_SPEED := 16.0

enum Step {
	READY,
	WINDUP,
	SWING,
	DIVE,
	RECOVERY,
}

## The damage of a blow now, with the weapon in its hand.
var power: int:
	get:
		return damage_with(_character.inventory.held if _character.inventory else null)

var _step := Step.READY
var _left := 0.0
# What this blow is made with. Null for bare hands.
var _weapon: Weapon

@onready var _character: ThirdPersonCharacter = get_parent()


func _physics_process(delta: float) -> void:
	if _step == Step.READY:
		return
	_left -= delta
	if _step == Step.DIVE:
		_dive()
		return
	if _left > 0.0:
		return
	match _step:
		Step.WINDUP:
			_swing()
		Step.SWING:
			_strike(damage_with(_weapon), reach_with(_weapon), arc)
			_recover()
		Step.RECOVERY:
			_step = Step.READY


func start() -> void:
	if _step != Step.READY:
		return
	_weapon = _character.inventory.held if _character.inventory else null
	if _weapon and _weapon.dive_damage and not _character.is_on_floor():
		_go(Step.DIVE, DIVE_PAUSE)
		dived.emit()
		return
	var near := _targets(aim_distance, PI)
	if near:
		_character.face(near[0].global_position - _character.global_position)
	if windup > 0.0:
		_go(Step.WINDUP, windup)
		wound_up.emit()
	else:
		_swing()


## Stops a blow that has not hit yet, such as when the character is hit first.
func cancel() -> void:
	if _step in [Step.WINDUP, Step.SWING, Step.DIVE]:
		_recover()


## The damage of a blow with a weapon, or with null for bare hands.
func damage_with(weapon: Weapon) -> int:
	return (weapon.damage if weapon else damage) + strength


func reach_with(weapon: Weapon) -> float:
	return weapon.reach if weapon else reach


## The damage of an attack in the air. 0 without one.
func dive_damage_with(weapon: Weapon) -> int:
	return weapon.dive_damage + strength if weapon and weapon.dive_damage else 0


func is_busy() -> bool:
	return _step != Step.READY


func is_winding_up() -> bool:
	return _step == Step.WINDUP


## How long the warning still lasts, in seconds. 0 without one.
func windup_left() -> float:
	return maxf(_left, 0.0) if _step == Step.WINDUP else 0.0


func is_diving() -> bool:
	return _step == Step.DIVE


func _swing() -> void:
	_go(Step.SWING, _weapon.contact if _weapon else contact)
	swung.emit()


func _dive() -> void:
	if _character.is_on_floor():
		_strike(dive_damage_with(_weapon), _weapon.dive_reach, TAU)
		_recover()
		dive_landed.emit()
	elif _left > 0.0:
		# It hangs, so that a dive is not a way to jump higher.
		_character.velocity.y = minf(_character.velocity.y, 0.5)
	else:
		_character.velocity.y = -DIVE_SPEED


func _recover() -> void:
	_go(Step.RECOVERY, _weapon.recovery if _weapon else recovery)


func _strike(amount: int, distance: float, width: float) -> void:
	for target in _targets(distance, width):
		var way := target.global_position - _character.global_position
		way.y = 0.0
		if target.be_hit(amount, way.normalized() * push):
			hit.emit(target)


func _go(step: Step, time: float) -> void:
	_step = step
	_left = time


## The living characters of other teams in front, the nearest first.
func _targets(distance: float, width: float) -> Array[ThirdPersonCharacter]:
	var found: Array[ThirdPersonCharacter] = []
	for other in _character.opponents():
		var way := other.global_position - _character.global_position
		var height := absf(way.y)
		way.y = 0.0
		if way.length() > distance or (height > HEIGHT and other != _character.below):
			continue
		if way.angle_to(-_character.global_basis.z) <= width / 2.0:
			found.append(other)
	found.sort_custom(
		func(a: Node3D, b: Node3D) -> bool:
			var from := _character.global_position
			return from.distance_to(a.global_position) < from.distance_to(b.global_position),
	)
	return found
