class_name Boss
extends Enemy
## A large enemy that also leaps at its target and throws a spell.
##
## A ring on the ground shows where it will land. It needs a weapon with a dive, and a
## `Magic` node for the spell. With half its health left, it does both more often and
## throws three at once.

enum Phase {
	FIGHT,
	WARN,
	LEAP,
}

const BOSSES := &"bosses"
## From the ring to the leap.
const WARN_TIME := 0.7

@export_range(1.0, 60.0, 0.5, "suffix:s") var leap_pause := 6.0
@export_range(0.0, 30.0, 0.5, "suffix:m") var leap_nearest := 3.5
@export_range(0.0, 30.0, 0.5, "suffix:m") var leap_farthest := 11.0
@export_range(0.5, 60.0, 0.5, "suffix:s") var cast_pause := 3.5
@export_range(0.0, 30.0, 0.5, "suffix:m") var cast_nearest := 4.0

var _phase := Phase.FIGHT
var _phase_time := 0.0
var _leap_wait := 0.0
var _cast_wait := 0.0
var _spot := Vector3.ZERO
var _leap_speed := 0.0
var _ring := MeshInstance3D.new()


func _ready() -> void:
	super()
	add_to_group(BOSSES)
	var shape := TorusMesh.new()
	shape.outer_radius = inventory.held.dive_reach
	shape.inner_radius = shape.outer_radius - 0.15
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.25, 0.1)
	shape.material = paint
	_ring.mesh = shape
	_ring.scale.y = 0.2
	_ring.top_level = true
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring.hide()
	add_child(_ring)
	_start_again()
	health.died.connect(_ring.hide)


func _physics_process(delta: float) -> void:
	var pace := 1.8 if is_angry() else 1.0
	_leap_wait -= delta * pace
	_cast_wait -= delta * pace
	_phase_time += delta
	super(delta)


func revive() -> void:
	super()
	_start_again()


func is_angry() -> bool:
	return health.current * 2 <= health.maximum


func _start_again() -> void:
	_phase = Phase.FIGHT
	_leap_wait = leap_pause * 0.5
	_cast_wait = cast_pause * 0.5
	_ring.hide()


func _think() -> void:
	match _phase:
		Phase.FIGHT:
			super()
			_choose()
		Phase.WARN:
			_way = Vector3.ZERO
			if _phase_time >= WARN_TIME:
				_go(Phase.LEAP)
		Phase.LEAP:
			_leap()


func _choose() -> void:
	if _target == null or attack.is_busy() or magic.is_busy() or not is_on_floor():
		return
	var distance := _flat(_target.global_position - global_position).length()
	if not _sees(_target):
		return
	if _leap_wait <= 0.0 and distance > leap_nearest and distance < leap_farthest:
		_leap_wait = leap_pause
		_spot = _target.global_position
		_spot.y = global_position.y
		_ring.global_position = _spot + Vector3.UP * 0.04
		_ring.show()
		face(_spot - global_position)
		_way = Vector3.ZERO
		_go(Phase.WARN)
	elif _cast_wait <= 0.0 and distance > cast_nearest:
		_cast_wait = cast_pause
		_way = Vector3.ZERO
		magic.cast(3 if is_angry() else 1)


## It jumps to the ring, and strikes from the top of the jump.
func _leap() -> void:
	var way := _flat(_spot - global_position)
	_way = way.normalized() if way.length() > 0.2 else Vector3.ZERO
	# As fast as it needs to be there when it comes down.
	_leap_speed = way.length() / maxf(_leap_time() - _phase_time, 0.1)
	if not is_on_floor():
		if velocity.y < 1.0 and not attack.is_busy():
			attack.start()
	elif _phase_time > 0.2:
		_ring.hide()
		_way = Vector3.ZERO
		_go(Phase.FIGHT)


func _go(phase: Phase) -> void:
	_phase = phase
	_phase_time = 0.0


## Up, the pause of the dive, and down.
func _leap_time() -> float:
	var up := sqrt(2.0 * jump_height / get_gravity().length())
	return up + Attack.DIVE_PAUSE + jump_height / Attack.DIVE_SPEED


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


func _speed() -> float:
	return _leap_speed if _phase == Phase.LEAP else super()


func _wants_to_jump() -> bool:
	return _phase == Phase.LEAP and _phase_time < 0.1
