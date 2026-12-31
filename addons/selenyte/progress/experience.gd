class_name Experience
extends Node
## The experience of the character it is a child of. It grows with each enemy the
## character defeats, and each new level gives one upgrade to choose.
##
## Name it `Experience`: the character saves it with its own state.

signal changed
signal levelled_up

## The highest level, and the most of each upgrade, that a saved game brings back. A file
## that someone changed could otherwise ask for so many hearts that the game stops.
const MOST_SAVED := 1000

## What the player can choose from.
@export var upgrades: Array[Upgrade]
## The points from level 1 to 2, and how many more each next level needs.
@export_range(1, 1000, 1, "or_greater") var first_step := 20
@export_range(0, 1000, 1, "or_greater") var step_growth := 10

var level := 1
## Since the last level.
var points := 0
## Upgrades still to choose.
var choices := 0

# How often each was chosen, and the values before any.
var _chosen: Dictionary[Upgrade, int] = { }
var _base: Dictionary[Upgrade, float] = { }
# The enemies it has hit, and those it has had the points for, since the last start.
var _hit := { }
var _counted := { }

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	await _character.ready
	for upgrade in upgrades:
		_base[upgrade] = _character.get_node(upgrade.node).get(upgrade.property)
	_character.attack.hit.connect(_on_hit)


func step() -> int:
	return first_step + (level - 1) * step_growth


func gain(amount: int) -> void:
	points += amount
	while points >= step():
		points -= step()
		level += 1
		choices += 1
		levelled_up.emit()
	changed.emit()


## Uses one choice. It also gives all the health back, unless the game is hard.
func choose(upgrade: Upgrade) -> void:
	if choices == 0:
		return
	choices -= 1
	_chosen[upgrade] = _chosen.get(upgrade, 0) + 1
	_apply()
	if not Difficulty.is_hard:
		_character.health.refill()
	changed.emit()


func save_state() -> Dictionary:
	var chosen := { }
	for upgrade in _chosen:
		chosen[upgrade.resource_path] = _chosen[upgrade]
	return { "level": level, "points": points, "choices": choices, "chosen": chosen }


## An empty state is a character that has just started.
func load_state(state: Dictionary) -> void:
	level = clampi(SaveGame.value(state, "level", 1), 1, MOST_SAVED)
	points = clampi(SaveGame.value(state, "points", 0), 0, step() - 1)
	choices = clampi(SaveGame.value(state, "choices", 0), 0, MOST_SAVED)
	_chosen.clear()
	_hit.clear()
	_counted.clear()
	var chosen: Dictionary = SaveGame.value(state, "chosen", { })
	for upgrade in upgrades:
		var count := clampi(SaveGame.value(chosen, upgrade.resource_path, 0), 0, MOST_SAVED)
		if count:
			_chosen[upgrade] = count
	_apply()
	changed.emit()


func _apply() -> void:
	for upgrade in _base:
		var count: int = _chosen.get(upgrade, 0)
		var value := _base[upgrade] + upgrade.amount * count
		_character.get_node(upgrade.node).set(upgrade.property, value)


## One that falls to its death after a hit counts too.
func _on_hit(target: ThirdPersonCharacter) -> void:
	var enemy := target as Enemy
	if enemy == null:
		return
	_hit[enemy] = true
	if enemy.health.is_dead():
		_count(enemy)
	elif not enemy.health.died.is_connected(_count):
		enemy.health.died.connect(_count.bind(enemy), CONNECT_ONE_SHOT)


func _count(enemy: Enemy) -> void:
	if _hit.has(enemy) and not _counted.has(enemy):
		_counted[enemy] = true
		gain(enemy.experience_given)
