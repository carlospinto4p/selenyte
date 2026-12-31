class_name HeldWeapon
extends Node
## Shows the weapon in the hand of the character it is a child of.

## Where the hand grips it, from the bone `hand` of the character's animation: the middle
## of the curled fingers. A weapon that is already in the hand moves with it.
@export var grip := Transform3D(
	Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN),
	Vector3(-0.032, 0.101, 0.0),
):
	set(value):
		grip = value
		if _hand:
			for weapon: Node3D in _hand.get_children():
				weapon.transform = grip

var _shown: Weapon
var _hand: BoneAttachment3D

@onready var _character: ThirdPersonCharacter = get_parent()
@onready var _inventory: Inventory = $"../Inventory"


func _ready() -> void:
	await _character.ready
	for skeleton: Skeleton3D in _character.get_node("Model").find_children(
		"*",
		"Skeleton3D",
		true,
		false,
	):
		if skeleton.find_bone(_character.animation.hand) != -1:
			_hand = BoneAttachment3D.new()
			skeleton.add_child(_hand)
			_hand.bone_name = _character.animation.hand
			break
	_inventory.changed.connect(_show_held)
	_show_held()


func _show_held() -> void:
	if _shown == _inventory.held:
		return
	_shown = _inventory.held
	if not _hand:
		if _shown:
			push_warning(
				"The model has no bone %s, so its weapon is not shown." % _character.animation.hand
			)
		return
	for old in _hand.get_children():
		old.free()
	if _shown and _shown.model:
		var model: Node3D = _shown.model.instantiate()
		model.transform = grip
		_hand.add_child(model)
