class_name CharacterAnimation
extends Node
## Moves the model of the character it is a child of: it stands, walks, runs,
## jumps, lands, rolls, hits, is hit and falls down.
##
## It uses the first `AnimationPlayer` under the character's `Model` node. For a
## model of your own, put the names of its animations here. A model without an
## `AnimationPlayer` just does not move its limbs. One that lacks an animation for the
## fights gives a warning when it is needed.

## A foot touches the ground.
signal stepped

## Where in the cycle each foot touches the ground, for a walk and a run alike.
const FOOTFALLS: Array[float] = [0.08, 0.58]
## How deep into the landing its lowest pose is.
const LOWEST_LANDING := 0.15
## From the bone of the head to its middle, in metres.
const HEAD_MIDDLE := 0.1
## From the wrist to the palm, in metres.
const PALM := 0.1
## Out of the camera's view, it moves the model only in one of this many frames.
const SELDOM := 4
## How far the middle of a character is outside the view when nothing of it is in it,
## also of a large one with a sword, in metres.
const VIEW_MARGIN := 3.0
## Where the dive of the weapon it holds is, among its animations.
const WEAPON := &"weapon"
const DIVE := &"weapon/dive"

@export var idle := &"Idle"
@export var walk := &"Walk"
@export var run := &"Jog_Fwd"
@export var jump := &"Jump"
@export var land := &"Jump_Land"
@export_group("Combat")
## The blows, in turn. The model needs these only to fight.
@export var blows: Array[StringName] = [&"Punch_Jab", &"Punch_Cross"]
## Where in a blow it starts, to skip a slow start, and how fast it goes.
@export_range(0.0, 3.0, 0.01, "suffix:s") var blow_start := 0.1
@export_range(0.1, 5.0, 0.05) var blow_speed := 1.4
## Where in a blow the arm is furthest back. It waits there while an enemy warns.
@export_range(0.0, 3.0, 0.01, "suffix:s") var blow_hold := 0.12
## How far the upper body turns for that in each of the `blows`, in degrees, to bring
## the arm further back. More than 0 for a blow of the left arm, less for the right.
@export var blow_turns: Array[float] = [55.0, -55.0]
@export var roll := &"Roll"
@export var pain := &"Hit_Chest"
@export var fall := &"Death01"
## Blows and pain move only this bone and what hangs from it, so the legs go on.
@export var upper_body := &"DEF-spine.001"
## The bone of the head, at its lower end.
@export var head := &"DEF-head"
## The bone of the hand that holds a weapon.
@export var hand := &"DEF-hand.R"
## The bone of the hand that throws spells.
@export var casting_hand := &"DEF-hand.L"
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
var _parts := AnimationNodeBlendTree.new()
var _action := &""
var _action_time := 0.0
var _action_speed := 1.0
var _acting := 0.0
var _next_blow := 0
# The arm is back, and the blow is still to come.
var _winds := false
# The blow does not start before this place in it, where the warning left the arm.
var _drawn := 0.0
var _turned := 0.0
# How much of the action the legs do too: all of it while it stands still.
var _whole := 0.0
var _has_legs := false
var _weapon: Weapon
var _armed := 0.0
var _fallen := 0.0
var _rolled := 0.0
var _rolling := 0.0
# From the root of the animations. A game can put another figure there, with the same bones.
var _skeleton_path := NodePath()
var _flash := StandardMaterial3D.new()
var _flash_left := 0.0
# The time since the model last moved.
var _waited := 0.0
# In which of the `SELDOM` frames it moves, so that not all do in the same one.
var _turn := 0
# The animations it has warned about.
var _missing: Array[StringName] = []

static var _next_turn := 0

@onready var _character: ThirdPersonCharacter = get_parent()


func _ready() -> void:
	_turn = _next_turn
	_next_turn = (_next_turn + 1) % SELDOM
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
	_find_skeleton()
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_connect_combat.call_deferred()
	_character.landed.connect(
		func() -> void:
			_landing = landing_amount,
	)
	# The first pose, also in a game that starts paused.
	_process(0.0)


func _process(delta: float) -> void:
	if not is_animating():
		return
	_walk(delta)
	_waited += delta
	var is_turn := Engine.get_process_frames() % SELDOM == _turn
	if delta == 0.0 or is_turn or _is_in_view():
		_move_model(_waited)
		_waited = 0.0


