extends PlayTest
## The menu and the sounds:
##   godot --headless --fixed-fps 60 --path . --script res://tests/menu.gd
## In a window, with `run_in_window.sh`, it also checks the mouse and saves pictures.

const DEMO := "res://demo/main.tscn"


func test_pauses_and_resumes() -> void:
	var game := await open_scene(DEMO)
	var menu: GameMenu = game.get_node("Menu")
	var character: ThirdPersonCharacter = game.get_node("Character")
	var restart: Button = menu.get_node("%Restart")
	check(paused and menu.visible, "the game waits behind its menu")
	check(not restart.visible, "with nothing to restart yet")
	await _picture("menu")
	var camera: FollowCamera = game.get_node("Camera")
	check(camera.global_position.z > character.position.z + 3.0, "the camera is behind")
	if DisplayServer.get_name() == "headless":
		await tap_key(KEY_ENTER)
	else:
		await _click_on(menu.get_node("%Play"))
	check(not paused and not menu.visible, "Play starts it")
	_check_mouse(Input.MOUSE_MODE_CAPTURED)

	press_key(KEY_W, true)
	await ticks(30)
	await tap_key(KEY_ESCAPE)
	check(paused and menu.visible and restart.visible, "Escape opens the menu")
	_check_mouse(Input.MOUSE_MODE_VISIBLE)
	var place := character.position
	var time: float = game.time_left
	await ticks(30)
	check(character.position == place and game.time_left == time, "and everything stops")
	await _picture("paused")
	await tap_key(KEY_ESCAPE)
	await ticks(10)
	press_key(KEY_W, false)
	check(character.position != place, "Escape again goes on")

	press_button(JOY_BUTTON_START, true)
	press_button(JOY_BUTTON_START, false)
	await ticks(2)
	check(menu.visible, "Start on the gamepad opens it too")
	for button: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		press_button(button, true)
		await ticks(1)
		press_button(button, false)
		await ticks(1)
	await ticks(5)
	check(not menu.visible and game.state == game.State.READY, "Restart starts again")
	await close_scene(game)
	check(not paused, "a closed game leaves nothing paused")


func test_waits_while_another_screen_is_open() -> void:
	var game := await open_scene(DEMO)
	var menu: GameMenu = game.get_node("Menu")
	await tap_key(KEY_ENTER)
	await ticks(3)
	var restarts := [0]
	menu.restarted.connect(
		func() -> void:
			restarts[0] += 1,
	)
	# As a screen of the game does, that knows nothing of the menu.
	GamePause.start(self)
	await tap_key(KEY_ESCAPE)
	check(not menu.visible, "Escape does not open the menu over it")
	menu.hide()
	await tap_key(KEY_R)
	check(restarts[0] == 0 and paused, "and R does not restart under it")
	GamePause.stop(self)
	await ticks(3)
	await tap_key(KEY_ESCAPE)
	check(menu.visible, "then Escape opens it again")
	restarts[0] = 0
	await tap_key(KEY_R)
	check(restarts[0] == 1 and not menu.visible, "and R restarts, from the menu too")
	await close_scene(game)


func test_the_controls_have_a_page() -> void:
	var game := await open_scene(DEMO)
	var menu: GameMenu = game.get_node("Menu")
	var choices: Control = menu.get_node("%Choices")
	var page: Control = menu.get_node("%ControlsPage")
	check(choices.visible and not page.visible, "the menu starts with its choices")
	menu.get_node("%ShowControls").grab_focus()
	await tap_key(KEY_ENTER)
	check(page.visible and not choices.visible, "Controls shows them")
	await ticks(1)
	var parts: Control = menu.get_node("Middle/Parts")
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	check(parts.size.x <= width and parts.size.y <= height, "it fits the screen: %s" % parts.size)
	await _picture("controls")
	await tap_key(KEY_ENTER)
	check(choices.visible and not page.visible, "Back goes back")
	check(menu.get_node("%ShowControls").has_focus(), "to where the player was")
	await tap_key(KEY_ENTER)
	await tap_key(KEY_ESCAPE)
	check(choices.visible and menu.visible and paused, "and so does Escape, without playing")
	await tap_key(KEY_ENTER)
	await tap_key(KEY_R)
	await tap_key(KEY_ESCAPE)
	check(menu.visible and choices.visible, "the next time, the choices are there again")
	await close_scene(game)


func test_keeps_the_volume() -> void:
	var game := await open_scene(DEMO)
	var volume: HSlider = game.get_node("Menu/%Volume")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.8), "the volume it starts with")
	volume.grab_focus()
	for press in 3:
		await tap_key(KEY_LEFT)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "the left key lowers it")
	await close_scene(game)
	AudioServer.set_bus_volume_linear(0, 1.0)
	game = await open_scene(DEMO)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "it is still there later")
	game.get_node("Menu/%Volume").value = 0.8
	await close_scene(game)


