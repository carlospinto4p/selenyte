class_name Health
extends Node
## How many hits a character can take.

signal changed
signal hurt
signal died

@export_range(1, 100, 1, "or_greater") var maximum := 5
## After a hit, no other one counts for this long.
@export_range(0.0, 5.0, 0.05, "suffix:s") var safe_time := 0.0

var current := 0

var _safe_left := 0.0


func _ready() -> void:
	current = maximum


func _physics_process(delta: float) -> void:
	_safe_left = maxf(_safe_left - delta, 0.0)


func is_dead() -> bool:
	return current == 0


## Takes some away, and says whether it counted. With `always`, it does even while
## it is safe from hits, such as for a fall.
func take(amount: int, always := false) -> bool:
	if is_dead() or (_safe_left > 0.0 and not always):
		return false
	_safe_left = safe_time
	current = maxi(current - amount, 0)
	changed.emit()
	if is_dead():
		died.emit()
	else:
		hurt.emit()
	return true


## Keeps it safe from hits for a time.
func protect(time: float) -> void:
	_safe_left = maxf(_safe_left, time)


func give(amount: int) -> void:
	current = mini(current + amount, maximum)
	changed.emit()


## Sets it, such as from a saved game.
func put(amount: int) -> void:
	current = clampi(amount, 0, maximum)
	changed.emit()


func refill() -> void:
	_safe_left = 0.0
	give(maximum)
