class_name UpgradeScreen
extends CanvasLayer
## Lets the player choose an upgrade after a new level. The game waits meanwhile.
##
## Put it after the `GameMenu` in the scene, so that Escape does not open the menu
## under it.

## From the new level to the screen, so that the last blow is seen.
const WAIT := 0.8
## A click meant for the fight does not choose in this time.
const FADE := 0.5

@export var experience: Experience

var _waited := 0.0
var _open_for := 0.0

@onready var _screen: Control = $Screen
@onready var _cards: HBoxContainer = %Cards
@onready var _click: AudioStreamPlayer = $Click
@onready var _sound: AudioStreamPlayer = $LevelUp


func _ready() -> void:
	_screen.hide()
	experience.levelled_up.connect(_sound.play)
	for upgrade in experience.upgrades:
		_cards.add_child(_card(upgrade))


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func _process(delta: float) -> void:
	if is_open():
		_open_for += delta
		_screen.modulate.a = minf(_open_for / FADE, 1.0)
		return
	var character: ThirdPersonCharacter = experience.get_parent()
	if get_tree().paused or experience.choices == 0 or character.health.is_dead():
		return
	_waited += delta
	if _waited >= WAIT:
		_open()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	for action: StringName in [&"menu", &"items", &"restart"]:
		if event.is_action(action):
			get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _screen.visible


func _open() -> void:
	_waited = 0.0
	_open_for = 0.0
	_screen.modulate.a = 0.0
	GamePause.start(get_tree())
	_screen.show()
	(_cards.get_child(0) as Control).grab_focus()


func _choose(upgrade: Upgrade) -> void:
	if _open_for < FADE:
		return
	_click.play()
	experience.choose(upgrade)
	if experience.choices == 0:
		_screen.hide()
		GamePause.stop(get_tree())


func _card(upgrade: Upgrade) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(190.0, 230.0)
	card.theme_type_variation = &"Slot"
	card.icon = upgrade.picture
	card.expand_icon = true
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.text = upgrade.text
	card.add_theme_font_size_override("font_size", 36)
	card.pressed.connect(_choose.bind(upgrade))
	return card
