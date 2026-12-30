class_name CharacterAnimation
extends Node
## Moves the model of the character it is a child of: it stands, walks, runs,
## jumps and lands.
##
## It uses the first `AnimationPlayer` under the character's `Model` node. For a
## model of your own, put the names of its animations here. A model without an
## `AnimationPlayer` just does not move its limbs.

## A foot touches the ground.
signal stepped

## Where in the cycle each foot touches the ground, for a walk and a run alike.
const FOOTFALLS: Array[float] = [0.08, 0.58]
## How deep into the landing its lowest pose is.
const LOWEST_LANDING := 0.15

@export var idle := &"Idle"
@export var walk := &"Walk"
@export var run := &"Jog_Fwd"
@export var jump := &"Jump"
@export var land := &"Jump_Land"
@export_group("Strides")
## The ground one cycle of the walk covers, two steps, when no foot slides.
@export_range(0.1, 10.0, 0.01, "suffix:m") var walk_stride := 1.47
@export_range(0.1, 10.0, 0.01, "suffix:m") var run_stride := 5.46
@export_group("Landing")
## How much of the landing shows, and how fast the legs straighten after it.
@export_range(0.0, 1.0, 0.05) var landing_amount := 0.5
@export_range(0.1, 20.0, 0.1) var landing_recovery := 3.0

var _player: AnimationPlayer
var _tree: AnimationTree
var _phase := 0.0
var _moving := 0.0
var _flying := 0.0
var _landing := 0.0

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	var players := _character.get_node("Model").find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	_player = players[0]
	for animation: StringName in [idle, walk, run, jump, land]:
		if not _player.has_animation(animation):
			push_warning("The model has no animation %s, so it stays still." % animation)
			_player = null
			return
	_make_tree()
	_character.landed.connect(
		func() -> void:
			_landing = landing_amount,
	)
	# The first pose, also in a game that starts paused.
	_process(0.0)


func _process(delta: float) -> void:
	if not is_animating():
		return
	var speed := Vector2(_character.velocity.x, _character.velocity.z).length()
	var flies := not _character.is_on_floor() and delta > 0.0
	_moving = move_toward(_moving, 1.0 if speed > 0.1 else 0.0, 6.0 * delta)
	_flying = move_toward(_flying, 1.0 if flies else 0.0, 8.0 * delta)
	_landing = move_toward(_landing, 0.0, landing_recovery * landing_amount * delta)

	var part := _run_part(speed)
	var before := _phase
	_phase += speed / lerpf(walk_stride, run_stride, part) * delta
	for footfall in FOOTFALLS:
		if before < footfall and _phase >= footfall and _character.is_on_floor():
			stepped.emit()
	_phase = fmod(_phase, 1.0)

	_tree["parameters/walk_time/seek_request"] = _phase * _length(walk)
	_tree["parameters/run_time/seek_request"] = _phase * _length(run)
	_tree["parameters/land_time/seek_request"] = LOWEST_LANDING * _length(land)
	_tree["parameters/gait/blend_amount"] = part
	_tree["parameters/moving/blend_amount"] = smoothstep(0.0, 1.0, _moving)
	_tree["parameters/landing/blend_amount"] = _landing
	_tree["parameters/flying/blend_amount"] = smoothstep(0.0, 1.0, _flying)
	_tree.advance(delta)


func is_animating() -> bool:
	return is_instance_valid(_player)


## How much of the run to mix into the walk, 0 to 1, so that a cycle covers its
## ground in the time between theirs: speed = stride / time.
func _run_part(speed: float) -> float:
	var stride := run_stride - walk_stride
	var time := _length(run) - _length(walk)
	return clampf((speed * _length(walk) - walk_stride) / (stride - speed * time), 0.0, 1.0)


func _length(animation: StringName) -> float:
	return _player.get_animation(animation).length


## idle, or walk mixed with run, then the landing over it, then the jump.
func _make_tree() -> void:
	var parts := AnimationNodeBlendTree.new()
	for animation: StringName in [idle, walk, run, jump, land]:
		var node := AnimationNodeAnimation.new()
		node.animation = animation
		parts.add_node(animation, node)
	for pair: Array in [["walk_time", walk], ["run_time", run], ["land_time", land]]:
		parts.add_node(pair[0], AnimationNodeTimeSeek.new())
		parts.connect_node(pair[0], 0, pair[1])
	for mix: Array in [
		["gait", "walk_time", "run_time"],
		["moving", idle, "gait"],
		["landing", "moving", "land_time"],
		["flying", "landing", jump],
	]:
		parts.add_node(mix[0], AnimationNodeBlend2.new())
		parts.connect_node(mix[0], 0, mix[1])
		parts.connect_node(mix[0], 1, mix[2])
	parts.connect_node("output", 0, "flying")

	_tree = AnimationTree.new()
	_tree.tree_root = parts
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_player)
	_tree.active = true