## Its steps sound at the right time, seen or not.
func _walk(delta: float) -> void:
	var speed := _speed()
	var before := _phase
	_phase += speed / lerpf(walk_stride, run_stride, _run_part(speed)) * delta
	var on_foot := _character.is_on_floor() and _rolling == 0.0
	for footfall in FOOTFALLS:
		if on_foot and before < footfall and _phase >= footfall:
			stepped.emit()
	_phase = fmod(_phase, 1.0)


## Without a camera, everything counts as seen.
func _is_in_view() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var middle := _character.middle()
	for plane in camera.get_frustum():
		if plane.distance_to(middle) > VIEW_MARGIN:
			return false
	return true


func _move_model(delta: float) -> void:
	var speed := _speed()
	var flies := not _character.is_on_floor() and delta > 0.0
	_moving = move_toward(_moving, 1.0 if speed > 0.1 else 0.0, 6.0 * delta)
	_flying = move_toward(_flying, 1.0 if flies else 0.0, 8.0 * delta)
	_landing = move_toward(_landing, 0.0, landing_recovery * landing_amount * delta)

	_tree["parameters/walk_time/seek_request"] = _phase * _length(walk)
	_tree["parameters/run_time/seek_request"] = _phase * _length(run)
	_tree["parameters/land_time/seek_request"] = LOWEST_LANDING * _length(land)
	_tree["parameters/gait/blend_amount"] = _run_part(speed)
	_tree["parameters/moving/blend_amount"] = smoothstep(0.0, 1.0, _moving)
	_tree["parameters/landing/blend_amount"] = _landing
	_tree["parameters/flying/blend_amount"] = smoothstep(0.0, 1.0, _flying)
	_animate_combat(delta)
	_tree.advance(delta)
	_aim_upper_body()


func _speed() -> float:
	return Vector2(_character.velocity.x, _character.velocity.z).length()


func is_animating() -> bool:
	return is_instance_valid(_player)


## Plays an animation over the upper body, once. With `has_legs`, the legs take part
## while the character stands still.
func act(animation: StringName, from := 0.0, speed := 1.0, has_legs := false) -> void:
	if not _has(animation):
		return
	for name: String in ["action", "whole_action"]:
		(_parts.get_node(name) as AnimationNodeAnimation).animation = animation
	_has_legs = has_legs
	_whole = 1.0 if _moves_legs() else 0.0
	_action = animation
	_action_time = from
	_action_speed = speed
	_winds = false
	_drawn = 0.0


## Whether the model has an animation. Without it, it warns once. A model that does not
## move at all needs none.
func _has(animation: StringName) -> bool:
	if not is_animating():
		return false
	if _player.has_animation(animation):
		return true
	if animation not in _missing:
		_missing.append(animation)
		push_warning("There is no animation %s, so it is not shown." % animation)
	return false


## The middle of the head, seen from the character. Without such a bone, it is its origin.
func head_place() -> Vector3:
	return _place_of(head, HEAD_MIDDLE)


## The palm that throws spells, in the same way.
func casting_place() -> Vector3:
	return _place_of(casting_hand, PALM)


func _place_of(name: StringName, along: float) -> Vector3:
	if not is_animating() or _skeleton_path.is_empty():
		return Vector3.ZERO
	var skeleton: Skeleton3D = _player.get_node(_player.root_node).get_node(_skeleton_path)
	var bone := skeleton.find_bone(name)
	if bone == -1:
		return Vector3.ZERO
	var place := skeleton.get_bone_global_pose(bone) * Vector3(0.0, along, 0.0)
	return _character.global_transform.affine_inverse() * skeleton.global_transform * place


## Covers the model in a colour for a moment.
func flash(color: Color, time: float) -> void:
	_flash.albedo_color = color
	_flash_left = time
	_cover_with(_flash)


func _connect_combat() -> void:
	_character.attack.wound_up.connect(
		func() -> void:
			_start_blow(0.0)
			_winds = true,
	)
	_character.attack.swung.connect(
		func() -> void:
			var warned := _winds
			_start_blow(_weapon.blow_start if _weapon else blow_start)
			_drawn = _hold() if warned else 0.0
			_next_blow += 1,
	)
	_character.attack.dived.connect(
		func() -> void:
			act(DIVE, 0.0, 1.0, true),
	)
	if _character.magic:
		_character.magic.cast_started.connect(
			func() -> void:
				act(_character.magic.spell.animation),
		)
	if _character.inventory:
		_character.inventory.changed.connect(_take_weapon)
		_take_weapon()
	_character.health.hurt.connect(
		func() -> void:
			flash(Color(1.0, 1.0, 1.0, 0.7), 0.12)
			if not _character.is_steady:
				act(pain),
	)
	_character.rolled.connect(
		func() -> void:
			_rolled = 0.0
			_has(roll),
	)
	_character.health.died.connect(
		func() -> void:
			flash(Color(1.0, 1.0, 1.0, 0.7), 0.12)
			_has(fall),
	)


