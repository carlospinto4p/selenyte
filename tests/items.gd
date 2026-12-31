extends "res://tests/playground_test.gd"
## What a character carries, and how it fights with it:
##   godot --headless --fixed-fps 60 --path . --script res://tests/items.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const SCREEN := "res://addons/selenyte/items/inventory_screen.tscn"
const SWORDSMAN := "res://demo/swordsman.tscn"

var _sword: Weapon = load("res://addons/selenyte/items/sword.tres")
var _potion: Item = load("res://addons/selenyte/items/potion.tres")


func test_a_pickup_is_taken_once() -> void:
	await _open()
	var pickup := Pickup.new()
	pickup.item = _sword
	pickup.position = Vector3(3.0, 0.0, 5.0)
	_main.add_child(pickup)
	await ticks(3)
	check(pickup.visible and _player.inventory.items.is_empty(), "it waits")
	var first_moment := SaveGame.capture(_main)
	_put_player(pickup.position)
	await ticks(3)
	check(not pickup.visible, "it is gone when the player is there")
	check(_player.inventory.held == _sword, "and empty hands take the sword")
	check(_hand().get_child_count() == 1, "which shows in the hand")
	await ticks(20)
	check(_player.inventory.count(_sword) == 1, "there is one of it")
	SaveGame.write(SaveGame.capture(_main))

	SaveGame.restore(_main, first_moment)
	await ticks(5)
	check(pickup.visible, "the first moment has it on the ground again")
	check(_player.inventory.items.is_empty(), "and nothing carried")
	check(_hand().get_child_count() == 0, "or in the hand")
	SaveGame.restore(_main, SaveGame.read())
	await ticks(5)
	check(not pickup.visible and _player.inventory.held == _sword, "a file brings it back")
	await close_scene(_main)


func test_only_living_players_take_a_pickup() -> void:
	await _open()
	var pickup := Pickup.new()
	pickup.item = _potion
	pickup.count = 3
	pickup.position = Vector3(3.0, 0.0, 5.0)
	_main.add_child(pickup)
	var enemy: Enemy = load(SWORDSMAN).instantiate()
	enemy.sight = 0.0
	enemy.position = pickup.position
	_main.add_child(enemy)
	await ticks(5)
	check(pickup.overlaps_body(enemy), "an enemy is there")
	check(pickup.visible and enemy.inventory.count(_potion) == 0, "but does not take it")
	enemy.free()

	_player.health.take(5)
	_put_player(pickup.position)
	await ticks(5)
	# Who dies as it gets there is still reported.
	pickup.body_entered.emit(_player)
	check(pickup.visible and _player.inventory.items.is_empty(), "nor does a dead player")
	_put_player(Vector3(0.0, 0.0, 5.0))
	_player.revive()
	await ticks(5)
	_put_player(pickup.position)
	await ticks(5)
	check(not pickup.visible, "a living one does")
	check(_player.inventory.count(_potion) == 3, "all 3, not %d" % _player.inventory.count(_potion))
	await close_scene(_main)


## A file can carry a script, which runs when it is loaded.
func test_a_saved_game_loads_only_files_of_the_game() -> void:
	await _open()
	var foreign := SaveGame.path + ".tres"
	ResourceSaver.save(Item.new(), foreign)
	var sword := _sword.resource_path
	# The same file, as a way out of the folder of the game.
	var up := "../".repeat(ProjectSettings.globalize_path("res://").count("/"))
	var out := "res://" + up + ProjectSettings.globalize_path(foreign).trim_prefix("/")
	var around := "res://demo/../" + sword.trim_prefix("res://")
	var state := { "items": { foreign: 1, out: 1, around: 1, sword: 2 }, "held": sword }
	_player.inventory.load_state(state)
	for path: String in [foreign, out]:
		check(not ResourceLoader.has_cached(path), "%s is not even loaded" % path)
	check(_player.inventory.items.keys() == [_sword], "only the sword is there")
	check(_player.inventory.held == _sword, "and in the hand")
	DirAccess.remove_absolute(foreign)
	await close_scene(_main)


func test_a_sword_does_more_damage() -> void:
	await _open()
	var enemy := _add_enemy(Vector3(0.0, 0.0, 3.7))
	await _strike()
	check(enemy.health.current == 9, "a fist takes 1, not %d" % (10 - enemy.health.current))
	_player.inventory.add(_sword)
	_put_player(Vector3(0.0, 0.0, 5.0))
	enemy.global_position = Vector3(0.0, 0.0, 3.2)
	await ticks(30)
	await try_picture("stance")
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(9)
	await try_picture("swing_early")
	await ticks(4)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	await try_picture("swing_late")
	await ticks(50)
	check(enemy.health.current == 7, "a sword takes 2, not %d" % (9 - enemy.health.current))
	_player.inventory.use(_sword)
	check(_player.inventory.held == null and _player.inventory.count(_sword) == 1, "put away")
	await close_scene(_main)


