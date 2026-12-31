class_name MagicBar
extends Control
## The mana of a `Magic`, next to the picture of its spell. It is faint while there is
## not enough for the spell.

const COLOR := Color(0.35, 0.6, 1.0)

@export var magic: Magic

var _shown := -1.0
var _style := StyleBoxFlat.new()


func _ready() -> void:
	_style.set_corner_radius_all(5)


func _process(_delta: float) -> void:
	if _shown != magic.mana:
		_shown = magic.mana
		queue_redraw()


func _draw() -> void:
	var faint := Color(1.0, 1.0, 1.0, 1.0 if magic.mana >= magic.spell.cost else 0.45)
	draw_texture_rect(magic.spell.picture, Rect2(0.0, 0.0, size.y, size.y), false, faint)
	var bar := Rect2(size.y + 6.0, size.y / 2.0 - 5.0, size.x - size.y - 6.0, 10.0)
	_box(bar, Color(1.0, 1.0, 1.0, 0.25))
	bar.size.x *= magic.mana / magic.maximum
	if bar.size.x >= 1.0:
		_box(bar, COLOR * faint)


func _box(place: Rect2, color: Color) -> void:
	_style.bg_color = color
	draw_style_box(_style, place)
