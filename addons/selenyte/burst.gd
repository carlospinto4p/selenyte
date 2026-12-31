class_name Burst
extends CPUParticles3D
## A few small bits that fly out once, such as sparks or dust, and are gone.

# Every burst shares them, so that the graphics card prepares them once.
static var _bit := _make_bit()
static var _shrink := _make_shrink()


## Makes one at a place in the world. `parent` is what it is deleted with.
static func at(parent: Node, place: Vector3, color: Color, count := 14, speed := 4.0) -> Burst:
	var burst := Burst.new()
	burst.amount = count
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.color = color
	parent.add_child(burst)
	burst.global_position = place
	burst.reset_physics_interpolation()
	burst.restart()
	return burst


func _init() -> void:
	one_shot = true
	explosiveness = 1.0
	lifetime = 0.5
	direction = Vector3.UP
	spread = 90.0
	gravity = Vector3.DOWN * 6.0
	scale_amount_min = 0.5
	scale_amount_curve = _shrink
	mesh = _bit
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	finished.connect(queue_free)


static func _make_bit() -> Mesh:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.09
	bit.material = paint
	return bit


static func _make_shrink() -> Curve:
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	return shrink
