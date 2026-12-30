class_name ThirdPersonCharacter
extends CharacterBody3D
## A character that walks, runs, jumps and climbs slopes.
##
## It moves relative to the active camera and turns to face where it goes. Its
## front is -Z, and its `Model` node is turned around, because a model that faces
## Blender's front view arrives facing +Z. The steepest slope it climbs is
## `floor_max_angle`.

signal jumped
## After a fall, or a jump. Not after a small step down.
signal landed

## The slowest fall that counts as a landing, in m/s.
const LANDING_SPEED := 1.5

@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m/s") var walk_speed := 3.0
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m/s") var run_speed := 6.0
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:m") var jump_height := 1.2
## How fast it reaches its speed, and how fast it stops.
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:m/s²") var acceleration := 30.0
@export_range(0.0, 1440.0, 1.0, "radians_as_degrees") var turn_speed := deg_to_rad(720.0)


func _ready() -> void:
	DefaultInput.add_missing()


func _physics_process(delta: float) -> void:
	var direction := _wanted_direction()
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	var ground := Vector3(velocity.x, 0.0, velocity.z)
	ground = ground.move_toward(direction * speed, acceleration * delta)
	velocity.x = ground.x
	velocity.z = ground.z

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)
		jumped.emit()

	if direction:
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)
	var falling := not is_on_floor() and velocity.y < -LANDING_SPEED
	move_and_slide()
	if falling and is_on_floor():
		landed.emit()


## Where the player steers, on the ground plane. Its length is 0 to 1.
func _wanted_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_basis.get_euler().y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