func test_the_fingers_close_around_the_handle() -> void:
	await _open()
	_player.inventory.add(_sword)
	await ticks(40)
	_check_grip(_player, "standing")
	await _picture_of_hand("grip_standing")
	press_key(KEY_W, true)
	press_key(KEY_SHIFT, true)
	await ticks(25)
	_check_grip(_player, "running")
	press_key(KEY_W, false)
	press_key(KEY_SHIFT, false)
	await ticks(40)
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(12)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	_check_grip(_player, "in a blow")
	await _picture_of_hand("grip_blow", [-1.0])
	await ticks(60)
	press_key(KEY_SPACE, true)
	await ticks(8)
	press_key(KEY_SPACE, false)
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(14)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	check(_player.attack.is_diving(), "it dives")
	_check_grip(_player, "in a dive")
	_check_grip(_player, "in a dive", ".L")
	await _picture_of_hand("grip_dive")
	for tick in 120:
		if not _player.attack.is_diving():
			break
		await ticks(1)
	check(not _player.attack.is_diving(), "the dive ends")
	await ticks(12)
	_check_grip(_player, "after a dive")
	_check_grip(_player, "after a dive", ".L")
	await _picture_of_hand("grip_landed")
	await close_scene(_main)


func test_a_weapon_in_the_hand_moves_with_the_grip() -> void:
	await _open()
	_player.inventory.add(_sword)
	var held: HeldWeapon = _player.get_node("HeldWeapon")
	held.grip.origin += Vector3(0.0, 0.05, 0.0)
	var sword: Node3D = _hand().get_child(0)
	check(sword.transform.is_equal_approx(held.grip), "the sword is where the grip is now")
	await close_scene(_main)


func test_a_model_that_lacks_something_warns() -> void:
	await _open()
	var other: ThirdPersonCharacter = (
		load("res://addons/selenyte/third_person_character.tscn").instantiate()
	)
	other.team = &"others"
	other.position = Vector3(5.0, 0.0, 5.0)
	var animation: CharacterAnimation = other.get_node("Animation")
	animation.hand = &"no_hand"
	animation.blows = [&"No_Blow"]
	animation.roll = &"No_Roll"
	var before := _errors.warnings
	_main.add_child(other)
	await ticks(5)
	check(_errors.warnings == before, "nothing is missing before it fights")
	for blow in 2:
		other.attack.start()
		await ticks(40)
	check(_errors.warnings == before + 1, "a missing blow warns, once")
	other._roll(Vector3.FORWARD)
	await ticks(5)
	check(_errors.warnings == before + 2, "a missing roll too")
	other.inventory.add(_sword)
	await ticks(5)
	check(_errors.warnings == before + 3, "and a weapon without a hand to hold it")
	other.get_node("Model/Mannequin").free()
	other._roll(Vector3.FORWARD)
	other.health.take(other.health.current, true)
	await ticks(5)
	check(_errors.warnings == before + 3, "but a model that is gone needs nothing")
	await close_scene(_main)


func test_enemies_hold_their_swords_too() -> void:
	await _open()
	for path: String in ["res://demo/swordsman.tscn", "res://addons/selenyte/combat/boss.tscn"]:
		var enemy: Enemy = load(path).instantiate()
		enemy.sight = 0.0
		enemy.position = Vector3(0.0, 0.0, -4.0)
		_main.add_child(enemy)
		await ticks(40)
		_check_grip(enemy, path.get_file())
		enemy.free()
	await close_scene(_main)


func test_an_attack_in_the_air_strikes_all_around() -> void:
	await _open()
	var enemies: Array[Enemy] = []
	for place: Vector3 in [Vector3(1.5, 0.0, 5.0), Vector3(-1.5, 0.0, 5.0), Vector3(0.0, 0.0, 9.0)]:
		enemies.append(_add_enemy(place))
	await _jump_and_strike(false)
	check(
		enemies.all(
			func(enemy: Enemy) -> bool:
				return enemy.health.current == 10,
		),
		"not a fist",
	)
	_put_player(Vector3(0.0, 0.0, 5.0))
	_player.inventory.add(_sword)
	await ticks(20)
	await _jump_and_strike(true)
	check(enemies[0].health.current == 7 and enemies[1].health.current == 7, "both sides are hit")
	check(enemies[2].health.current == 10, "but not far away")
	check(not _player.attack.is_diving(), "and it is over")
	press_key(KEY_W, true)
	await ticks(60)
	press_key(KEY_W, false)
	check(_player.global_position.z < 3.5, "then the player walks on")
	await close_scene(_main)


