class_name ThirdPersonCharacter
extends CharacterBody3D
## A character that walks, runs, jumps, climbs slopes and can fight.
##
## It moves relative to the active camera and turns to face where it goes. Its
## front is -Z, and its `Model` node is turned around, because a model that faces
## Blender's front view arrives facing +Z. The steepest slope it climbs is
## `floor_max_angle`.
##
## The player moves it. A script that extends it can decide for itself instead, in
## the methods from `_wanted_direction` on, as `Enemy` does.

signal jumped
## After a fall, or a jump. Not after a small step down.
signal landed
signal rolled

## The slowest fall that counts as a landing, in m/s.
const LANDING_SPEED := 1.5
## Every character is in this group, so that they can find each other.
const GROUP := &"characters"
## How long a hit takes the controls away.
const STUN_TIME := 0.25

@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m/s") var walk_speed := 3.0
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m/s") var run_speed := 6.0
@export_range(0.0, 10.0, 0.1, "or_greater", "suffix:m") var jump_height := 1.2
## How fast it reaches its speed, and how fast it stops.
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:m/s²") var acceleration := 30.0
@export_range(0.0, 1440.0, 1.0, "radians_as_degrees") var turn_speed := deg_to_rad(720.0)
@export_group("Combat")
## Whether the player's attack button does something.
@export var can_attack := false
## Whether the roll button does something. Nothing hits it while it rolls.
@export var can_roll := false
@export_range(0.0, 30.0, 0.1, "or_greater", "suffix:m/s") var roll_speed := 7.5
@export_range(0.1, 3.0, 0.05, "suffix:s") var roll_time := 0.6
## From the end of a roll to the next one.
@export_range(0.0, 5.0, 0.05, "suffix:s") var roll_pause := 0.25
## Characters of the same team do not hit each other.
@export var team := &"players"

var _stunned := 0.0
var _roll_left := 0.0
var _roll_wait := 0.0
var _roll_way := Vector3.ZERO

@onready var health: Health = $Health
@onready var attack: Attack = $Attack
## Null for a character that has no such node.
@onready var inventory: Inventory = get_node_or_null("Inventory")
@onready var experience: Experience = get_node_or_null("Experience")
@onready var _layer := collision_layer


func _ready() -> void:
	DefaultInput.add_missing()
	add_to_group(GROUP)
	add_to_group(SaveGame.GROUP)
	health.died.connect(_fall_down)


func _physics_process(delta: float) -> void:
	_stunned = maxf(_stunned - delta, 0.0)
	var free := _stunned == 0.0 and not health.is_dead()
	var direction := _wanted_direction() if free else Vector3.ZERO
	var speed := run_speed if _wants_to_run() else walk_speed
	_roll_left = maxf(_roll_left - delta, 0.0)
	_roll_wait = maxf(_roll_wait - delta, 0.0)
	if free and _wants_to_roll() and _roll_wait == 0.0 and is_on_floor():
		_roll(direction)
	if is_rolling():
		free = false
		direction = _roll_way
		speed = roll_speed
	if free and _wants_to_attack():
		attack.start()
	var ground := Vector3(velocity.x, 0.0, velocity.z)
	var change := INF if is_rolling() else acceleration * delta
	ground = ground.move_toward(direction * speed, change)
	velocity.x = ground.x
	velocity.z = ground.z

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif free and _wants_to_jump():
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)
		jumped.emit()

	if direction and not attack.is_busy():
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)
	var falling := not is_on_floor() and velocity.y < -LANDING_SPEED
	move_and_slide()
	if falling and is_on_floor():
		landed.emit()


## The living characters of other teams.
func opponents() -> Array[ThirdPersonCharacter]:
	var found: Array[ThirdPersonCharacter] = []
	for other: ThirdPersonCharacter in get_tree().get_nodes_in_group(GROUP):
		if other.team != team and not other.health.is_dead():
			found.append(other)
	return found


func is_rolling() -> bool:
	return _roll_left > 0.0


## Turns to a direction at once.
func face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z):
		rotation.y = atan2(-direction.x, -direction.z)


## Loses health and is thrown back. Says whether the hit counted.
func be_hit(damage: int, push: Vector3) -> bool:
	if not health.take(damage):
		return false
	attack.cancel()
	_stunned = STUN_TIME
	_roll_left = 0.0
	velocity += push
	return true


## Stands up again, with all its health.
func revive() -> void:
	health.refill()
	attack.cancel()
	_stunned = 0.0
	_roll_left = 0.0
	collision_layer = _layer


func save_state() -> Dictionary:
	var state := { "place": global_transform, "health": health.current }
	if experience:
		state["experience"] = experience.save_state()
	return state


func load_state(state: Dictionary) -> void:
	# First, since it can raise the most health it can have.
	if experience:
		experience.load_state(state.get("experience", { }))
	revive()
	global_transform = state.place
	velocity = Vector3.ZERO
	health.put(state.health)
	if health.is_dead():
		_fall_down()
	reset_physics_interpolation()


## Rolls where the player steers, or else ahead.
func _roll(direction: Vector3) -> void:
	_roll_way = direction.normalized() if direction else -global_basis.z
	_roll_left = roll_time
	_roll_wait = roll_time + roll_pause
	attack.cancel()
	face(_roll_way)
	health.protect(roll_time)
	rolled.emit()


## On the ground, it is in nobody's way.
func _fall_down() -> void:
	collision_layer = 0


## Where the player steers, on the ground plane. Its length is 0 to 1.
func _wanted_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_basis.get_euler().y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


func _wants_to_run() -> bool:
	return Input.is_action_pressed("run")


func _wants_to_jump() -> bool:
	return Input.is_action_just_pressed("jump")


func _wants_to_attack() -> bool:
	return can_attack and Input.is_action_just_pressed("attack")


func _wants_to_roll() -> bool:
	return can_roll and Input.is_action_just_pressed("roll")
