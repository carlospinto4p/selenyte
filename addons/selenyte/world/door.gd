@tool
class_name Door
extends MovingBox
## A door that slides open while all its switches are on, or when a script calls
## `open()`. It does not close on anyone.

@export var switches: Array[FloorSwitch] = []

var is_open := false

var _sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	super()
	_sound.stream = preload("res://addons/selenyte/sounds/door.wav")
	add_child(_sound, false, Node.INTERNAL_MODE_FRONT)
	for switch in switches:
		switch.changed.connect(_follow_switches)


func _physics_process(delta: float) -> void:
	var goal := 1.0 if is_open else 0.0
	if amount == goal:
		return
	var next := move_toward(amount, goal, delta / travel_time)
	if is_open or not _is_blocked(next):
		_move_to(next)
		if amount == goal:
			get_tree().call_group(WalkMap.GROUP, "update")


func open() -> void:
	_set_open(true)


func close() -> void:
	_set_open(false)


func save_state() -> Dictionary:
	return { "open": is_open }


func load_state(state: Dictionary) -> void:
	is_open = SaveGame.value(state, "open", false)
	_move_to(1.0 if is_open else 0.0)
	get_tree().call_group(WalkMap.GROUP, "update")


func _set_open(value: bool) -> void:
	if is_open != value:
		is_open = value
		_sound.play()


func _follow_switches() -> void:
	_set_open(
		switches.all(
			func(switch: FloorSwitch) -> bool:
				return switch.is_on,
		)
	)


## Whether someone is where the door would be.
func _is_blocked(next: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape
	query.transform = Transform3D(basis, _place_at(next))
	if get_parent() is Node3D:
		query.transform = (get_parent() as Node3D).global_transform * query.transform
	query.collision_mask = 3
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query).any(
		func(found: Dictionary) -> bool:
			return found.collider is CharacterBody3D,
	)
