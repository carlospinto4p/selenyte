class_name BossBar
extends Control
## The health of the boss in the scene, while it fights.

const COLOR := Color(0.9, 0.2, 0.2)

var _boss: Boss
var _shown := 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(_boss) or not _boss.is_inside_tree():
		_boss = null
		for character in get_tree().get_nodes_in_group(ThirdPersonCharacter.GROUP):
			if character is Boss:
				_boss = character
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
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	draw_style_box(box, Rect2(0.0, 0.0, width, size.y))