func _start_blow(from: float) -> void:
	if _weapon:
		_next_blow %= _weapon.blows.size()
		act(_weapon.blows[_next_blow], from, _weapon.blow_speed, true)
	else:
		_next_blow %= blows.size()
		act(blows[_next_blow], from, blow_speed)


func _hold() -> float:
	return _weapon.blow_hold if _weapon else blow_hold


func _animate_combat(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_cover_with(null)

	var turn := 0.0
	if _winds and _weapon == null and _next_blow < blow_turns.size():
		turn = deg_to_rad(blow_turns[_next_blow])
	_turned = move_toward(_turned, turn, (8.0 if _winds else 14.0) * delta)
	_action_time += delta * _action_speed
	if _action == DIVE and _character.attack.is_diving():
		_action_time = minf(_action_time, _weapon.dive_hold)
	if _winds:
		_action_time = minf(_action_time, _hold())
		if not _character.attack.is_winding_up(): # Something stopped the blow.
			_winds = false
			_action = &""
	var acts := _action != &"" and _action_time < _length(_action) - 0.15
	_acting = move_toward(_acting, 1.0 if acts else 0.0, (20.0 if acts else 6.0) * delta)
	if _action:
		var time := _action_place()
		_tree["parameters/action_time/seek_request"] = time
		_tree["parameters/whole_action_time/seek_request"] = time
	_whole = move_toward(_whole, 1.0 if _moves_legs() else 0.0, 8.0 * delta)
	_tree["parameters/acting/blend_amount"] = _acting
	_tree["parameters/whole/blend_amount"] = _acting * _whole
	_armed = move_toward(_armed, 1.0 if _weapon else 0.0, 6.0 * delta)
	_tree["parameters/armed/blend_amount"] = _armed
	_tree["parameters/holding/blend_amount"] = _armed

	# The roll takes a little longer than the way it covers, to stand up again.
	var rolls := _character.is_rolling()
	_rolled = _rolled + delta if rolls or _rolling > 0.0 else 0.0
	_rolling = move_toward(_rolling, 1.0 if rolls else 0.0, (15.0 if rolls else 5.0) * delta)
	if _player.has_animation(roll):
		var part := minf(_rolled / (_character.roll_time + 0.2), 0.99)
		_tree["parameters/roll_time/seek_request"] = part * _length(roll)
		_tree["parameters/rolling/blend_amount"] = _rolling

	var dead := _character.is_node_ready() and _character.health.is_dead()
	_fallen = _fallen + delta if dead else 0.0
	if _player.has_animation(fall):
		_tree["parameters/fall_time/seek_request"] = minf(_fallen, _length(fall) - 0.01)
		_tree["parameters/falling/blend_amount"] = minf(_fallen * 8.0, 1.0)


## Where in the action it is now.
func _action_place() -> float:
	return minf(maxf(_action_time, _drawn), _length(_action) - 0.01)


func _moves_legs() -> bool:
	if not _has_legs:
		return false
	var still := Vector2(_character.velocity.x, _character.velocity.z).length() < 0.1
	return _character.attack.is_diving() or (still and _character.is_on_floor())


## Stands and holds its fingers as the weapon in its hand needs.
func _take_weapon() -> void:
	if _weapon == _character.inventory.held:
		return
	_weapon = _character.inventory.held
	_action = &""
	_acting = 0.0
	if _player.has_animation_library(WEAPON):
		_player.remove_animation_library(WEAPON)
	if _weapon == null:
		return
	if _weapon.dive:
		var library := AnimationLibrary.new()
		library.add_animation(&"dive", _weapon.dive)
		_player.add_animation_library(WEAPON, library)
	if _has(_weapon.stance):
		for name: String in ["guard", "grip"]:
			(_parts.get_node(name) as AnimationNodeAnimation).animation = _weapon.stance


func _cover_with(material: Material) -> void:
	for mesh: MeshInstance3D in _character.get_node("Model").find_children(
		"*",
		"MeshInstance3D",
		true,
		false,
	):
		mesh.material_overlay = material


func _find_skeleton() -> void:
	var model := _player.get_node(_player.root_node)
	for skeleton: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if skeleton.find_bone(upper_body) != -1:
			_skeleton_path = model.get_path_to(skeleton)
			return


## A blow on the upper body alone was made for hips that lean and turn with it. The legs
## go on with their own hips, so this puts the upper body where the blow has it.
func _aim_upper_body() -> void:
	var part := _acting * (1.0 - _whole) * (1.0 - _rolling) * (0.0 if _fallen else 1.0)
	if _action == &"" or part == 0.0 or _skeleton_path.is_empty():
		return
	var skeleton: Skeleton3D = _player.get_node(_player.root_node).get_node(_skeleton_path)
	var top := skeleton.find_bone(upper_body)
	var above := skeleton.get_bone_parent(top)
	if above == -1:
		return
	var animation := _player.get_animation(_action)
	var time := _action_place()
	var aimed := Quaternion.IDENTITY
	var bone := top
	while bone != -1:
		var path := NodePath("%s:%s" % [_skeleton_path, skeleton.get_bone_name(bone)])
		var track := animation.find_track(path, Animation.TYPE_ROTATION_3D)
		if track == -1:
			aimed = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * aimed
		else:
			aimed = animation.rotation_track_interpolate(track, time) * aimed
		bone = skeleton.get_bone_parent(bone)
	aimed = Quaternion(Vector3.UP, _turned) * aimed
	var hips := skeleton.get_bone_global_pose(above).basis.get_rotation_quaternion()
	var now := skeleton.get_bone_pose_rotation(top)
	skeleton.set_bone_pose_rotation(top, now.slerp(hips.inverse() * aimed, part))


## How much of the run to mix into the walk, 0 to 1, so that a cycle covers its
## ground in the time between theirs: speed = stride / time.
func _run_part(speed: float) -> float:
	var stride := run_stride - walk_stride
	var time := _length(run) - _length(walk)
	return clampf((speed * _length(walk) - walk_stride) / (stride - speed * time), 0.0, 1.0)


func _length(animation: StringName) -> float:
	return _player.get_animation(animation).length


## idle, or the stance with a weapon, or walk mixed with run, then the landing over
## it, then the jump, then a blow or pain on the upper body or on all of it, then the
## roll, then the fall when it dies, and always the fingers around a weapon.
func _make_tree() -> void:
	var animations := {
		"idle": idle,
		"walk": walk,
		"run": run,
		"jump": jump,
		"land": land,
		"action": pain,
		"whole_action": pain,
		"guard": idle,
		"grip": idle,
		"roll": roll,
		"fall": fall,
	}
	for name: String in animations:
		var node := AnimationNodeAnimation.new()
		node.animation = animations[name] if _player.has_animation(animations[name]) else idle
		_parts.add_node(name, node)
	for name: String in ["walk", "run", "land", "action", "whole_action", "roll", "fall"]:
		_parts.add_node(name + "_time", AnimationNodeTimeSeek.new())
		_parts.connect_node(name + "_time", 0, name)
	for mix: Array in [
		["gait", "walk_time", "run_time"],
		["armed", "idle", "guard"],
		["moving", "armed", "gait"],
		["landing", "moving", "land_time"],
		["flying", "landing", "jump"],
		["acting", "flying", "action_time"],
		["whole", "acting", "whole_action_time"],
		["rolling", "whole", "roll_time"],
		["falling", "rolling", "fall_time"],
		["holding", "falling", "grip"],
	]:
		_parts.add_node(mix[0], AnimationNodeBlend2.new())
		_parts.connect_node(mix[0], 0, mix[1])
		_parts.connect_node(mix[0], 1, mix[2])
	_parts.connect_node("output", 0, "holding")
	_limit_to(_parts.get_node("acting"), upper_body, true)
	_limit_to(_parts.get_node("holding"), hand, false)

	_tree = AnimationTree.new()
	_tree.tree_root = _parts
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_player)
	_tree.active = true


## Only what hangs from a bone moves, and the bone too or not. Without that bone in
## the model, everything does.
func _limit_to(node: AnimationNode, top_name: StringName, with_top: bool) -> void:
	var animation := _player.get_animation(idle)
	var model := _player.get_node(_player.root_node)
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		var skeleton := model.get_node_or_null(NodePath(path.get_concatenated_names()))
		if not skeleton is Skeleton3D or path.get_subname_count() == 0:
			continue
		var bone: int = skeleton.find_bone(path.get_subname(0))
		var top: int = skeleton.find_bone(top_name)
		if bone == top and not with_top:
			continue
		while bone != -1 and bone != top:
			bone = skeleton.get_bone_parent(bone)
		if bone != -1:
			node.set_filter_path(path, true)
			node.filter_enabled = true
