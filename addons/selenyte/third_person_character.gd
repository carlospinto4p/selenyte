class_name ThirdPersonCharacter
extends CharacterBody3D
## A character that walks, runs, jumps, climbs slopes and can fight.
##
## It moves relative to the active camera and turns to face where it goes. In the air
## it keeps the speed it left the ground with, a walk or a run, and can only steer. Its
## front is -Z, and its `Model` node is turned around, because a model that faces
## Blender's front view arrives facing +Z. The steepest slope it climbs is
## `floor_max_angle`.
##
## The player moves it. A script that extends it can decide for itself instead, in
## the methods from `_wanted_direction` on, as `Enemy` does.

## It leaves the ground by a jump. Not when it walks off an edge. Nothing in Selenyte
## uses it: it is for the game, such as for a sound.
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
## How fast it slides off the head of another one.
const SLIDE_SPEED := 4.0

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
## A hit takes its health, but does not stop it or throw it back.
@export var is_steady := false
## Characters of the same team do not hit each other.
@export var team := &"players"

## Whose head it is on. It slides off: nobody can stand there.
var below: ThirdPersonCharacter

var _stunned := 0.0
var _runs := false
var _roll_left := 0.0
var _roll_wait := 0.0
var _roll_way := Vector3.ZERO

@onready var health: Health = $Health
@onready var attack: Attack = $Attack
## Null for a character that has no such node.
@onready var inventory: Inventory = get_node_or_null("Inventory")
@onready var experience: Experience = get_node_or_null("Experience")
@onready var magic: Magic = get_node_or_null("Magic")
@onready var animation: CharacterAnimation = get_node_or_null("Animation")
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
	if is_on_floor():
		_runs = _wants_to_run()
	var speed := _speed()
	_roll_left = maxf(_roll_left - delta, 0.0)
	_roll_wait = maxf(_roll_wait - delta, 0.0)
	if free and _wants_to_roll() and _roll_wait == 0.0 and is_on_floor():
		_roll(direction)
	if is_rolling():
		free = false
		direction = _roll_way
		speed = roll_speed
	if below:
		direction = _off_a_head() + direction * 0.5
		speed = SLIDE_SPEED
	var casts := magic != null and magic.is_busy()
	if free and not casts and _wants_to_attack():
		attack.start()
	if free and magic and not attack.is_busy() and _wants_to_cast():
		magic.cast()
	var ground := Vector3(velocity.x, 0.0, velocity.z)
	var change := INF if is_rolling() or below else acceleration * delta
	ground = ground.move_toward(direction * speed, change)
	velocity.x = ground.x
	velocity.z = ground.z

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif free and _wants_to_jump():
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)
		jumped.emit()

	if direction and not below and not attack.is_busy() and not casts:
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)
	var falling := not is_on_floor() and velocity.y < -LANDING_SPEED
	move_and_slide()
	below = _find_below()
	if falling and is_on_floor():
		landed.emit()


## The living characters of other teams.
func opponents() -> Array[ThirdPersonCharacter]:
	var found: Array[ThirdPersonCharacter] = []
	for other: ThirdPersonCharacter in get_tree().get_nodes_in_group(GROUP):
		if other.team != team and not other.health.is_dead():
			found.append(other)
	return found


## The middle of its body, to aim at.
func middle() -> Vector3:
	return global_position + Vector3.UP * ($Shape as Node3D).position.y


## Where it aims a spell that starts at a place: the player, level with the ground
## and where the camera looks.
func aim_from(_place: Vector3) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var way := -camera.global_basis.z if camera else -global_basis.z
	return Vector3(way.x, 0.0, way.z).normalized()


## `Difficulty` calls it on everyone. It changes only enemies.
func apply_difficulty() -> void:
	pass


func is_rolling() -> bool:
	return _roll_left > 0.0


## Turns to a direction at once.
func face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z):
		rotation.y = atan2(-direction.x, -direction.z)


## Puts it in a place at once, standing still.
func put_at(place: Transform3D) -> void:
	global_transform = place
	velocity = Vector3.ZERO
	# Or it would be seen sliding there from where it was.
	reset_physics_interpolation()


## Loses health and is thrown back. Says whether the hit counted.
func be_hit(damage: int, push: Vector3) -> bool:
	if not health.take(damage):
		return false
	if is_steady:
		return true
	attack.cancel()
	if magic:
		magic.cancel()
	_stunned = STUN_TIME
	_roll_left = 0.0
	velocity += push
	return true


## Stands up again, with all its health.
func revive() -> void:
	health.refill()
	attack.cancel()
	if magic:
		magic.refill()
	_stunned = 0.0
	below = null
	_roll_left = 0.0
	collision_layer = _layer


func save_state() -> Dictionary:
	var state := {
		"place": global_transform,
		"health": health.current,
		"most_health": health.maximum,
	}
	if experience:
		state["experience"] = experience.save_state()
	return state


func load_state(state: Dictionary) -> void:
	# First, since it can raise the most health it can have.
	if experience:
		experience.load_state(SaveGame.value(state, "experience", { }))
	revive()
	get_tree().call_group(Fireball.GROUP, "queue_free")
	put_at(SaveGame.value(state, "place", global_transform))
	# The same part of its health, since the difficulty can have changed how much it has.
	var most := maxi(SaveGame.value(state, "most_health", health.maximum), 1)
	var had: int = SaveGame.value(state, "health", most)
	health.put(ceili(float(had) * health.maximum / most))
	if health.is_dead():
		_fall_down()


## Rolls where the player steers, or else ahead.
func _roll(direction: Vector3) -> void:
	_roll_way = direction.normalized() if direction else -global_basis.z
	_roll_left = roll_time
	_roll_wait = roll_time + roll_pause
	attack.cancel()
	if magic:
		magic.cancel()
	face(_roll_way)
	health.protect(roll_time)
	rolled.emit()


## The one whose head it is on, until the two are apart.
func _find_below() -> ThirdPersonCharacter:
	for index in get_slide_collision_count():
		var touched := get_slide_collision(index)
		var other := touched.get_collider() as ThirdPersonCharacter
		if other and touched.get_normal().y > 0.5:
			return other
	if is_instance_valid(below) and below.collision_layer:
		var way := global_position - below.global_position
		if way.y > 0.5 and Vector2(way.x, way.z).length() < _radius() + below._radius():
			return below
	return null


func _off_a_head() -> Vector3:
	var way := global_position - below.global_position
	way.y = 0.0
	return way.normalized() if way.length() > 0.01 else global_basis.x


func _radius() -> float:
	return (($Shape as CollisionShape3D).shape as CapsuleShape3D).radius


## On the ground, it is in nobody's way.
func _fall_down() -> void:
	collision_layer = 0


## Where the player steers, on the ground plane. Its length is 0 to 1.
func _wanted_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_basis.get_euler().y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


## How fast it goes now, when it does not roll.
func _speed() -> float:
	return run_speed if _runs else walk_speed


func _wants_to_run() -> bool:
	return Input.is_action_pressed("run")


func _wants_to_jump() -> bool:
	return Input.is_action_just_pressed("jump")


func _wants_to_attack() -> bool:
	return can_attack and Input.is_action_just_pressed("attack")


func _wants_to_roll() -> bool:
	return can_roll and Input.is_action_just_pressed("roll")


func _wants_to_cast() -> bool:
	return Input.is_action_just_pressed("magic")