func test_a_dive_is_no_higher_jump_and_can_be_stopped() -> void:
	await _open()
	_player.inventory.add(_sword)
	var highest := [0.0, 0.0]
	for dives in 2:
		_put_player(Vector3(0.0, 0.0, 5.0))
		await ticks(40)
		press_key(KEY_SPACE, true)
		for tick in 60:
			await ticks(1)
			press_mouse(MOUSE_BUTTON_LEFT, dives == 1 and tick > 5 and tick < 10)
			highest[dives] = maxf(highest[dives], _player.global_position.y)
		press_key(KEY_SPACE, false)
	check(
		highest[1] <= highest[0] + 0.01,
		"%.2f m is no more than %.2f m" % [highest[1], highest[0]],
	)

	await ticks(40)
	press_key(KEY_SPACE, true)
	await ticks(12)
	press_key(KEY_SPACE, false)
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await ticks(3)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	check(_player.attack.is_diving(), "it dives")
	_player.be_hit(1, Vector3.ZERO)
	check(not _player.attack.is_diving(), "until it is hit")
	await close_scene(_main)


func test_a_potion_heals_once() -> void:
	await _open()
	var inventory := _player.inventory
	inventory.add(_potion, 2)
	check(not inventory.use(_potion), "it is kept with all the health")
	_player.health.take(3)
	check(inventory.use(_potion) and _player.health.current == 4, "it gives 2 back")
	check(_player.get_node("Sounds/Heal").playing, "with a sound")
	check(inventory.use(_potion) and _player.health.current == 5, "but no more than all")
	check(inventory.items.is_empty() and not inventory.use(_potion), "and then none is left")
	await close_scene(_main)


func test_a_changed_file_gives_no_wrong_counts() -> void:
	await _open()
	var inventory := _player.inventory
	var sword := _sword.resource_path
	inventory.load_state({ "items": { sword: "many", _potion.resource_path: -3 }, "held": sword })
	check(inventory.items.is_empty() and inventory.held == null, "a count is a number above 0")
	inventory.load_state({ "items": { sword: 1, 5: 1 }, "held": sword })
	check(inventory.held == _sword, "the rest still comes back")
	inventory.load_state({ })
	check(inventory.items.is_empty(), "nothing is an empty inventory")
	await close_scene(_main)


func test_an_item_no_longer_in_the_game_is_left_out() -> void:
	await _open()
	var gone := "res://tests/samples/no_such_sword.tres"
	var state := { "items": { gone: 1, _potion.resource_path: 2 }, "held": gone }
	SaveGame.write({ String(_main.get_path_to(_player.inventory)): state })
	_player.inventory.add(_sword)
	var errors := _errors.count
	SaveGame.restore(_main, SaveGame.read())
	check(_errors.count == errors, "it is no error")
	check(_player.inventory.items.keys() == [_potion], "only the potion is there")
	check(_player.inventory.count(_potion) == 2, "both of them")
	await ticks(3)
	check(_player.inventory.held == null, "and the hand is empty")
	check(_hand().get_child_count() == 0, "which shows")
	await close_scene(_main)


func test_an_enemy_can_hold_a_sword() -> void:
	await _open()
	var enemy: Enemy = load(SWORDSMAN).instantiate()
	enemy.position = Vector3(0.0, 0.0, 3.6)
	enemy.rotation.y = PI
	_main.add_child(enemy)
	check(_player.inventory.held == null, "only that enemy has it")
	for tick in 200:
		await ticks(1)
		if _player.health.current < 5:
			break
	check(_player.health.current == 3, "its sword takes 2, not %d" % (5 - _player.health.current))
	await try_picture("swordsman")
	await close_scene(_main)


