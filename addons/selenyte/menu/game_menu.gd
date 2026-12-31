class_name GameMenu
extends CanvasLayer
## The menu of a game: it pauses the game, and has the volume, a page with the controls
## and, if the game has it, a choice between easy and hard.
##
## Escape, or Start on a gamepad, opens and closes it. The mouse is free while it
## is open, and turns the camera while it is not. A game puts everything back in
## place on `restarted`, and calls `show_end` when it is won or lost.
##
## While another screen has paused the game, it ignores its keys.

signal restarted
## The player wants to start from the very beginning. Without `can_start_new`, New game
## sends `restarted` instead.
signal new_game_chosen
## The player wants the saved game back.
signal continued

## Where the volume and the difficulty are kept. `PlayTest` changes it, to leave the
## player's alone.
static var settings_path := "user://settings.json"

@export var open_at_start := true
## Whether there is a Restart button, and R does the same.
@export var can_restart := true
## Whether New game is also there while the player plays and when the game is lost, for
## a game where Restart does not go back to the very beginning.
@export var can_start_new := false
## Whether it offers the saved game, when there is one: at the start, and when the
## game is lost.
@export var can_continue := false
## Whether the player can choose between easy and hard. See `Difficulty`.
@export var has_difficulty := false
## The screen that the Items button opens. Without one there is no such button.
@export var items_screen: InventoryScreen
## The game's own input actions to show with the controls: what the player reads,
## and the name of the action.
@export var more_controls: Dictionary[String, StringName] = { }

var _started := false
var _ended := false
# Whether the first button brings the saved game back.
var _continues := false

@onready var _title: Label = %Title
@onready var _play: Button = %Play
@onready var _items: Button = %Items
@onready var _restart: Button = %Restart
@onready var _new: Button = %New
@onready var _volume: HSlider = %Volume
@onready var _choices: Control = %Choices
@onready var _show_controls: Button = %ShowControls
@onready var _controls_page: Control = %ControlsPage
@onready var _controls: GridContainer = %Controls
@onready var _back: Button = %Back
@onready var _click: AudioStreamPlayer = $Click


func _ready() -> void:
	DefaultInput.add_missing()
	_list_controls()
	_volume.value = _saved_volume()
	_set_volume(_volume.value)
	_volume.value_changed.connect(_change_volume)
	_set_up_difficulty()
	_play.pressed.connect(_choose_play)
	_items.pressed.connect(_open_items)
	_restart.pressed.connect(restart)
	_new.pressed.connect(_choose_new)
	_show_controls.pressed.connect(_turn_to_controls)
	_back.pressed.connect(_turn_back)
	(%Quit as Button).pressed.connect(
		func() -> void:
			get_tree().quit(),
	)
	hide()
	if open_at_start:
		open()
	else:
		close()


func _exit_tree() -> void:
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible and get_tree().paused:
		return
	if can_restart and event.is_action_pressed("restart"):
		restart()
	elif _controls_page.is_visible_in_tree():
		if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
			_turn_back()
	elif visible and not _ended:
		if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
			_choose_play()
	elif not visible and event.is_action_pressed("menu"):
		_click.play()
		open()


func open() -> void:
	_continues = not _started and can_continue and SaveGame.exists()
	var play := "Continue" if _continues else "Resume" if _started else "Play"
	_show(ProjectSettings.get_setting("application/config/name"), play)
	_items.visible = items_screen != null and _started
	_restart.visible = can_restart and _started
	_new.visible = can_start_new and _started or can_restart and _continues


## Opens it with the result of the game. A game that is won erases what it saved
## first, so that the way on is a new one.
func show_end(result: String) -> void:
	_ended = true
	_continues = can_continue and SaveGame.exists()
	_show(result, "Try again" if _continues else "Play again")
	_items.hide()
	_restart.visible = can_restart and _continues
	_new.visible = can_start_new and _continues


func close() -> void:
	_started = true
	hide()
	GamePause.stop(get_tree())


func restart() -> void:
	_click.play()
	_ended = false
	close()
	restarted.emit()


