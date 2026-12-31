class_name Inventory
extends Node
## What the character it is a child of carries, and the weapon it holds.

signal changed
## It got something it can look at. Not sent for a saved game.
signal added(item: Item)
signal used(item: Item)

## How many of each it starts with.
@export var items: Dictionary[Item, int] = { }
## The weapon in its hand. It may be null.
@export var held: Weapon

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	# A copy, since scenes share what is written in them.
	items = items.duplicate()
	var weapon: Item = held
	if weapon and not items.has(weapon):
		items[weapon] = 1
	add_to_group(SaveGame.GROUP)


func count(item: Item) -> int:
	return items.get(item, 0)


## A weapon goes to the hand at once.
func add(item: Item, amount := 1) -> void:
	items[item] = count(item) + amount
	if item is Weapon:
		held = item
	changed.emit()
	added.emit(item)


func remove(item: Item, amount := 1) -> void:
	items[item] = count(item) - amount
	if items[item] <= 0:
		items.erase(item)
		if held == item:
			held = null
	changed.emit()


## Takes a weapon in the hand or puts it away, or heals. Says whether it did
## something: with all its health, a character keeps what heals.
func use(item: Item) -> bool:
	if count(item) == 0 or _character.health.is_dead():
		return false
	if item is Weapon:
		held = null if held == item else item
		changed.emit()
		return true
	var health := _character.health
	if item.heals == 0 or health.current == health.maximum:
		return false
	health.give(item.heals)
	remove(item)
	used.emit(item)
	return true


func save_state() -> Dictionary:
	var counts := { }
	for item in items:
		counts[item.resource_path] = items[item]
	return { "items": counts, "held": held.resource_path if held else "" }


## An item whose file is not in the game, or no longer, is left out. Loading a file can run a
## script in it, so a changed saved game must not name one from elsewhere.
func load_state(state: Dictionary) -> void:
	items.clear()
	held = null
	var counts: Dictionary = SaveGame.value(state, "items", { })
	for path: String in counts.keys().filter(_is_ours):
		var amount: int = SaveGame.value(counts, path, 0)
		var item := load(path) as Item if amount > 0 and ResourceLoader.exists(path) else null
		if item:
			items[item] = amount
			if path == SaveGame.value(state, "held", ""):
				held = item as Weapon
	changed.emit()


## `res://..` leads out of the game, and `simplify_path` leaves it as it is.
static func _is_ours(path: Variant) -> bool:
	return (
		path is String and path.begins_with("res://")
		and not path.begins_with("res://..") and path == path.simplify_path()
	)
