@tool
class_name Checkpoint
extends Area3D
## A flag that goes up when a player comes near. The game saves on `reached`, and
## puts the player back here after a fall. Only the last one is up.

signal reached

const CHECKPOINTS := &"checkpoints"
## The height of the flag when it is down and up.
const LOW := 0.5
const HIGH := 2.25

## Characters of this team raise it.
@export var team := &"players"
@export_range(0.5, 10.0, 0.1, "suffix:m") var radius := 1.6:
	set(value):
		radius = value
		_shape.radius = value
@export var color := Color(0.4, 0.9, 1.0)

## What it says for a moment when it goes up.
@export var text := "Saved"

var is_up := false

var _shape := SphereShape3D.new()
var _paint := StandardMaterial3D.new()
var _sound := AudioStreamPlayer3D.new()
var _flag := MeshInstance3D.new()
var _words := Label3D.new()


func _init() -> void:
	collision_layer = 0
	collision_mask = 3
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	_shape.radius = radius
	add_child(collision, false, Node.INTERNAL_MODE_FRONT)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.09
	pole.height = 2.6
	var stand := MeshInstance3D.new()
	stand.mesh = pole
	stand.position.y = 1.3
	add_child(stand, false, Node.INTERNAL_MODE_FRONT)
	var cloth := PrismMesh.new()
	cloth.size = Vector3(0.6, 0.9, 0.04)
	cloth.material = _paint
	_flag.mesh = cloth
	_flag.rotation.z = -PI / 2.0
	_flag.position = Vector3(0.5, LOW, 0.0)
	add_child(_flag, false, Node.INTERNAL_MODE_FRONT)
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.font_size = 64
	_words.outline_size = 16
	_words.position.y = 3.0
	_words.hide()
	add_child(_words, false, Node.INTERNAL_MODE_FRONT)


func _ready() -> void:
	_sound.stream = preload("res://addons/selenyte/sounds/checkpoint.wav")
	add_child(_sound, false, Node.INTERNAL_MODE_FRONT)
	add_to_group(SaveGame.GROUP)
	add_to_group(CHECKPOINTS)
	_set_up(false)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


## The one that is up in the scene of `node`, or null.
static func last(node: Node) -> Checkpoint:
	for checkpoint: Checkpoint in node.get_tree().get_nodes_in_group(CHECKPOINTS):
		if checkpoint.is_up:
			return checkpoint
	return null


func save_state() -> Dictionary:
	return { "up": is_up }


func load_state(state: Dictionary) -> void:
	_set_up(state.up)
	_flag.position.y = _flag_height()


func _on_body_entered(body: Node3D) -> void:
	var character := body as ThirdPersonCharacter
	if is_up or character == null or character.team != team or character.health.is_dead():
		return
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group(CHECKPOINTS):
		checkpoint._set_up(checkpoint == self)
	_sound.play()
	Burst.at(get_parent(), global_position + Vector3.UP * HIGH, color, 24)
	_words.text = text
	_words.show()
	get_tree().create_timer(1.5, false).timeout.connect(_words.hide)
	reached.emit()


func _process(delta: float) -> void:
	_flag.position.y = move_toward(_flag.position.y, _flag_height(), 4.0 * delta)


func _set_up(value: bool) -> void:
	is_up = value
	_paint.albedo_color = color if is_up else Color(0.3, 0.3, 0.35)


func _flag_height() -> float:
	return HIGH if is_up else LOW
