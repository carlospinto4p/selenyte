class_name Pickup
extends Area3D
## An item that lies in the level until a player walks over it.

signal taken

@export var item: Item
@export_range(1, 100, 1, "or_greater") var count := 1
## Characters of this team take it.
@export var team := &"players"
@export_range(0.2, 5.0, 0.1, "suffix:m") var radius := 0.9
@export var color := Color(1.0, 0.85, 0.4)

var _model: Node3D
var _sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	collision.shape = shape
	collision.position.y = 0.5
	add_child(collision)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.48
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	ring.material = paint
	var circle := MeshInstance3D.new()
	circle.mesh = ring
	circle.scale.y = 0.3
	add_child(circle)
	if item and item.model:
		_model = item.model.instantiate()
		_model.position.y = 0.5
		_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_model)
	_sound.stream = preload("res://addons/selenyte/sounds/pickup.wav")
	add_child(_sound)
	add_to_group(SaveGame.GROUP)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _model:
		_model.rotate_y(1.5 * delta)


func save_state() -> Dictionary:
	return { "taken": not visible }


func load_state(state: Dictionary) -> void:
	_set_taken(SaveGame.value(state, "taken", false))


func _on_body_entered(body: Node3D) -> void:
	var character := body as ThirdPersonCharacter
	if not visible or character == null or character.team != team:
		return
	if character.inventory == null or character.health.is_dead():
		return
	# Who was moved away, such as by a restart, is still reported here for a moment.
	if character.global_position.distance_to(global_position) > radius + 1.0:
		return
	_set_taken(true)
	_sound.play()
	Burst.at(get_parent(), global_position + Vector3.UP * 0.6, color, 18)
	character.inventory.add(item, count)
	taken.emit()


func _set_taken(value: bool) -> void:
	visible = not value
	set_deferred("monitoring", not value)
