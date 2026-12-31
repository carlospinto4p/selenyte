class_name ExperienceBar
extends Control
## The level of a character in a star, and how near the next one is.

const COLOR := Color(1.0, 0.82, 0.3)
const FONT_SIZE := 18

@export var experience: Experience

var _shown := 0.0


func _ready() -> void:
	experience.changed.connect(queue_redraw)


func _process(delta: float) -> void:
	var part := float(experience.points) / experience.step()
	if _shown != part:
		_shown = part if part < _shown else move_toward(_shown, part, delta)
		queue_redraw()


func _draw() -> void:
	var middle := Vector2(size.y / 2.0, size.y / 2.0)
	var bar := Rect2(size.y - 4.0, middle.y - 5.0, size.x - size.y, 10.0)
	_box(bar, Color(1.0, 1.0, 1.0, 0.25))
	if _shown > 0.0:
		_box(Rect2(bar.position, Vector2(maxf(bar.size.x * _shown, 10.0), bar.size.y)), COLOR)
	var star := PackedVector2Array()
	for point in 10:
		var far := size.y * (0.62 if point % 2 == 0 else 0.36)
		star.append(middle + Vector2.UP.rotated(TAU * point / 10.0) * far)
	draw_colored_polygon(star, COLOR)
	var font := ThemeDB.fallback_font
	var base := middle.y + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	draw_string(
		font,
		Vector2(0.0, base),
		str(experience.level),
		HORIZONTAL_ALIGNMENT_CENTER,
		size.y,
		FONT_SIZE,
		Color(0.2, 0.12, 0.05),
	)


func _box(place: Rect2, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(5)
	draw_style_box(box, place)