func test_the_screen_uses_items() -> void:
	await _open()
	var screen: InventoryScreen = load(SCREEN).instantiate()
	screen.inventory = _player.inventory
	_main.add_child(screen)
	_player.can_roll = true
	_player.inventory.add(_sword)
	_player.inventory.add(_potion, 2)
	_player.health.take(4)
	await ticks(3)
	check(screen.get_node("%News").visible, "a new item is shown in the corner")
	await try_picture("news")
	await tap_key(KEY_TAB)
	check(screen.is_open() and paused, "Tab opens it, and the game waits")
	check(not screen.get_node("%News").visible, "the corner is empty again")
	await try_picture("screen")
	await tap_key(KEY_ENTER)
	check(_player.inventory.held == null, "Enter puts the sword away")
	await tap_key(KEY_RIGHT)
	await tap_key(KEY_ENTER)
	check(_player.health.current == 3, "the next one is the potion")
	await tap_key(KEY_ENTER)
	check(_player.health.current == 5, "it stays chosen while there is one more")
	await tap_key(KEY_ENTER)
	check(_player.inventory.held == _sword, "then the sword is chosen")
	await tap_key(KEY_R)
	check(screen.is_open(), "R does nothing here")
	await tap_key(KEY_TAB)
	await ticks(3)
	check(not screen.is_open() and not paused, "Tab closes it")

	press_button(JOY_BUTTON_Y, true)
	await ticks(1)
	press_button(JOY_BUTTON_Y, false)
	check(screen.is_open(), "Y on the gamepad opens it")
	press_button(JOY_BUTTON_B, true)
	for tick in 5:
		await ticks(1)
		check(not _player.is_rolling(), "B closes it, and does not roll")
	press_button(JOY_BUTTON_B, false)
	check(not screen.is_open() and not paused, "it is closed")
	await close_scene(_main)


func test_the_screen_compares_weapons() -> void:
	await _open()
	var screen: InventoryScreen = load(SCREEN).instantiate()
	screen.inventory = _player.inventory
	_main.add_child(screen)
	var better: Weapon = _sword.duplicate()
	better.damage = 4
	better.reach = 1.8
	_player.attack.strength = 1
	_player.inventory.add(_sword)
	_player.inventory.add(better)
	check(_player.inventory.held == better, "a new weapon goes to the hand")
	_player.inventory.use(_sword)
	_player.inventory.add(_potion)
	check(_player.inventory.held == _sword, "a potion does not")
	screen.open()
	check(_about(screen) == ["3", "4", "2"], "the one in the hand: %s" % [_about(screen)])
	await tap_key(KEY_RIGHT)
	await try_picture("compares")
	var seen := _about(screen)
	check(seen == ["3 → 5", "4", "2 → 1.8"], "another one next to it: %s" % [seen])
	await tap_key(KEY_ENTER)
	check(_about(screen) == ["5", "4", "1.8"], "then it is in the hand: %s" % [_about(screen)])
	await tap_key(KEY_RIGHT)
	check(_about(screen) == ["+2"], "a potion heals: %s" % [_about(screen)])
	screen.close()
	_player.inventory.remove(better)
	_player.inventory.remove(_sword)
	_player.inventory.add(_sword)
	_player.inventory.use(_sword)
	screen.open()
	await tap_key(KEY_RIGHT)
	seen = _about(screen)
	check(seen == ["2 → 3", "0 → 4", "1.5 → 2"], "next to bare hands: %s" % [seen])
	await close_scene(_main)


func _about(screen: InventoryScreen) -> Array:
	return screen.get_node("%About").get_children().map(
		func(stat: Node) -> String:
			return (stat.get_child(1) as Label).text,
	)


func test_the_menu_opens_the_screen() -> void:
	var game := await open_scene("res://demo/main.tscn")
	var menu: GameMenu = game.get_node("Menu")
	var screen: InventoryScreen = game.get_node("Items")
	var button: Button = menu.get_node("%Items")
	check(not button.visible, "there are no items before the game starts")
	await tap_key(KEY_ESCAPE)
	await ticks(3)
	await tap_key(KEY_ESCAPE)
	check(button.visible, "the menu has them while playing")
	await ticks(2)
	var parts: Control = menu.get_node("Middle/Parts")
	check(parts.size.y < 600.0, "all of it fits, with room for more: %d" % parts.size.y)
	await try_picture("menu_items")
	button.pressed.emit()
	await ticks(5)
	check(screen.is_open() and not menu.visible and paused, "and shows them")
	await tap_key(KEY_ESCAPE)
	await ticks(3)
	check(not screen.is_open() and not menu.visible and not paused, "then the game goes on")
	menu.show_end("Defeated")
	check(not button.visible, "not when it is over")
	await close_scene(game)


