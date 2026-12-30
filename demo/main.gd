extends Node3D
## A small game: collect every crystal, then reach the exit before time runs out.
##
## The time starts with the first step.

enum State {
	READY,
	PLAYING,
	WON,
	LOST,
}

@export_range(5.0, 300.0, 1.0, "suffix:s") var time_limit := 60.0
## How near the character's middle must be to a crystal or to the exit.
@export_range(0.1, 5.0, 0.1, "suffix:m") var reach := 1.0
## Below this, the character is put back at the start.
@export_range(-50.0, 0.0, 0.5, "suffix:m") var lowest_height := -8.0

var state := State.READY
var time_left := 0.0

var _start: Transform3D

@onready var _character: ThirdPersonCharacter = $Character
@onready var _crystals: Array[Node] = $Crystals.get_children()
@onready var _exit: Node3D = $Exit
@onready var _exit_light: Node3D = $Exit/Light
@onready var _time: Label = $Screen/Time
@onready var _icons: Node2D = $Screen/Icons
@onready var _menu: GameMenu = $Menu
@onready var _crystal_sound: AudioStreamPlayer = $Sounds/Crystal
@onready var _exit_sound: AudioStreamPlayer = $Sounds/Exit
@onready var _win_sound: AudioStreamPlayer = $Sounds/Win
@onready var _lose_sound: AudioStreamPlayer = $Sounds/Lose
@onready var _fall_sound: AudioStreamPlayer = $Sounds/Fall
@onready var _tick_sound: AudioStreamPlayer = $Sounds/Tick


func _ready() -> void:
	_menu.restarted.connect(restart)
	_start = _character.transform
	var icon: Polygon2D = _icons.get_child(0)
	for index in range(1, _crystals.size()):
		var copy: Polygon2D = icon.duplicate()
		copy.position.x += index * 34.0
		_icons.add_child(copy)
	restart()


func _process(delta: float) -> void:
	for crystal: Node3D in _crystals:
		crystal.rotate_y(2.0 * delta)


func _physics_process(delta: float) -> void:
	if state == State.READY and Vector2(_character.velocity.x, _character.velocity.z):
		state = State.PLAYING
	if state == State.PLAYING:
		_play(delta)
	if _character.position.y < lowest_height:
		_fall_sound.play()
		_put_at_start()


func restart() -> void:
	state = State.READY
	time_left = time_limit
	for crystal: Node3D in _crystals:
		crystal.show()
	_put_at_start()
	_show_progress()


func crystals_left() -> int:
	return _crystals.filter(
		func(crystal: Node3D) -> bool:
			return crystal.visible,
	).size()


func _play(delta: float) -> void:
	var second := ceilf(time_left)
	time_left = maxf(time_left - delta, 0.0)
	if time_left < 10.0 and time_left > 0.0 and ceilf(time_left) < second:
		_tick_sound.play()
	for crystal: Node3D in _crystals:
		if crystal.visible and _reaches(crystal):
			crystal.hide()
			_play_crystal_sound()
	if crystals_left() == 0 and _reaches(_exit):
		_finish(State.WON, "You made it!")
	elif time_left == 0.0:
		_finish(State.LOST, "Time's up")
	_show_progress()


## Each crystal sounds two semitones higher than the one before.
func _play_crystal_sound() -> void:
	var before := _crystals.size() - crystals_left() - 1
	_crystal_sound.pitch_scale = pow(2.0, before * 2.0 / 12.0)
	_crystal_sound.play()
	if crystals_left() == 0:
		_exit_sound.play()


func _finish(result: State, text: String) -> void:
	state = result
	(_win_sound if state == State.WON else _lose_sound).play()
	_menu.show_end(text)


func _reaches(thing: Node3D) -> bool:
	var middle := _character.global_position + Vector3.UP * 0.9
	return middle.distance_to(thing.global_position) < reach


func _put_at_start() -> void:
	_character.transform = _start
	_character.velocity = Vector3.ZERO
	_character.reset_physics_interpolation()


func _show_progress() -> void:
	_time.text = "%.1f" % time_left
	_time.modulate = Color.ORANGE_RED if time_left < 10.0 else Color.WHITE
	var collected := _crystals.size() - crystals_left()
	for index in _icons.get_child_count():
		_icons.get_child(index).modulate.a = 1.0 if index < collected else 0.25
	_exit_light.visible = crystals_left() == 0
