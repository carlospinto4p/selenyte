class_name ControlPicture
extends Control
## A small drawing of a key, the mouse, a stick or a gamepad button.

enum Shape {
	KEY,
	MOUSE,
	MOUSE_LEFT,
	MOUSE_RIGHT,
	MOUSE_WHEEL,
	STICK,
	BUTTON,
}

const SIDE := 40.0
const FONT_SIZE := 18
const LINE := Color(1.0, 1.0, 1.0, 0.85)
const FILL := Color(1.0, 1.0, 1.0, 0.14)
const BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_UP: "↑",
	JOY_BUTTON_DPAD_DOWN: "↓",
	JOY_BUTTON_DPAD_LEFT: "←",
	JOY_BUTTON_DPAD_RIGHT: "→",
}

var shape: Shape
var text: String


func _init(new_shape: Shape, new_text := "") -> void:
	shape = new_shape
	text = new_text
	var width := ThemeDB.fallback_font.get_string_size(text, 0, -1, FONT_SIZE).x + 20.0
	custom_minimum_size = Vector2(maxf(SIDE, width), SIDE)
	size_flags_vertical = SIZE_SHRINK_CENTER


## The picture of what an input action listens to.
static func of(event: InputEvent) -> ControlPicture:
	if event is InputEventKey:
		var code: Key = event.keycode
		if event.physical_keycode:
			code = event.physical_keycode
			# The letter printed on that key. Without a window there is no keyboard to ask.
			if DisplayServer.get_name() != "headless":
				code = DisplayServer.keyboard_get_keycode_from_physical(code)
		return ControlPicture.new(Shape.KEY, OS.get_keycode_string(code))
	if event is InputEventJoypadButton:
		var index: int = event.button_index
		return ControlPicture.new(Shape.BUTTON, BUTTONS.get(index, str(index)))
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				return ControlPicture.new(Shape.STICK, "L")
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				return ControlPicture.new(Shape.STICK, "R")
			JOY_AXIS_TRIGGER_LEFT:
				return ControlPicture.new(Shape.BUTTON, "LT")
			_:
				return ControlPicture.new(Shape.BUTTON, "RT")
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			return ControlPicture.new(Shape.MOUSE_LEFT)
		if event.button_index == MOUSE_BUTTON_RIGHT:
			return ControlPicture.new(Shape.MOUSE_RIGHT)
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return ControlPicture.new(Shape.MOUSE_WHEEL)
	return ControlPicture.new(Shape.MOUSE)


func _draw() -> void:
	var middle := size / 2.0
	match shape:
		Shape.KEY:
			_box(Rect2(Vector2.ZERO, size), 7)
		Shape.BUTTON:
			_box(Rect2(Vector2.ZERO, size), int(SIDE / 2.0))
		Shape.STICK:
			draw_arc(middle, SIDE / 2.0 - 1.0, 0.0, TAU, 48, LINE, 2.0, true)
			draw_circle(middle, SIDE / 2.0 - 7.0, FILL, true, -1.0, true)
		Shape.MOUSE, Shape.MOUSE_LEFT, Shape.MOUSE_RIGHT, Shape.MOUSE_WHEEL:
			var body := Rect2(middle.x - 13.0, 0.0, 26.0, SIDE)
			_box(body, 13)
			if shape == Shape.MOUSE:
				draw_line(Vector2(middle.x, 8.0), Vector2(middle.x, 15.0), LINE, 3.0)
			elif shape == Shape.MOUSE_WHEEL:
				_draw_wheel(middle.x)
			else:
				_fill_mouse_button(body, shape == Shape.MOUSE_LEFT)
	var font := ThemeDB.fallback_font
	var base := middle.y + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	draw_string(font, Vector2(0.0, base), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE)


## The wheel, with an arrow each way.
func _draw_wheel(x: float) -> void:
	draw_line(Vector2(x, 13.0), Vector2(x, 21.0), LINE, 4.0)
	for way: float in [-1.0, 1.0]:
		var tip := Vector2(x, 17.0 + way * 12.0)
		var back := Vector2(0.0, -way * 5.0)
		draw_colored_polygon([tip, tip + back + Vector2(5, 0), tip + back - Vector2(5, 0)], LINE)


func _fill_mouse_button(body: Rect2, left: bool) -> void:
	var button := StyleBoxFlat.new()
	button.bg_color = LINE
	var place := Rect2(body.position, Vector2(body.size.x / 2.0, 17.0))
	if left:
		button.corner_radius_top_left = 13
	else:
		button.corner_radius_top_right = 13
		place.position.x += place.size.x
	draw_style_box(button, place)


func _box(place: Rect2, corner: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = FILL
	box.border_color = LINE
	box.set_border_width_all(2)
	box.set_corner_radius_all(corner)
	draw_style_box(box, place)
