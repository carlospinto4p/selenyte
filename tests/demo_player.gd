extends PlayTest
## The base of the two tests of the demo: it walks, jumps and fights with the keyboard.

const DEMO := "res://demo/main.tscn"


## Opens the demo and chooses Play. The enemies would disturb most of the tests.
func _open_game(with_enemies := false) -> Node:
	var game := await open_scene(DEMO)
	if not with_enemies:
		for enemy in game.get_node("Level/Enemies").get_children():
			enemy.free()
	check(game.get_node("Menu").visible, "the demo starts with its menu")
	await tap_key(KEY_ENTER)
	check(not game.get_node("Menu").visible, "Enter chooses Play")
	return game


## Runs straight to a place, by turning the camera to it and holding W. With
## `jump`, it jumps at the edge of what it stands on.
func _run_to(game: Node, place: Vector3, jump := false) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	var level: Node = game.get_node("Level")
	press_key(KEY_SHIFT, true)
	press_key(KEY_W, true)
	for tick in 300:
		if game.get_node("Level") != level: # Through the exit.
			press_key(KEY_W, false)
			press_key(KEY_SHIFT, false)
			return
		var way := place - character.position
		way.y = 0.0
		if way.length() < 0.4 and character.is_on_floor():
			break
		if way.length() < 0.4 or game.state in [game.State.WON, game.State.LOST]:
			press_key(KEY_W, false)
			if not character.is_on_floor():
				await ticks(1)
				continue
			break
		camera.turn(Vector2(angle_difference(atan2(-way.x, -way.z), camera.rotation.y), 0.0))
		if jump and character.is_on_floor() and _at_an_edge(character, way.normalized()):
			press_key(KEY_SPACE, true)
			jump = false
		await ticks(1)
	press_key(KEY_SPACE, false)
	press_key(KEY_W, false)
	press_key(KEY_SHIFT, false)
	await ticks(20)
	var missed := Vector2(place.x - character.position.x, place.z - character.position.z)
	check(missed.length() < 1.5, "it gets to %s, not %s" % [place, character.position])


func _wait_for(platform: MovingPlatform, amount: float) -> void:
	for tick in 600:
		if platform.amount == amount:
			return
		await ticks(1)
	check(false, "the platform never gets to %.0f" % amount)


## Walks up to an enemy and hits it with the mouse button until it falls. Another one that
## comes near first is hit first.
func _fight(game: Node, name: String) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	var enemy: Enemy = game.get_node("Level/Enemies/" + name)
	for tick in 600:
		var way := enemy.global_position - character.global_position
		for other in character.opponents():
			var other_way := other.global_position - character.global_position
			if other_way.length() < minf(way.length(), 2.5):
				way = other_way
		way.y = 0.0
		camera.turn(Vector2(angle_difference(atan2(-way.x, -way.z), camera.rotation.y), 0.0))
		press_key(KEY_W, way.length() > 1.3)
		press_mouse(MOUSE_BUTTON_LEFT, way.length() < 1.7 and tick % 4 < 2)
		await ticks(1)
		if enemy.health.is_dead():
			break
	press_key(KEY_W, false)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	await _picture("fight_" + name.to_lower())
	check(enemy.health.is_dead(), "the enemy %s is defeated" % name)
	await ticks(20)
	if character.experience.choices:
		await ticks(90)
		await _picture("upgrade_" + name.to_lower())
		await tap_key(KEY_ENTER)
		await ticks(3)
		check(character.experience.choices == 0 and not paused, "an upgrade is chosen")


## Throws fire from afar, strikes from near, and rolls away from what is coming.
func _fight_boss(game: Node) -> void:
	var character: ThirdPersonCharacter = game.get_node("Character")
	var camera: FollowCamera = game.get_node("Camera")
	var boss: Boss = game.get_node("Level/Enemies/Boss")
	var start := game.time_left as float
	var seen := false
	for tick in 3600:
		var way := boss.global_position - character.global_position
		way.y = 0.0
		var far := way.length()
		camera.turn(Vector2(angle_difference(atan2(-way.x, -way.z), camera.rotation.y), 0.0))
		var danger := boss.attack.is_diving() and far < 4.0
		if boss.attack._step == Attack.Step.WINDUP and boss.attack._left < 0.15 and far < 3.2:
			danger = true
		for ball: Fireball in get_nodes_in_group(Fireball.GROUP):
			if ball._caster == boss and ball._left > 0.0:
				danger = danger or ball.global_position.distance_to(character.middle()) < 3.0
		press_key(KEY_W, far > 1.6)
		press_key(KEY_E, far > 4.0 and tick % 4 < 2)
		press_mouse(MOUSE_BUTTON_RIGHT, danger and tick % 4 < 2)
		press_mouse(MOUSE_BUTTON_LEFT, not danger and far < 2.4 and tick % 4 < 2)
		await ticks(1)
		if not seen and boss.is_fighting():
			seen = true
			await ticks(1)
			check(game.get_node("Screen/Boss").visible, "its health is shown")
			await _picture("boss")
		if boss.health.is_dead() or game.state != game.State.PLAYING:
			break
	for key: Key in [KEY_W, KEY_E]:
		press_key(key, false)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	press_mouse(MOUSE_BUTTON_RIGHT, false)
	print("The boss: %.0f s, %d left" % [start - game.time_left, boss.health.current])
	check(boss.health.is_dead(), "the boss is defeated")
	await ticks(20)
	await _picture("boss_falls")
	while character.experience.choices:
		await ticks(90)
		await tap_key(KEY_ENTER)
		await ticks(3)


func _at_an_edge(character: ThirdPersonCharacter, way: Vector3) -> bool:
	var from := character.position + way * 0.4 + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0)
	ray.exclude = [character.get_rid()]
	return character.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _picture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await save_picture(name)
