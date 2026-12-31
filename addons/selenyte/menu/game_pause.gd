class_name GamePause
## Stops the game while a screen is over it, with the mouse free.

static var _turn := 0


static func start(tree: SceneTree) -> void:
	_turn += 1
	tree.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func stop(tree: SceneTree) -> void:
	_turn += 1
	var turn := _turn
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# What closes a screen would also act in the game in this tick, such as B for a roll.
	await tree.physics_frame
	await tree.physics_frame
	if turn == _turn:
		tree.paused = false
