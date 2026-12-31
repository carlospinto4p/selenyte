extends Node3D
## A small game of three levels: in each, collect every crystal, then reach the exit
## before time runs out, past the enemies.
##
## The time starts with the first step. The game is saved at the start of each level
## after the first, at each checkpoint, and there again when the player chooses to.

enum State {
	READY,
	PLAYING,
	WON,
	LOST,
}

@export var levels: Array[PackedScene]
## How near the character's middle must be to a crystal or to the exit.
@export_range(0.1, 5.0, 0.1, "suffix:m") var reach := 1.0
## Below this, the character loses a heart and is put back at the last checkpoint, or
## at the start.
@export_range(-50.0, 0.0, 0.5, "suffix:m") var lowest_height := -8.0

var state := State.READY
var time_left := 0.0

# The whole game as it was at first, and at the start of this level.
var _first_moment: Dictionary
var _level_start: Dictionary
var _index := -1
var _level: Node3D
var _crystals: Array[Node]
var _exit: Node3D

@onready var _character: ThirdPersonCharacter = $Character
@onready var _camera: FollowCamera = $Camera
@onready var _time: Label = $Screen/Time
@onready var _icons: Node2D = $Screen/Icons
@onready var _hearts: Node2D = $Screen/Hearts
@onready var _shade: ColorRect = $Screen/Shade
@onready var _menu: GameMenu = $Menu
@onready var _crystal_sound: AudioStreamPlayer = $Sounds/Crystal
@onready var _exit_sound: AudioStreamPlayer = $Sounds/Exit
@onready var _win_sound: AudioStreamPlayer = $Sounds/Win
@onready var _lose_sound: AudioStreamPlayer = $Sounds/Lose
@onready var _fall_sound: AudioStreamPlayer = $Sounds/Fall
@onready var _tick_sound: AudioStreamPlayer = $Sounds/Tick


func _ready() -> void:
	_menu.restarted.connect(restart)
	_menu.new_game_chosen.connect(start_new_game)
	_menu.continued.connect(
		func() -> void:
			var saved := SaveGame.read()
			_go_back_to(saved if _fits(saved) else _first_moment),
	)
	_character.health.changed.connect(_show_progress)
	_character.health.died.connect(_lose_the_fight)
	add_to_group(SaveGame.GROUP)
	_start_level(0)
	_first_moment = _level_start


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
		_character.health.take(1, true)


## Starts the level again, with what the player had then. After the last level, it
## starts the whole game again.
func restart() -> void:
	_go_back_to(_first_moment if state == State.WON else _level_start)
	if _index == 0:
		SaveGame.erase()
	else:
		SaveGame.write(_level_start)


func start_new_game() -> void:
	_go_back_to(_first_moment)
	SaveGame.erase()


func save_state() -> Dictionary:
	var taken := _crystals.filter(
		func(crystal: Node3D) -> bool:
			return not crystal.visible,
	)
	var names := taken.map(
		func(crystal: Node3D) -> String:
			return crystal.name,
	)
	return { "level": _index, "start": _level_start, "time_left": time_left, "taken": names }


## It comes before everything in the level, so the level is there for the rest.
func load_state(data: Dictionary) -> void:
	_open_level(data.level)
	time_left = SaveGame.value(data, "time_left", _level.time_limit)
	var taken: Array = SaveGame.value(data, "taken", [])
	for crystal: Node3D in _crystals:
		crystal.visible = String(crystal.name) not in taken


func crystals_left() -> int:
	return _crystals.filter(
		func(crystal: Node3D) -> bool:
			return crystal.visible,
	).size()


## The last level also needs its boss defeated.
func _is_exit_open() -> bool:
	var boss: Boss = _level.get_node_or_null("Enemies/Boss")
	return crystals_left() == 0 and (boss == null or boss.health.is_dead())


