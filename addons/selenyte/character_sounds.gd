class_name CharacterSounds
extends Node3D
## The steps, jumps, landings and blows of the character it is a child of.
##
## Each sound is a player under this node: change its stream for another sound.

## The ground between two steps, walking and running, for a model that does not
## move its feet. For one that does, each step sounds when a foot touches the ground.
@export_range(0.1, 5.0, 0.05, "suffix:m") var walk_stride := 1.3
@export_range(0.1, 5.0, 0.05, "suffix:m") var run_stride := 2.1

var _since_step := 0.0

@onready var _character: ThirdPersonCharacter = get_parent()
@onready var _animation: CharacterAnimation = $"../Animation"
@onready var _step: AudioStreamPlayer3D = $Step
@onready var _jump: AudioStreamPlayer3D = $Jump
@onready var _land: AudioStreamPlayer3D = $Land


func _ready() -> void:
	# Its `attack` and `health` are set when it is ready, after its children.
	await _character.ready
	_character.jumped.connect(_jump.play)
	_character.landed.connect(_land.play)
	_animation.stepped.connect(_step.play)
	_character.rolled.connect(($Roll as AudioStreamPlayer3D).play)
	_character.attack.swung.connect(($Swing as AudioStreamPlayer3D).play)
	_character.attack.dive_landed.connect(($Slam as AudioStreamPlayer3D).play)
	if _character.magic:
		_character.magic.cast_started.connect(($Cast as AudioStreamPlayer3D).play)
	if _character.inventory:
		_character.inventory.used.connect(($Heal as AudioStreamPlayer3D).play.unbind(1))
	_character.health.hurt.connect(($Hit as AudioStreamPlayer3D).play)
	_character.health.died.connect(($Down as AudioStreamPlayer3D).play)


func _physics_process(delta: float) -> void:
	if _animation.is_animating():
		return
	var speed := Vector2(_character.velocity.x, _character.velocity.z).length()
	if not _character.is_on_floor() or speed < 0.1:
		_since_step = 0.0
		return
	_since_step += speed * delta
	var part := inverse_lerp(_character.walk_speed, _character.run_speed, speed)
	if _since_step >= lerpf(walk_stride, run_stride, clampf(part, 0.0, 1.0)):
		_since_step = 0.0
		_step.play()
