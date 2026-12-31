extends PlayTest
## How the figure of the character moves:
##   godot --headless --fixed-fps 60 --path . --script res://tests/character.gd
## In a window, with `run_in_window.sh`, it also saves pictures.

const SCENE := "res://tests/samples/playground.tscn"

var _steps := 0


func test_feet_do_not_slide() -> void:
	var main := await _open()
	var character: ThirdPersonCharacter = main.get_node("Character")
	for gait: Array in [["walk", 3.0, 0.8], ["run", 6.0, 1.2]]:
		press_key(KEY_W, true)
		if gait[0] == "run":
			press_key(KEY_SHIFT, true)
		await ticks(40)
		var slide := await _slide(character, 60)
		print("%s: a foot on the ground slides at %.2f m/s" % [gait[0], slide])
		check(slide < gait[2], "the feet hold the ground in a %s, not %.2f" % [gait[0], slide])
		await _picture(gait[0])
		press_key(KEY_W, false)
		press_key(KEY_SHIFT, false)
		await ticks(30)
	await close_scene(main)


func test_each_step_sounds_once() -> void:
	var main := await _open()
	var animation: CharacterAnimation = main.get_node("Character/Animation")
	_steps = 0
	animation.stepped.connect(
		func() -> void:
			_steps += 1,
	)
	await ticks(60)
	check(_steps == 0, "no step while it stands")
	press_key(KEY_W, true)
	await ticks(120)
	press_key(KEY_W, false)
	# 6 m, less the start, at about 1.7 m a step.
	check(_steps in [3, 4], "2 seconds of walking are 3 or 4 steps, not %d" % _steps)
	await close_scene(main)


func test_stands_jumps_and_lands() -> void:
	var main := await open_scene(SCENE)
	var character: ThirdPersonCharacter = main.get_node("Character")
	await ticks(60)
	var hand := _bone(character, "DEF-hand.L").y
	check(hand < 1.0, "it stands with its hands down, not at %.2f" % hand)
	var hips := _bone(character, "DEF-hips").y
	await _picture("stand")
	press_key(KEY_SPACE, true)
	await ticks(25)
	press_key(KEY_SPACE, false)
	var knees := _bone(character, "DEF-foot.L").y - _bone(character, "DEF-foot.R").y
	check(absf(knees) > 0.15, "it lifts a leg in the air, by %.2f" % knees)
	await _picture("jump")
	var lowest := hips
	var pictured := false
	for tick in 60:
		await ticks(1)
		if character.is_on_floor():
			lowest = minf(lowest, _bone(character, "DEF-hips").y)
			if lowest < hips - 0.1 and not pictured:
				pictured = true
				await _picture("land")
	check(lowest < hips - 0.1, "it bends when it lands, by %.2f" % (hips - lowest))
	await ticks(60)
	check(absf(_bone(character, "DEF-hips").y - hips) < 0.03, "and stands up again")
	await close_scene(main)


func test_a_paused_game_shows_it_standing() -> void:
	paused = true
	var character: ThirdPersonCharacter = (
		load("res://addons/selenyte/third_person_character.tscn").instantiate()
	)
	root.add_child(character)
	await ticks(2)
	var hand := _bone(character, "DEF-hand.L").y
	check(hand < 1.0, "its hands are down from the start, not at %.2f" % hand)
	paused = false
	await close_scene(character)


func test_a_still_model_has_steps_too() -> void:
	var main := await _open()
	var character: ThirdPersonCharacter = main.get_node("Character")
	character.get_node("Model/Mannequin").free()
	press_key(KEY_W, true)
	check(await hears(character.get_node("Sounds/Step"), 60), "a step sounds")
	press_key(KEY_W, false)
	await close_scene(main)


func _open() -> Node:
	var main := await open_scene(SCENE)
	main.get_node("Character").position = Vector3(3.0, 0.0, 10.0)
	await ticks(5)
	return main


## How fast the lower foot moves over the ground, in the middle of its contact.
func _slide(character: ThirdPersonCharacter, count: int) -> float:
	var speeds: Array[float] = []
	var before := { }
	for tick in count:
		await ticks(1)
		for name: String in ["DEF-toe.L", "DEF-toe.R"]:
			var now := _bone(character, name)
			if before.has(name) and now.y < 0.04 and before[name].y < 0.04:
				speeds.append(
					Vector2(now.x - before[name].x, now.z - before[name].z).length() * 60.0
				)
			before[name] = now
	check(speeds.size() > 5, "a foot is on the ground")
	speeds.sort()
	return speeds[speeds.size() / 2] if speeds else INF


func _bone(character: ThirdPersonCharacter, name: String) -> Vector3:
	var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))
	).origin


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)


func test_run_does_nothing_in_the_air() -> void:
	var main := await open_scene("res://tests/samples/playground.tscn")
	var character: ThirdPersonCharacter = main.get_node("Character")
	main.get_node("Ball").free()
	for runs: bool in [false, true]:
		character.global_position = Vector3(0.0, 0.0, 9.0)
		character.reset_physics_interpolation()
		await ticks(5)
		press_key(KEY_SHIFT, runs)
		press_key(KEY_W, true)
		await ticks(25)
		press_key(KEY_SPACE, true)
		await ticks(5)
		press_key(KEY_SPACE, false)
		var speed := Vector2(character.velocity.x, character.velocity.z).length()
		press_key(KEY_SHIFT, not runs)
		await ticks(20)
		check(not character.is_on_floor(), "it is still in the air")
		var later := Vector2(character.velocity.x, character.velocity.z).length()
		check(absf(later - speed) < 0.1, "from %.1f m/s it goes at %.1f m/s" % [speed, later])
		await ticks(40)
		later = Vector2(character.velocity.x, character.velocity.z).length()
		check(absf(later - speed) > 2.0, "on the ground it changes again")
		press_key(KEY_W, false)
		press_key(KEY_SHIFT, false)
		await ticks(20)
	await close_scene(main)
