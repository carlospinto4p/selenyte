@tool
class_name Checkpoint
extends Area3D
## A lamp that lights when a player comes near. The game saves on `reached`, and
## puts the player back here after a fall. Only the last one is lit.

signal reached

const CHECKPOINTS := &"checkpoints"

## Characters of this team light it.
@export var team := &"players"
@export_range(0.5, 10.0, 0.1, "suffix:m") var radius := 1.6:
	set(value):
		radius = value
		_shape.radius = value
@export var color := Color(0.4, 0.9, 1.0)

var is_lit := false

var _shape := SphereShape3D.new()
var _paint := StandardMaterial3D.new()
var _sound := AudioStreamPlayer3D.new()


func _init() -> void:
	collision_layer = 0
	collision_mask = 3
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	_shape.radius = radius
	add_child(collision, false, Node.INTERNAL_MODE_FRONT)
	_paint.emission_enabled = true
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.09
	pole.height = 1.5
	_add_part(pole, 0.75)
	var lamp := SphereMesh.new()
	lamp.radius = 0.2
	lamp.height = 0.4
	lamp.material = _paint
	_add_part(lamp, 1.65)


func _ready() -> void:
	_sound.stream = preload("res://addons/selenyte/sounds/checkpoint.wav")
	add_child(_sound, false, Node.INTERNAL_MODE_FRONT)
	add_to_group(SaveGame.GROUP)
	add_to_group(CHECKPOINTS)
	_set_lit(false)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


## The lit one in the scene of `node`, or null.
static func last(node: Node) -> Checkpoint:
	for checkpoint: Checkpoint in node.get_tree().get_nodes_in_group(CHECKPOINTS):
		if checkpoint.is_lit:
			return checkpoint
	return null


func save_state() -> Dictionary:
	return { "lit": is_lit }


func load_state(state: Dictionary) -> void:
	_set_lit(state.lit)


func _on_body_entered(body: Node3D) -> void:
	var character := body as ThirdPersonCharacter
	if is_lit or character == null or character.team != team or character.health.is_dead():
		return
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group(CHECKPOINTS):
		checkpoint._set_lit(checkpoint == self)
	_sound.play()
	reached.emit()


func _set_lit(value: bool) -> void:
	is_lit = value
	_paint.albedo_color = color if is_lit else Color(0.3, 0.3, 0.35)
	_paint.emission = color * (1.5 if is_lit else 0.0)


func _add_part(mesh: Mesh, height: float) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = height
	add_child(part, false, Node.INTERNAL_MODE_FRONT)
