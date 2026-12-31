class_name CharacterEffects
extends Node
## The sparks, the dust and the shaking of the camera for the character it is a
## child of. Only the camera that follows this character shakes, unless it `shakes_ground`.

@export var sparks := Color(1.0, 0.85, 0.4)
@export var dust := Color(0.85, 0.82, 0.78)
## How much the camera shakes, 0 to 1, when it hits someone and when it is hit.
@export_range(0.0, 1.0, 0.05) var hit_shake := 0.3
@export_range(0.0, 1.0, 0.05) var hurt_shake := 0.6
## Whether its landing after an attack in the air shakes the camera of everyone, such as
## for a boss.
@export var shakes_ground := false

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	# Its `attack` and `health` are set when it is ready, after its children.
	await _character.ready
	_character.landed.connect(_raise_dust)
	_character.rolled.connect(_raise_dust)
	_character.attack.hit.connect(_shake.bind(hit_shake).unbind(1))
	_character.attack.dive_landed.connect(_slam)
	if _character.experience:
		_character.experience.levelled_up.connect(_shine)
	_character.health.hurt.connect(_get_hurt)
	_character.health.died.connect(_get_hurt)


func _raise_dust() -> void:
	Burst.at(_character.get_parent(), _character.global_position, dust, 10, 2.0)


func _slam() -> void:
	Burst.at(_character.get_parent(), _character.global_position, dust, 36, 6.0)
	_shake(hurt_shake, shakes_ground)


func _shine() -> void:
	var middle := _character.global_position + Vector3.UP
	Burst.at(_character.get_parent(), middle, Color(1.0, 0.82, 0.3), 40, 6.0)


func _get_hurt() -> void:
	Burst.at(_character.get_parent(), _character.global_position + Vector3.UP * 1.2, sparks)
	_shake(hurt_shake)


func _shake(amount: float, for_all := false) -> void:
	var camera := get_viewport().get_camera_3d() as FollowCamera
	if camera and (for_all or camera.target == _character):
		camera.shake(amount)
