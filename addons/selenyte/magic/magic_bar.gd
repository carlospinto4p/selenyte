class_name MagicBar
extends Control
## The charges of a `Magic`, as pictures of its spell. One that is on its way back
## fills from below.

@export var magic: Magic
@export_range(4.0, 200.0, 1.0, "suffix:px") var gap := 34.0

var _shown := -1.0


func _process(_delta: float) -> void:
	if _shown != magic.charges:
		_shown = magic.charges
		queue_redraw()


func _draw() -> void:
	var picture := magic.spell.picture
	for index in magic.maximum:
		var place := Rect2(index * gap, 0.0, size.y, size.y)
		draw_texture_rect(picture, place, false, Color(1.0, 1.0, 1.0, 0.25))
		var part := clampf(magic.charges - index, 0.0, 1.0)
		if part > 0.0:
			var all := picture.get_size()
			var bright := Color.WHITE if part == 1.0 else Color(1.0, 1.0, 1.0, 0.55)
			draw_texture_rect_region(
				picture,
				Rect2(place.position.x, size.y * (1.0 - part), size.y, size.y * part),
				Rect2(0.0, all.y * (1.0 - part), all.x, all.y * part),
				bright,
			)
