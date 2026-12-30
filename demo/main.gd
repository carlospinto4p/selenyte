extends Node3D
## A small game: collect every crystal, then reach the exit before time runs out,
## past the enemies.
##
## The time starts with the first step.

enum State {
	READY,
	PLAYING,
	WON,
	LOST,
}

@export_range(5.0, 300.0, 1.0, "suffix:s") var time_limit := 90.0
## How near the character's middle must be to a crystal or to the exit.
@export_range(0.1, 5.0, 0.1, "suffix:m") var reach := 1.0
## Below this, the character is put back at the last checkpoint, or at the start.
@export_range(-50.0, 0.0, 0.5, "suffix:m") var lowest_height := -8.0

var state := State.READY
var time_left := 0.0

var _start: Transform3D
var _first_moment: Dictionary

@onready var _character: ThirdPersonCharacter = $Character
@onready var _crystals: Array[Node] = $Crystals.get_children()
@onready var _exit: Node3D = $Exit
@onready var _exit_light: Node3D = $Exit/Light
@onready var _time: Label = $Screen/Time
@onready var _icons: Node2D = $Screen/Icons
@onready var _hearts: Node2D = $Screen/Hearts
@onready var _enemies: Node3D = $Enemies
@onready var _menu: GameMenu = $Menu
@onready var _crystal_sound: AudioStreamPlayer = $Sounds/Crystal
@onready var _exit_sound: AudioStreamPlayer = $Sounds/Exit
@onready var _win_sound: AudioStreamPlayer = $Sounds/Win
@onready var _lose_sound: AudioStreamPlayer = $Sounds/Lose
@onready var _fall_sound: AudioStreamPlayer = $Sounds/Fall
@onready var _tick_sound: AudioStreamPlayer = $Sounds/Tick


func _ready() -> void:
	_menu.restarted.connect(restart)
	_menu.continued.connect(
		func() -> void:
			_go_back_to(SaveGame.read()),
	)
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.CHECKPOINTS):
		checkpoint.reached.connect(_save)
	_start = _character.global_transform
	_fill_row(_icons, _crystals.size(), 34.0)
	_fill_row(_hearts, _character.health.maximum, 40.0)
	_character.health.changed.connect(_show_progress)
	_character.health.died.connect(_lose_the_fight)
	time_left = time_limit
	add_to_group(SaveGame.GROUP)
	_first_moment = SaveGame.capture(self)
	_show_progress()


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
		_put_at_checkpoint()


## Forgets the saved game, and puts everything back as it was at first.
func restart() -> void:
	SaveGame.erase()
	_go_back_to(_first_moment)


func save_state() -> Dictionary:
	var taken := _crystals.filter(
		func(crystal: Node3D) -> bool:
			return not crystal.visible,
	)
	var names := taken.map(
		func(crystal: Node3D) -> String:
			return crystal.name,
	)
	return { "time_left": time_left, "taken": names }


func load_state(data: Dictionary) -> void:
	time_left = data.time_left
	for crystal: Node3D in _crystals:
		crystal.visible = String(crystal.name) not in data.taken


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
			Burst.at(self, crystal.global_position, Color(0.5, 0.9, 1.0), 20)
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
	if state == State.WON:
		SaveGame.erase()
	(_win_sound if state == State.WON else _lose_sound).play()
	_menu.show_end(text)


## The fall is seen before the menu covers it.
func _lose_the_fight() -> void:
	state = State.LOST
	await get_tree().create_timer(1.6, false, true).timeout
	if state == State.LOST and _character.health.is_dead():
		_finish(State.LOST, "Defeated")


## Copies the first picture of a row until there are enough.
func _fill_row(row: Node2D, count: int, gap: float) -> void:
	for index in range(1, count):
		var copy: Node2D = row.get_child(0).duplicate()
		copy.position.x += index * gap
		row.add_child(copy)


## Shows the first pictures of a row bright and the others faint.
func _light_row(row: Node2D, count: int) -> void:
	for index in row.get_child_count():
		row.get_child(index).modulate.a = 1.0 if index < count else 0.25


func _reaches(thing: Node3D) -> bool:
	var middle := _character.global_position + Vector3.UP * 0.9
	return middle.distance_to(thing.global_position) < reach


## A checkpoint also gives the health back.
func _save() -> void:
	_character.health.refill()
	SaveGame.write(SaveGame.capture(self))


func _go_back_to(moment: Dictionary) -> void:
	SaveGame.restore(self, moment)
	state = State.READY
	_show_progress()


func _put_at_checkpoint() -> void:
	var checkpoint := Checkpoint.last(self)
	_character.global_transform = checkpoint.global_transform if checkpoint else _start
	_character.velocity = Vector3.ZERO
	_character.reset_physics_interpolation()


func _show_progress() -> void:
	_time.text = "%.1f" % time_left
	_time.modulate = Color.ORANGE_RED if time_left < 10.0 else Color.WHITE
	_light_row(_icons, _crystals.size() - crystals_left())
	_light_row(_hearts, _character.health.current)
	_exit_light.visible = crystals_left() == 0