func _choose_new() -> void:
	if not can_start_new:
		restart()
		return
	_click.play()
	_ended = false
	close()
	new_game_chosen.emit()


func _show(title: String, play: String) -> void:
	_controls_page.hide()
	_choices.show()
	_title.text = title
	_play.text = play
	GamePause.start(get_tree())
	show()
	_play.grab_focus()


## Closing that screen goes back to the game.
func _open_items() -> void:
	close()
	items_screen.open()


func _turn_to_controls() -> void:
	_click.play()
	_choices.hide()
	_controls_page.show()
	_back.grab_focus()


func _turn_back() -> void:
	_click.play()
	_controls_page.hide()
	_choices.show()
	_show_controls.grab_focus()


func _choose_play() -> void:
	if _continues:
		_click.play()
		_ended = false
		close()
		continued.emit()
	elif _ended:
		restart()
	else:
		_click.play()
		close()


## Keeps a setting for the next time, such as one of the game itself.
static func keep_setting(key: String, value: Variant) -> void:
	var settings := _settings() # Keeps what else is in it.
	settings[key] = value
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(settings)):
		push_warning("The settings are not saved: " + settings_path)


## A setting that was kept. It is `otherwise` if it is missing or of another type.
static func kept_setting(key: String, otherwise: Variant) -> Variant:
	return SaveGame.value(_settings(), key, otherwise)


## JSON, since a `ConfigFile` can hold objects, and would run the scripts in them.
static func _settings() -> Dictionary:
	if not FileAccess.file_exists(settings_path):
		return { }
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(settings_path)) == OK and json.data is Dictionary:
		return json.data
	push_warning("The settings are damaged, so they are not used: " + settings_path)
	return { }


func _change_volume(value: float) -> void:
	_set_volume(value)
	_click.play()
	keep_setting("volume", value)


func _saved_volume() -> float:
	return kept_setting("volume", _volume.value)


func _set_up_difficulty() -> void:
	(%Difficulty as Control).visible = has_difficulty
	if not has_difficulty:
		return
	var easy: Button = %Easy
	var hard: Button = %Hard
	easy.button_group = ButtonGroup.new()
	hard.button_group = easy.button_group
	var is_hard: bool = kept_setting("hard", false)
	Difficulty.choose(get_tree(), is_hard)
	(hard if is_hard else easy).set_pressed_no_signal(true)
	hard.toggled.connect(
		func(chosen: bool) -> void:
			_click.play()
			Difficulty.choose(get_tree(), chosen)
			keep_setting("hard", chosen),
	)


func _set_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value)


func _list_controls() -> void:
	_add_control("Move", ["move_forward", "move_left", "move_back", "move_right"])
	# The camera reads the mouse directly, so no action has it.
	var mouse := InputEventMouseMotion.new()
	_add_control("Look", ["look_up", "look_down", "look_left", "look_right"], [mouse])
	_add_control("Zoom", ["zoom_in", "zoom_out"])
	_add_control("Reset camera", ["reset_camera"])
	_add_control("Run", ["run"])
	_add_control("Jump", ["jump"])
	for text in more_controls:
		_add_control(text, [more_controls[text]])
	_add_control("Menu", ["menu"])
	if can_restart:
		_add_control("Restart", ["restart"])


## One of the two in a row: its name, then its keys, then its gamepad inputs.
func _add_control(text: String, actions: Array[StringName], more: Array[InputEvent] = []) -> void:
	var events := more.duplicate()
	for action in actions:
		events.append_array(InputMap.action_get_events(action))
	var label := Label.new()
	label.text = text
	var keys := HBoxContainer.new()
	var pad := HBoxContainer.new()
	pad.custom_minimum_size.x = 130.0 # Keeps the two apart.
	var seen := { }
	for event in events:
		var picture := ControlPicture.of(event)
		var id := [picture.shape, picture.text]
		if seen.has(id): # The four directions of a stick are one picture.
			picture.free()
			continue
		seen[id] = true
		var on_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
		(pad if on_pad else keys).add_child(picture)
	for part: Control in [label, keys, pad]:
		_controls.add_child(part)
