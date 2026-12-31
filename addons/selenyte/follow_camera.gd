class_name FollowCamera
extends Camera3D
## A camera that orbits `target` and stays on its side of any wall.
##
## The mouse turns it while the mouse is captured, and the right stick always
## does. The angle it has in the scene is the angle it starts at. The mouse wheel, and
## up and down on the gamepad's cross, zoom. C, or a press of the right stick, resets it.

@export var target: Node3D
## The point it looks at, above the target's origin.
@export_range(0.0, 5.0, 0.05, "or_greater", "suffix:m") var height := 1.5
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m") var distance := 4.0
@export_range(-89.0, 0.0, 1.0, "radians_as_degrees") var lowest_pitch := deg_to_rad(-70.0)
@export_range(0.0, 89.0, 1.0, "radians_as_degrees") var highest_pitch := deg_to_rad(60.0)
@export_group("Turning")
## The angle for each pixel the mouse moves.
@export_range(0.0, 1.0, 0.01, "radians_as_degrees") var mouse_speed := deg_to_rad(0.15)
## The angle for each second the stick is fully tilted.
@export_range(0.0, 720.0, 1.0, "radians_as_degrees") var stick_speed := deg_to_rad(180.0)
## How fast it goes back behind the target when the player resets it.
@export_range(0.1, 50.0, 0.1) var reset_speed := 12.0
@export_group("Zoom")
## How near and how far the player can bring it.
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m") var nearest := 0.3
@export_range(0.0, 50.0, 0.1, "or_greater", "suffix:m") var farthest := 8.0
## The space it keeps from the middle of the target's head, so that it never goes in.
@export_range(0.0, 1.0, 0.01, "suffix:m") var head_space := 0.27
## How far one step of the wheel moves it. 0 turns zoom off.
@export_range(0.0, 5.0, 0.05, "suffix:m") var zoom_step := 0.5
@export_group("Shaking")
## How far the picture moves at the strongest. 0 turns shaking off.
@export_range(0.0, 1.0, 0.01, "suffix:m") var shake_distance := 0.12
@export_range(0.1, 10.0, 0.1) var shake_recovery := 1.3
@export_group("Walls")
## What the camera does not go through.
@export_flags_3d_physics var wall_mask := 1
## The space it keeps from a wall. Keep it under the target's own radius, so
## that the check never starts inside a wall the target leans on.
@export_range(0.05, 1.0, 0.01, "suffix:m") var wall_margin := 0.3
## How fast it moves back out after a wall. It moves in at once.
@export_range(0.1, 20.0, 0.1) var return_speed := 5.0
## Closer than this, the target is hidden, since it would fill the view.
@export_range(0.0, 5.0, 0.05, "suffix:m") var hide_distance := 0.25

var _yaw := 0.0
var _pitch := 0.0
var _distance := 0.0
var _start_pitch := 0.0
var _start_distance := 0.0
var _resets := false
var _reset_yaw := 0.0
var _hides_target := false
var _shaking := 0.0
var _ball := SphereShape3D.new()
var _probe := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	DefaultInput.add_missing()
	# It places itself on every drawn frame, so nothing else may move it.
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_yaw = global_rotation.y
	_pitch = global_rotation.x
	_distance = distance
	_start_pitch = _pitch
	_start_distance = distance
	_probe.shape = _ball
	# Behind the target from the start, also in a game that starts paused.
	_process.call_deferred(0.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(motion.screen_relative * mouse_speed)
	elif event.is_action_pressed("zoom_in"):
		zoom(-1.0)
	elif event.is_action_pressed("zoom_out"):
		zoom(1.0)
	elif event.is_action_pressed("reset_camera"):
		reset()


func _process(delta: float) -> void:
	turn(Input.get_vector("look_left", "look_right", "look_up", "look_down") * stick_speed * delta)
	if _resets:
		var part := 1.0 - exp(-reset_speed * delta)
		_yaw = lerp_angle(_yaw, _reset_yaw, part)
		_pitch = lerpf(_pitch, _start_pitch, part)
		var left := Vector2(angle_difference(_yaw, _reset_yaw), _start_pitch - _pitch)
		_resets = left.length() > 0.001
	_shaking = move_toward(_shaking, 0.0, shake_recovery * delta)
	h_offset = randf_range(-1.0, 1.0) * _shaking * shake_distance
	v_offset = randf_range(-1.0, 1.0) * _shaking * shake_distance
	if not is_instance_valid(target):
		return
	var pivot := target.get_global_transform_interpolated().origin + Vector3.UP * height
	var facing := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var wanted := distance
	if _pitch > 0.0:
		# From below it would go into the body, so it stays `nearest` behind it.
		wanted = maxf(wanted, nearest / cos(_pitch))
	# Out of the head at once, and back in slowly, so that no step shakes the picture.
	var out := _out_of_head(pivot, facing.z)
	wanted = maxf(wanted, out)
	_distance = maxf(lerpf(_distance, wanted, 1.0 - exp(-return_speed * delta)), out)
	_distance = minf(_distance, _free_distance(pivot, facing.z * wanted))
	global_transform = Transform3D(facing, pivot + facing.z * _distance)
	# Only on a change, so that a game can also hide the target itself.
	if _hides_target != (_distance < hide_distance):
		_hides_target = not _hides_target
		target.visible = not _hides_target


## Shakes the picture, 0 to 1. It does not change where the camera is.
func shake(amount: float) -> void:
	_shaking = maxf(_shaking, amount)


## Turns by an angle in radians: right for positive x, down for positive y.
func turn(angle: Vector2) -> void:
	if angle:
		_resets = false
	_yaw = wrapf(_yaw - angle.x, -PI, PI)
	_pitch = clampf(_pitch - angle.y, lowest_pitch, highest_pitch)


## Swings back behind the target, with the tilt and the distance it started with. If the
## player turns it meanwhile, it stops there.
func reset() -> void:
	distance = _start_distance
	if is_instance_valid(target):
		_reset_yaw = target.global_rotation.y
		_resets = true


## Moves it away by some steps, or nearer by less than 0.
func zoom(steps: float) -> void:
	if zoom_step:
		distance = clampf(distance + steps * zoom_step, nearest, farthest)


## How far from `pivot` it is out of the ball around the head, or 0 if that is not in its way.
func _out_of_head(pivot: Vector3, direction: Vector3) -> float:
	var character := target as ThirdPersonCharacter
	if character == null or character.animation == null:
		return 0.0
	var place := target.get_global_transform_interpolated()
	var head := place * character.animation.head_place() - pivot
	var along := head.dot(direction)
	var beside := head.length_squared() - along * along
	if beside > head_space * head_space:
		return 0.0
	return along + sqrt(head_space * head_space - beside)


## How far the camera can go from `pivot` along `way` before it touches a wall.
func _free_distance(pivot: Vector3, way: Vector3) -> float:
	_ball.radius = wall_margin
	_probe.collision_mask = wall_mask
	_probe.transform.origin = pivot
	_probe.motion = way
	if target is CollisionObject3D:
		_probe.exclude = [(target as CollisionObject3D).get_rid()]
	return way.length() * get_world_3d().direct_space_state.cast_motion(_probe)[0]
