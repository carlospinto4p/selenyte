class_name DefaultInput
## The controls the shared parts read, with a default key and gamepad input.
##
## They are added when the game starts, so a game needs no setup. An action the
## game defines in its own input map is left as the game defined it.

const DEADZONE := 0.2


static func add_missing() -> void:
	_add("move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("move_back", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("run", [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_SHOULDER)])
	_add("jump", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_add("attack", [_mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_X)])
	_add("roll", [_mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_B)])
	_add("magic", [_key(KEY_E), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("items", [_key(KEY_TAB), _button(JOY_BUTTON_Y)])
	_add("save", [_key(KEY_F), _button(JOY_BUTTON_DPAD_LEFT)])
	_add("menu", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_add("restart", [_key(KEY_R)])
	# The mouse also turns the camera. `FollowCamera` reads it directly.
	_add("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_add("look_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add("look_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add("zoom_in", [_mouse(MOUSE_BUTTON_WHEEL_UP), _button(JOY_BUTTON_DPAD_UP)])
	_add("zoom_out", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _button(JOY_BUTTON_DPAD_DOWN)])
	_add("reset_camera", [_key(KEY_C), _button(JOY_BUTTON_RIGHT_STICK)])
	_add_to_menus("ui_accept", [_button(JOY_BUTTON_A)])
	_add_to_menus("ui_cancel", [_button(JOY_BUTTON_B)])
	_add_to_menus("ui_up", [_button(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add_to_menus("ui_down", [_button(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add_to_menus("ui_left", [_button(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add_to_menus("ui_right", [_button(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])


static func _add(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	_add_events(action, events)


## Godot's own menu actions exist already, and some have no gamepad input.
static func _add_to_menus(action: StringName, events: Array[InputEvent]) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			return
	_add_events(action, events)


static func _add_events(action: StringName, events: Array[InputEvent]) -> void:
	for event in events:
		event.device = -1 # Any keyboard or gamepad.
		InputMap.action_add_event(action, event)


## The key by its place on the keyboard, so WASD keeps its shape on any layout.
static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


static func _mouse(index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	return event


static func _button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	return event


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
