class_name InventoryScreen
extends CanvasLayer
## Shows what a character carries, and how good it is at what its `Experience` can
## raise. Tab, or Y on a gamepad, opens and closes it, and
## the game waits meanwhile. Choosing an item uses it. Under the items it shows what the
## chosen one does, next to what the weapon in the hand does now.
##
## A new item is shown in the corner for a moment, with the key that opens this.
## Put it after the `GameMenu` in the scene, so that Escape closes this first.

## At least this many places, and as many in a row.
const PLACES := 5
const SIDE := 104.0
const DAMAGE := preload("res://addons/selenyte/progress/strength.svg")
const DIVE := preload("res://addons/selenyte/items/dive.svg")
const REACH := preload("res://addons/selenyte/items/reach.svg")
const HEALS := preload("res://addons/selenyte/progress/health.svg")
const BETTER := Color(0.5, 0.95, 0.55)
const WORSE := Color(1.0, 0.5, 0.45)

@export var inventory: Inventory
@export_range(0.0, 20.0, 0.5, "suffix:s") var news_time := 5.0

var _news_left := 0.0

@onready var _screen: Control = $Screen
@onready var _slots: GridContainer = %Slots
@onready var _stats: HBoxContainer = %Stats
@onready var _level: HBoxContainer = %Level
@onready var _about: HBoxContainer = %About
@onready var _news: HBoxContainer = %News
@onready var _news_picture: TextureRect = %NewsPicture
@onready var _click: AudioStreamPlayer = $Click


func _ready() -> void:
	DefaultInput.add_missing()
	_screen.hide()
	_news.hide()
	_slots.columns = PLACES
	for event in InputMap.action_get_events("items"):
		_news.add_child(ControlPicture.of(event))
	inventory.added.connect(_show_news)
	inventory.changed.connect(_fill)


func _exit_tree() -> void:
	if _screen.visible:
		get_tree().paused = false


func _process(delta: float) -> void:
	if not get_tree().paused:
		_news_left -= delta
		_news.visible = _news_left > 0.0


## Before the buttons see it, since Tab would move between them.
func _input(event: InputEvent) -> void:
	if is_open():
		for action: StringName in [&"items", &"menu", &"ui_cancel"]:
			if event.is_action_pressed(action):
				close()
				get_viewport().set_input_as_handled()
				return
		if event.is_action("restart"):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("items") and not get_tree().paused:
		var character: ThirdPersonCharacter = inventory.get_parent()
		if not character.health.is_dead():
			open()
			get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _screen.visible


func open() -> void:
	_click.play()
	_news_left = 0.0
	_news.hide()
	GamePause.start(get_tree())
	_screen.show()
	_fill()


func close() -> void:
	_click.play()
	_screen.hide()
	GamePause.stop(get_tree())


func _show_news(item: Item) -> void:
	_news_picture.texture = item.picture
	_news_left = news_time


func _fill() -> void:
	if not is_open():
		return
	_fill_stats()
	var focused := 0
	for index in _slots.get_child_count():
		if (_slots.get_child(index) as Control).has_focus():
			focused = index
	for old in _slots.get_children():
		_slots.remove_child(old)
		old.queue_free()
	for item in inventory.items:
		_slots.add_child(_slot(item))
	var used := _slots.get_child_count()
	while _slots.get_child_count() < PLACES or _slots.get_child_count() % PLACES:
		_slots.add_child(_empty_slot())
	_clear(_about)
	if used:
		(_slots.get_child(mini(focused, used - 1)) as Control).grab_focus()


## Nothing for a character without `Experience`.
func _fill_stats() -> void:
	_clear(_level)
	_clear(_stats)
	var character: ThirdPersonCharacter = inventory.get_parent()
	var experience := character.experience
	if experience == null:
		return
	var bar := ExperienceBar.new()
	bar.experience = experience
	bar.custom_minimum_size = Vector2(420.0, 48.0)
	_level.add_child(bar)
	var points := Label.new()
	points.text = "%d / %d" % [experience.points, experience.step()]
	_level.add_child(points)
	for upgrade in experience.upgrades:
		_stats.add_child(_number(upgrade.picture, upgrade.value(character)))


## What an item does. For another weapon than the one in the hand, each number is next to
## the one it has now.
func _show_about(item: Item) -> void:
	_clear(_about)
	if item.heals > 0:
		_about.add_child(_number(HEALS, "+%d" % item.heals))
	var weapon := item as Weapon
	if weapon == null:
		return
	var attack := (inventory.get_parent() as ThirdPersonCharacter).attack
	var held := inventory.held
	var more := attack.strength
	_compare(DAMAGE, (held.damage if held else attack.damage) + more, weapon.damage + more)
	_compare(DIVE, _dive_damage(held), _dive_damage(weapon))
	_compare(REACH, held.reach if held else attack.reach, weapon.reach)


func _dive_damage(weapon: Weapon) -> int:
	if weapon == null or weapon.dive_damage == 0:
		return 0
	var attack := (inventory.get_parent() as ThirdPersonCharacter).attack
	return weapon.dive_damage + attack.strength


func _compare(picture: Texture2D, now: float, then: float) -> void:
	if now == 0.0 and then == 0.0:
		return
	var text := _short(then)
	if now != then:
		text = "%s → %s" % [_short(now), text]
	var stat := _number(picture, text)
	if now != then:
		(stat.get_child(1) as Control).modulate = BETTER if then > now else WORSE
	_about.add_child(stat)


func _short(value: float) -> String:
	return String.num(value, 1).trim_suffix(".0")


func _number(texture: Texture2D, text: String) -> HBoxContainer:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = Vector2(56.0, 56.0)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var number := Label.new()
	number.text = text
	number.add_theme_font_size_override("font_size", 32)
	var stat := HBoxContainer.new()
	stat.add_theme_constant_override("separation", 12)
	stat.add_child(picture)
	stat.add_child(number)
	return stat


func _clear(row: Node) -> void:
	for old in row.get_children():
		old.free()


func _slot(item: Item) -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = Vector2(SIDE, SIDE)
	slot.icon = item.picture
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if inventory.held == item:
		slot.theme_type_variation = &"HeldSlot"
	else:
		slot.theme_type_variation = &"Slot"
	if inventory.count(item) > 1:
		var number := Label.new()
		number.text = str(inventory.count(item))
		number.set_anchors_and_offsets_preset(
			Control.PRESET_BOTTOM_RIGHT,
			Control.PRESET_MODE_MINSIZE,
			8,
		)
		slot.add_child(number)
	slot.focus_entered.connect(_show_about.bind(item))
	slot.mouse_entered.connect(slot.grab_focus)
	slot.pressed.connect(
		func() -> void:
			if inventory.use(item):
				_click.play(),
	)
	return slot


func _empty_slot() -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = Vector2(SIDE, SIDE)
	slot.theme_type_variation = &"Slot"
	slot.disabled = true
	slot.focus_mode = Control.FOCUS_NONE
	return slot