func test_the_screen_and_the_menu_take_turns() -> void:
	var game := await open_scene("res://demo/main.tscn")
	var menu: GameMenu = game.get_node("Menu")
	var screen: InventoryScreen = game.get_node("Items")
	await tap_key(KEY_TAB)
	check(not screen.is_open(), "Tab does nothing in the menu")
	await tap_key(KEY_ESCAPE)
	await ticks(3)
	await tap_key(KEY_TAB)
	check(screen.is_open() and not menu.visible, "it opens in the game")
	await tap_key(KEY_ESCAPE)
	await ticks(3)
	check(not screen.is_open() and not menu.visible and not paused, "Escape closes only it")
	game.get_node("Character").can_roll = true
	press_button(JOY_BUTTON_START, true)
	await ticks(1)
	press_button(JOY_BUTTON_START, false)
	await ticks(1)
	press_button(JOY_BUTTON_B, true)
	for tick in 5:
		await ticks(1)
		check(not game.get_node("Character").is_rolling(), "B in the menu does not roll either")
	press_button(JOY_BUTTON_B, false)
	await close_scene(game)


func _open() -> void:
	await super()
	_player.can_attack = true


## One that only stands there, with a lot of health.
func _add_enemy(place: Vector3) -> Enemy:
	var enemy: Enemy = load(ENEMY).instantiate()
	enemy.sight = 0.0
	enemy.walk_speed = 0.0
	enemy.get_node("Health").maximum = 10
	enemy.position = place
	_main.add_child(enemy)
	return enemy


func _strike() -> void:
	await tap_mouse(MOUSE_BUTTON_LEFT)
	await ticks(38)


func _jump_and_strike(pictures: bool) -> void:
	press_key(KEY_SPACE, true)
	await ticks(14)
	press_key(KEY_SPACE, false)
	await tap_mouse(MOUSE_BUTTON_LEFT)
	await ticks(6)
	if pictures:
		await try_picture("dive_air")
	for tick in 60:
		await ticks(1)
		if _player.is_on_floor():
			break
	await ticks(4)
	if pictures:
		await try_picture("dive_land")
	await ticks(60)


## Seen along the handle, the joints and the tip of each finger go around it. If they were
## all on one side of it, the weapon would lie on the hand, not in it.
func _check_grip(character: ThirdPersonCharacter, moment: String, side := ".R") -> void:
	var hand: BoneAttachment3D = _hand_of(character)
	var skeleton: Skeleton3D = hand.get_parent()
	var to_weapon := (hand.get_child(0) as Node3D).transform.affine_inverse()
	to_weapon *= skeleton.get_bone_global_pose(skeleton.find_bone(hand.bone_name)).affine_inverse()
	for finger: String in ["index", "middle", "ring", "pinky"]:
		var angles: Array[float] = []
		var farthest := 0.0
		for place: Vector3 in _joints(skeleton, finger + ".0%d" + side):
			var seen := to_weapon * place
			angles.append(atan2(seen.z, seen.x))
			farthest = maxf(farthest, Vector2(seen.x, seen.z).length())
		angles.sort()
		var gap := angles[0] + TAU - angles[-1]
		for index in angles.size() - 1:
			gap = maxf(gap, angles[index + 1] - angles[index])
		var about := "%s: the %s finger%s" % [moment, finger, side]
		check(gap < PI, "%s goes around it, not open by %d degrees" % [about, rad_to_deg(gap)])
		var far := "%s is close to it, not %.3f m away" % [about, farthest]
		check(farthest < 0.05, far)


## Three joints and the tip.
func _joints(skeleton: Skeleton3D, name: String) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for number in [1, 2, 3]:
		var bone := skeleton.find_bone("DEF-f_" + name % number)
		places.append(skeleton.get_bone_global_pose(bone).origin)
		if number == 3:
			places.append(skeleton.get_bone_global_pose(bone) * Vector3(0.0, 0.025, 0.0))
	return places


## From the front of the hand and from its back.
func _picture_of_hand(name: String, sides: Array[float] = [-1.0, 1.0]) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var before := root.get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.01
	_main.add_child(camera)
	camera.make_current()
	paused = true
	var hand: BoneAttachment3D = _hand_of(_player)
	var place := hand.global_transform.orthonormalized()
	var middle := place * Vector3(0.0, 0.08, 0.0)
	for side in sides:
		var way := place.basis * Vector3(side, 0.0, -0.5)
		camera.look_at_from_position(middle + way * 0.6, middle, place.basis.y)
		camera.reset_physics_interpolation()
		await process_frame
		await save_picture(name + ("_palm" if side < 0.0 else "_back"))
	paused = false
	before.make_current()
	camera.queue_free()


func _hand() -> Node:
	return _hand_of(_player)


func _hand_of(character: ThirdPersonCharacter) -> Node:
	return character.get_node("Model").find_children("*", "BoneAttachment3D", true, false)[0]
