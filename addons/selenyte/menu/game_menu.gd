class_name GameMenu
extends CanvasLayer
## The menu of a game: it pauses the game, and shows the controls and the volume.
##
## Escape, or Start on a gamepad, opens and closes it. The mouse is free while it
## is open, and turns the camera while it is not. A game puts everything back in
## place on `restarted`, and calls `show_end` when it is won or lost.

signal restarted
## The player wants the saved game back.
signal continued

## Where the volume is kept. `PlayTest` changes it, to leave the player's alone.
static var settings_path := "user://settings.cfg"

@export var open_at_start := true
## Whether there is a Restart button, and R does the same.
@export var can_restart := true
## Whether it offers the saved game, when there is one: at the start, and when the
## game is lost.
@export var can_continue := false
## The game's own input actions to show with the controls: what the player reads,
## and the name of the action.
@export var more_controls: Dictionary[String, StringName] = { }

var _started := false
var _ended := false
# Whether the first button brings the saved game back.
var _continues := false

@onready var _title: Label = %Title
@onready var _play: Button = %Play
@onready var _restart: Button = %Restart
@onready var _volume: HSlider = %Volume
@onready var _controls: GridContainer = %Controls
@onready var _click: AudioStreamPlayer = $Click


func _ready() -> void:
	DefaultInput.add_missing()
	_show_controls()
	_volume.value = _saved_volume()
	_set_volume(_volume.value)
	_volume.value_changed.connect(_change_volume)
	_play.pressed.connect(_choose_play)
	_restart.pressed.connect(restart)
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
	if can_restart and event.is_action_pressed("restart"):
		restart()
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
	_restart.visible = can_restart and (_started or _continues)
	_restart.text = "New game" if _continues else "Restart"


## Opens it with the result of the game. A game that is won erases what it saved
## first, so that the way on is a new one.
func show_end(result: String) -> void:
	_ended = true
	_continues = can_continue and SaveGame.exists()
	_show(result, "Try again" if _continues else "Play again")
	_restart.visible = can_restart and _continues
	_restart.text = "Restart"


func close() -> void:
	_started = true
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# What closes it would also act in the game in this tick, such as B for a roll.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not visible:
		get_tree().paused = false


func restart() -> void:
	_click.play()
	_ended = false
	close()
	restarted.emit()


func _show(title: String, play: String) -> void:
	_title.text = title
	_play.text = play
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_play.grab_focus()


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


func _change_volume(value: float) -> void:
	_set_volume(value)
	_click.play()
	var settings := ConfigFile.new()
	settings.load(settings_path) # Keeps what else is in it. It may not exist yet.
	settings.set_value("sound", "volume", value)
	settings.save(settings_path)


func _saved_volume() -> float:
	var settings := ConfigFile.new()
	settings.load(settings_path)
	return settings.get_value("sound", "volume", _volume.value)


func _set_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value)


func _show_controls() -> void:
	_add_control("Move", ["move_forward", "move_left", "move_back", "move_right"])
	# The camera reads the mouse directly, so no action has it.
	var mouse := InputEventMouseMotion.new()
	_add_control("Look", ["look_up", "look_down", "look_left", "look_right"], [mouse])
	_add_control("Run", ["run"])
	_add_control("Jump", ["jump"])
	for text in more_controls:
		_add_control(text, [more_controls[text]])
	_add_control("Menu", ["menu"])
	if can_restart:
		_add_control("Restart", ["restart"])


## One row: its name, then its keys, then its gamepad inputs.
func _add_control(text: String, actions: Array[StringName], more: Array[InputEvent] = []) -> void:
	var events := more.duplicate()
	for action in actions:
		events.append_array(InputMap.action_get_events(action))
	var label := Label.new()
	label.text = text
	var keys := HBoxContainer.new()
	var pad := HBoxContainer.new()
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
