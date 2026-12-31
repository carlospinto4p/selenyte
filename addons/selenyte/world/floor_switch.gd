@tool
class_name FloorSwitch
extends Area3D
## A plate on the floor that is on when someone, or a loose object, is on it.

signal changed

## Whether it stays on for good, or only while something is on it.
@export var stays_on := true
@export_range(0.3, 10.0, 0.1, "suffix:m") var width := 1.4:
	set(value):
		width = value
		_resize()
@export var off_color := Color(0.95, 0.45, 0.2)
@export var on_color := Color(0.35, 0.95, 0.5)

var is_on := false

# Ticks in which it does not look at who is on it.
var _blind := 0
var _mesh := MeshInstance3D.new()
var _box := BoxMesh.new()
var _shape := BoxShape3D.new()
var _paint := StandardMaterial3D.new()
var _sound := AudioStreamPlayer3D.new()


func _init() -> void:
	collision_layer = 0
	collision_mask = 3
	_paint.emission_enabled = true
	_box.material = _paint
	_mesh.mesh = _box
	add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	collision.position.y = 0.3
	add_child(collision, false, Node.INTERNAL_MODE_FRONT)
	_resize()


func _ready() -> void:
	_sound.stream = preload("res://addons/selenyte/sounds/switch.wav")
	add_child(_sound, false, Node.INTERNAL_MODE_FRONT)
	add_to_group(SaveGame.GROUP)
	_show_state()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	if _blind > 0:
		_blind -= 1
		return
	if is_on and stays_on:
		return
	var pressed := get_overlapping_bodies().any(
		func(body: Node3D) -> bool:
			return body is CharacterBody3D or body is RigidBody3D,
	)
	if pressed != is_on:
		is_on = pressed
		_sound.play()
		_show_state()
		changed.emit()


func save_state() -> Dictionary:
	return { "on": is_on }


func load_state(state: Dictionary) -> void:
	is_on = SaveGame.value(state, "on", false)
	# Who was moved away is still reported on it for a moment.
	_blind = 3
	_show_state()


## It is green and lower while it is on.
func _show_state() -> void:
	_paint.albedo_color = on_color if is_on else off_color
	_paint.emission = _paint.albedo_color * 0.5
	_mesh.position.y = -0.02 if is_on else 0.04


func _resize() -> void:
	_box.size = Vector3(width, 0.12, width)
	_shape.size = Vector3(width * 0.8, 0.6, width * 0.8)
