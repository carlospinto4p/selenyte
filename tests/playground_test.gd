extends PlayTest
## The base of the tests in the test scene: it opens it and puts the player in a place.

const SCENE := "res://tests/samples/playground.tscn"
const ENEMY := "res://addons/selenyte/combat/enemy.tscn"

var _main: Node3D
var _player: ThirdPersonCharacter


func _open() -> void:
	_main = await open_scene(SCENE)
	_player = _main.get_node("Character")
	# The ball falls in the middle.
	_main.get_node("Ball").free()
	_put_player(Vector3(0.0, 0.0, 5.0))
	await ticks(5)


## Facing -Z, away from the camera.
func _put_player(place: Vector3) -> void:
	_player.put_at(Transform3D(Basis.IDENTITY, place))
