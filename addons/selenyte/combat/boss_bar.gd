class_name BossBar
extends Control
## The health of the boss in the scene, while it fights.

const COLOR := Color(0.9, 0.2, 0.2)

var _boss: Boss
var _shown := 1.0
var _style := StyleBoxFlat.new()


func _ready() -> void:
	_style.set_corner_radius_all(6)


func _process(delta: float) -> void:
	_boss = get_tree().get_first_node_in_group(Boss.BOSSES)
	visible = _boss != null and _boss.is_fighting()
	if visible:
		var part := float(_boss.health.current) / _boss.health.maximum
		_shown = maxf(part, _shown - 0.5 * delta) if _shown > part else part
		queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var part := float(_boss.health.current) / _boss.health.maximum
	_box(size.x, Color(0.0, 0.0, 0.0, 0.5))
	# What a blow takes away is white for a moment.
	_box(size.x * _shown, Color(1.0, 1.0, 1.0, 0.8))
	_box(size.x * part, COLOR)


func _box(width: float, color: Color) -> void:
	if width < 1.0:
		return
	_style.bg_color = color
	draw_style_box(_style, Rect2(0.0, 0.0, width, size.y))
