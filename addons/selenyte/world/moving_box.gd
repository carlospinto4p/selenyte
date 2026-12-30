@tool
class_name MovingBox
extends AnimatableBody3D
## A solid box that moves between where it is placed and `travel` from there.
## `Door` and `MovingPlatform` decide when.

@export var size := Vector3(3.0, 0.5, 3.0):
	set(value):
		size = value
		_resize()
@export var material: Material:
	set(value):
		material = value
		_box.material = value
## Where it goes, from where it is.
@export var travel := Vector3(0.0, 3.0, 0.0)
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:s") var travel_time := 1.0

## How far along it is, 0 to 1.
var amount := 0.0

var _place: Vector3
var _box := BoxMesh.new()
var _shape := BoxShape3D.new()


func _init() -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _box
	add_child(mesh, false, Node.INTERNAL_MODE_FRONT)
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	add_child(collision, false, Node.INTERNAL_MODE_FRONT)
	_resize()


func _ready() -> void:
	_place = position
	add_to_group(SaveGame.GROUP)
	set_physics_process(not Engine.is_editor_hint())


func _move_to(new_amount: float) -> void:
	amount = new_amount
	position = _place_at(amount)


## It starts and stops softly.
func _place_at(part: float) -> Vector3:
	return _place + travel * smoothstep(0.0, 1.0, part)


func _resize() -> void:
	_box.size = size
	_shape.size = size
