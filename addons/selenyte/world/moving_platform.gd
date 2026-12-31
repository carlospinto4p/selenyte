@tool
class_name MovingPlatform
extends MovingBox
## A platform that goes back and forth, and carries who stands on it.

@export_range(0.0, 60.0, 0.1, "or_greater", "suffix:s") var wait_time := 1.0

var _time := 0.0


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, 2.0 * (travel_time + wait_time))
	_follow_time()


func save_state() -> Dictionary:
	return { "time": _time }


func load_state(state: Dictionary) -> void:
	_time = SaveGame.value(state, "time", 0.0)
	_follow_time()


## It waits, goes there, waits and comes back.
func _follow_time() -> void:
	var there := (_time - wait_time) / travel_time
	var back := (_time - 2.0 * wait_time - travel_time) / travel_time
	_move_to(clampf(there, 0.0, 1.0) - clampf(back, 0.0, 1.0))