func _play(delta: float) -> void:
	var was_open := (_exit.get_node("Light") as Node3D).visible
	var second := ceilf(time_left)
	time_left = maxf(time_left - delta, 0.0)
	if time_left < 10.0 and time_left > 0.0 and ceilf(time_left) < second:
		_tick_sound.play()
	for crystal: Node3D in _crystals:
		if crystal.visible and _reaches(crystal):
			crystal.hide()
			Burst.at(self, crystal.global_position, Color(0.5, 0.9, 1.0), 20)
			_play_crystal_sound()
	if _is_exit_open() and _reaches(_exit):
		if _index + 1 < levels.size():
			_win_sound.play()
			_start_level(_index + 1)
			SaveGame.write(_level_start)
		else:
			_finish(State.WON, "You made it!")
	elif time_left == 0.0:
		_finish(State.LOST, "Time's up")
	_show_progress()
	if not was_open and _is_exit_open() and state == State.PLAYING:
		_exit_sound.play()


## Each crystal sounds two semitones higher than the one before.
func _play_crystal_sound() -> void:
	var before := _crystals.size() - crystals_left() - 1
	_crystal_sound.pitch_scale = pow(2.0, before * 2.0 / 12.0)
	_crystal_sound.play()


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


## Puts the player at the start of a level, with all the health.
func _start_level(index: int) -> void:
	_open_level(index)
	time_left = _level.time_limit
	state = State.READY
	_character.health.refill()
	_put_at_checkpoint()
	var turn := angle_difference(_character.rotation.y, _camera.rotation.y)
	_camera.turn(Vector2(turn, 0.0))
	_level_start = { }
	_level_start = SaveGame.capture(self)
	_show_progress()
	_shade.modulate.a = 1.0
	create_tween().tween_property(_shade, "modulate:a", 0.0, 0.8)


func _open_level(index: int) -> void:
	if index == _index:
		return
	if _level:
		remove_child(_level)
		_level.queue_free()
	_index = index
	_level = levels[index].instantiate()
	_level.name = "Level"
	add_child(_level)
	_crystals = _level.get_node("Crystals").get_children()
	_exit = _level.get_node("Exit")
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.CHECKPOINTS):
		checkpoint.reached.connect(_save_with_all_health)
		checkpoint.save_chosen.connect(_save)
	_fill_row(_icons, _crystals.size(), 34.0)


## Copies the first picture of a row, or takes some away, until there are `count`.
func _fill_row(row: Node2D, count: int, gap: float) -> void:
	while row.get_child_count() > count:
		row.get_child(-1).free()
	for index in range(row.get_child_count(), count):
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


## Reaching a checkpoint also gives the health back. Saving there again does not.
func _save_with_all_health() -> void:
	_character.health.refill()
	_save()


func _save() -> void:
	SaveGame.write(SaveGame.capture(self))


func _go_back_to(moment: Dictionary) -> void:
	SaveGame.restore(self, moment)
	# At the start of a level, that moment is the start itself.
	var start: Dictionary = SaveGame.value(moment[_own_place()], "start", { })
	_level_start = start if _fits(start) else moment
	state = State.READY
	_show_progress()


## Whether a moment is in a level that the game has. A file that someone changed may not be.
func _fits(moment: Dictionary) -> bool:
	var own: Dictionary = SaveGame.value(moment, _own_place(), { })
	var level: int = SaveGame.value(own, "level", -1)
	return level >= 0 and level < levels.size()


## Where a moment has the state of this node.
func _own_place() -> String:
	return String(get_path_to(self))


func _put_at_checkpoint() -> void:
	var checkpoint := Checkpoint.last(self)
	var place: Node3D = checkpoint if checkpoint else _level.get_node("Entrance")
	_character.global_transform = place.global_transform
	_character.velocity = Vector3.ZERO
	_character.reset_physics_interpolation()


func _show_progress() -> void:
	_time.text = "%.1f" % time_left
	_time.modulate = Color.ORANGE_RED if time_left < 10.0 else Color.WHITE
	_light_row(_icons, _crystals.size() - crystals_left())
	_fill_row(_hearts, _character.health.maximum, 40.0)
	_light_row(_hearts, _character.health.current)
	(_exit.get_node("Light") as Node3D).visible = _is_exit_open()
