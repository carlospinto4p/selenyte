extends SceneTree
## Makes the animation of a strike from the air, which the free pack does not have,
## from poses of the figure:
##   godot --headless --path . --script res://scripts/make_sword_dive.gd
##
## The sword is held over the head until `HOLD`, and comes down when it lands.

const FIGURE := "res://addons/selenyte/character/mannequin.glb"
const RESULT := "res://addons/selenyte/items/sword_dive.tres"
const HOLD := 0.3
const DOWN := 0.38
const LENGTH := 0.95
## The middle of the left fist, from the wrist: `grip` of `HeldWeapon`, in a mirror.
const FIST := Vector3(0.032, 0.101, 0.0)
## From the right fist to the left one, along the handle.
const BEHIND := 0.095

var _skeleton: Skeleton3D
var _player: AnimationPlayer


func _initialize() -> void:
	var figure: Node = load(FIGURE).instantiate()
	root.add_child(figure)
	await process_frame
	_skeleton = figure.find_children("*", "Skeleton3D")[0]
	_player = figure.find_children("*", "AnimationPlayer")[0]
	var animation := Animation.new()
	animation.length = LENGTH
	var path := String(figure.get_path_to(_skeleton))
	for bone in range(1, _skeleton.get_bone_count()):
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath(path + ":" + _skeleton.get_bone_name(bone)))
	var hips := animation.add_track(Animation.TYPE_POSITION_3D)
	animation.track_set_path(hips, NodePath(path + ":DEF-hips"))

	_take_pose(&"Jump", 0.0)
	_bend(&"DEF-spine.002", -10.0)
	_put_arms(Vector3(0.0, 0.8, 0.6), Vector3(0.3, 0.95, 0.1), Vector3(0.0, 0.8, -0.6))
	_add_keys(animation, [0.0])
	_put_arms(Vector3(0.05, 0.95, 0.3), Vector3(0.4, 0.8, -0.35), Vector3(0.0, 0.25, -0.95))
	_add_keys(animation, [HOLD * 0.7, HOLD])
	_take_pose(&"Jump_Land", 0.12)
	_bend(&"DEF-spine.002", 18.0)
	_put_arms(Vector3(0.2, -0.45, 0.85), Vector3(0.35, -0.6, 0.75), Vector3(0.0, -0.3, 0.95))
	_add_keys(animation, [DOWN, 0.6, LENGTH])
	print("Saved: ", error_string(ResourceSaver.save(animation, RESULT)))
	quit()


## A pose of another animation, with both hands closed.
func _take_pose(animation: StringName, part: float) -> void:
	_player.play(&"Punch_Jab")
	_player.seek(0.0, true)
	var fist := _rotations(".L")
	_player.play(&"Sword_Idle")
	_player.seek(0.0, true)
	fist.merge(_rotations(".R"))
	_player.play(animation)
	_player.seek(part * _player.current_animation_length, true)
	for bone: int in fist:
		_skeleton.set_bone_pose_rotation(bone, fist[bone])


func _rotations(side: String) -> Dictionary:
	var found := { }
	var hand := _skeleton.find_bone("DEF-hand" + side)
	for bone in _skeleton.get_bone_count():
		var name := _skeleton.get_bone_name(bone)
		if bone > hand and name.ends_with(side) and ("DEF-f_" in name or "thumb" in name):
			found[bone] = _skeleton.get_bone_pose_rotation(bone)
	return found


func _bend(bone_name: StringName, degrees: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	var pose := _skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	_turn(bone, Basis(Vector3.RIGHT, deg_to_rad(degrees)) * pose)


## Directions as the figure sees them, which looks along +Z: of the upper arms, the
## lower arms and the blade. Positive X is towards the middle.
func _put_arms(upper: Vector3, lower: Vector3, blade: Vector3) -> void:
	for side: String in [".R", ".L"]:
		var inward := Vector3(1.0 if side == ".R" else -1.0, 1.0, 1.0)
		_aim("DEF-upper_arm" + side, "DEF-forearm" + side, upper * inward)
		_aim("DEF-forearm" + side, "DEF-hand" + side, lower * inward)
		var up := blade.normalized()
		if side == ".L":
			_reach(up)
		_turn(_skeleton.find_bone("DEF-hand" + side), _hold(side, up))


## How a hand is turned to hold a blade that points `up`.
func _hold(side: String, up: Vector3) -> Basis:
	var along := _place_of("DEF-hand" + side) - _place_of("DEF-forearm" + side)
	along = along.slide(up).normalized()
	return Basis(along.cross(up), along, up)


## Moves the left fist around the handle, behind the right one.
func _reach(up: Vector3) -> void:
	var right := _hold(".R", up) * (FIST * Vector3(-1.0, 1.0, 1.0))
	var handle := _place_of("DEF-hand.R") + right - up * BEHIND
	var goal := Vector3.ZERO
	for step in 60:
		for bone: String in ["DEF-forearm.L", "DEF-upper_arm.L"]:
			# The wrist it needs moves with the way the lower arm comes from.
			goal = handle - _hold(".L", up) * FIST
			var from := _place_of(bone)
			var turn := Quaternion(
				(_place_of("DEF-hand.L") - from).normalized(),
				(goal - from).normalized(),
			)
			var index := _skeleton.find_bone(bone)
			var pose := _skeleton.get_bone_global_pose(index).basis.orthonormalized()
			_turn(index, Basis(turn) * pose)
	goal = handle - _hold(".L", up) * FIST
	print("The left fist is %.3f m from the handle" % goal.distance_to(_place_of("DEF-hand.L")))


func _place_of(bone: String) -> Vector3:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin


func _aim(bone_name: String, end_name: String, way: Vector3) -> void:
	var bone := _skeleton.find_bone(bone_name)
	var pose := _skeleton.get_bone_global_pose(bone)
	var end := _skeleton.get_bone_global_pose(_skeleton.find_bone(end_name))
	var turn := Quaternion((end.origin - pose.origin).normalized(), way.normalized())
	_turn(bone, Basis(turn) * pose.basis.orthonormalized())


## Sets how a bone is turned in the figure, not in its parent.
func _turn(bone: int, basis: Basis) -> void:
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
	var local := parent.basis.orthonormalized().inverse() * basis
	_skeleton.set_bone_pose_rotation(bone, local.get_rotation_quaternion())


func _add_keys(animation: Animation, times: Array[float]) -> void:
	for time in times:
		for bone in range(1, _skeleton.get_bone_count()):
			var rotation := _skeleton.get_bone_pose_rotation(bone)
			animation.rotation_track_insert_key(bone - 1, time, rotation)
		var hips := _skeleton.get_bone_pose_position(_skeleton.find_bone("DEF-hips"))
		animation.position_track_insert_key(animation.get_track_count() - 1, time, hips)