func test_a_game_keeps_its_own_settings() -> void:
	check(GameMenu.kept_setting("own", "first") == "first", "a setting starts with its first value")
	GameMenu.keep_setting("own", "second")
	GameMenu.keep_setting("other", true)
	check(GameMenu.kept_setting("own", "first") == "second", "and is still there after another")
	check(GameMenu.kept_setting("own", 0) == 0, "but not as another type")


func test_a_foreign_settings_file_runs_nothing() -> void:
	var script := "user://test_foreign_%d.gd" % OS.get_process_id()
	_write(script, "extends RefCounted\nfunc _init() -> void:\n\tEngine.set_meta(&\"ran\", true)\n")
	var object := 'Object(RefCounted,"script":Resource("%s"))' % script
	_write(GameMenu.settings_path, "[sound]\n\nvolume=%s\n" % object)
	var game := await open_scene(DEMO)
	check(not Engine.has_meta(&"ran"), "a script in it does not run")
	Engine.remove_meta(&"ran")
	await close_scene(game)
	DirAccess.remove_absolute(script)

	_write(GameMenu.settings_path, '{ "volume": "loud", "hard": 7 }')
	game = await open_scene(DEMO)
	var volume: HSlider = game.get_node("Menu/%Volume")
	check(is_equal_approx(volume.value, 0.8), "words are no volume")
	check(not Difficulty.is_hard, "and a number is no difficulty")
	volume.value = 0.3
	game.get_node("Menu/%Hard").button_pressed = true
	await close_scene(game)
	game = await open_scene(DEMO)
	check(is_equal_approx(game.get_node("Menu/%Volume").value, 0.3), "a new choice is kept")
	check(Difficulty.is_hard, "and the other one too")
	game.get_node("Menu/%Easy").button_pressed = true
	game.get_node("Menu/%Volume").value = 0.8
	await close_scene(game)


func test_shows_the_controls_the_game_has() -> void:
	var jump := InputMap.action_get_events("jump")
	InputMap.action_erase_events("jump")
	var other := InputEventKey.new()
	other.physical_keycode = KEY_J
	InputMap.action_add_event("jump", other)
	InputMap.add_action("wave")
	other = InputEventKey.new()
	other.keycode = KEY_F
	InputMap.action_add_event("wave", other)

	var menu: GameMenu = load("res://addons/selenyte/menu/game_menu.tscn").instantiate()
	menu.can_restart = false
	menu.more_controls = { "Wave": &"wave" }
	root.add_child(menu)
	var rows := { }
	var parts := menu.get_node("%Controls").get_children()
	for index in range(0, parts.size(), 3):
		rows[parts[index].text] = [_names(parts[index + 1]), _names(parts[index + 2])]
	check(rows["Move"] == [["W", "A", "S", "D"], ["L"]], "the keys to move: %s" % [rows["Move"]])
	check(rows["Look"] == [[""], ["R"]], "the mouse and a stick look: %s" % [rows["Look"]])
	check(rows["Zoom"] == [[""], ["↑", "↓"]], "one wheel for both ways: %s" % [rows["Zoom"]])
	check(rows["Reset camera"] == [["C"], ["R3"]], "its reset: %s" % [rows["Reset camera"]])
	check(rows["Jump"] == [["J"], []], "a changed control: %s" % [rows["Jump"]])
	check(rows["Wave"] == [["F"], []], "a control of the game: %s" % [rows["Wave"]])
	check(not rows.has("Restart"), "no Restart in a game without it")
	await tap_key(KEY_R)
	check(menu.visible, "and R does nothing")
	await close_scene(menu)
	InputMap.erase_action("wave")
	InputMap.action_erase_events("jump")
	for event in jump:
		InputMap.action_add_event("jump", event)


func test_the_character_sounds() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	var sounds := character.get_node("Sounds")
	var step: AudioStreamPlayer3D = sounds.get_node("Step")
	check(not step.playing and not sounds.get_node("Land").playing, "it starts silent")
	press_key(KEY_W, true)
	check(await hears(step, 40), "a step sounds")
	press_key(KEY_W, false)
	await ticks(20)
	step.stop() # Sounds take real time, and the test is faster: the last one may go on.
	await tap_key(KEY_SPACE)
	check(not character.is_on_floor(), "it jumps")
	for sound: AudioStreamPlayer3D in sounds.get_children():
		check(not sound.playing, "a jump is silent, without %s" % sound.name)
	check(not sounds.get_node("Land").playing, "and it has not landed")
	check(await hears(sounds.get_node("Land"), 65), "a landing sounds")
	await close_scene(main)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _names(row: Node) -> Array:
	return row.get_children().map(
		func(picture: ControlPicture) -> String:
			return picture.text,
	)


func _click_on(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * button.get_global_rect().get_center()
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	for pressed: bool in [true, false]:
		event = event.duplicate()
		event.pressed = pressed
		Input.parse_input_event(event)
		await ticks(1)


## Without a window there is no mouse to capture.
func _check_mouse(mode: Input.MouseMode) -> void:
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == mode, "the mouse mode is %d, not %d" % [mode, Input.mouse_mode])


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)
