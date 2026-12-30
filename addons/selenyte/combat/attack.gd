class_name Attack
extends Node
## A blow at whoever is in front of the character it is a child of.
##
## It hits every character of another team within reach, and turns to the nearest
## one first.

## The warning before the blow starts. Not sent without a `windup`.
signal wound_up
signal swung
signal hit(target: ThirdPersonCharacter)

@export_range(0, 100, 1, "or_greater") var damage := 1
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

enum Step {
	READY,
	WINDUP,
	SWING,
	RECOVERY,
}

var _step := Step.READY
var _left := 0.0

@onready var _character: ThirdPersonCharacter = get_parent()


func _physics_process(delta: float) -> void:
	if _step == Step.READY:
		return
	_left -= delta
	if _left > 0.0:
		return
	match _step:
		Step.WINDUP:
			_swing()
		Step.SWING:
			_strike()
			_go(Step.RECOVERY, recovery)
		Step.RECOVERY:
			_step = Step.READY


func start() -> void:
	if _step != Step.READY:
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
	if _step in [Step.WINDUP, Step.SWING]:
		_go(Step.RECOVERY, recovery)


func is_busy() -> bool:
	return _step != Step.READY


func _swing() -> void:
	_go(Step.SWING, contact)
	swung.emit()


func _strike() -> void:
	for target in _targets(reach, arc):
		var way := target.global_position - _character.global_position
		way.y = 0.0
		if target.be_hit(damage, way.normalized() * push):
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
		if way.length() > distance or height > 1.2:
			continue
		if way.angle_to(-_character.global_basis.z) <= width / 2.0:
			found.append(other)
	found.sort_custom(
		func(a: Node3D, b: Node3D) -> bool:
			var from := _character.global_position
			return from.distance_to(a.global_position) < from.distance_to(b.global_position),
	)
	return found
