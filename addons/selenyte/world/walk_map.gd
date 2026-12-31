class_name WalkMap
extends NavigationRegion3D
## Where enemies can walk, so that they find a way around walls.
##
## Put one in a level. When the level starts, and after a door moves, it looks at
## everything solid under its parent. Moving platforms are left out. Call `update()`
## after changing the level in another way.

const GROUP := &"walk_maps"

## Makes the map before the game goes on, not in the background. `PlayTest` turns it on, so
## that a fight goes the same way on a busy computer.
static var at_once := false

## The size of who walks. A wider one keeps further from walls and edges.
@export_range(0.25, 3.0, 0.25, "suffix:m") var walker_radius := 0.5
@export_range(0.25, 5.0, 0.25, "suffix:m") var walker_height := 2.0

## Whether it has looked at the level as it is now.
var is_current := false

var _busy := false


func _ready() -> void:
	add_to_group(GROUP)
	# The rest of the level is not ready yet.
	update.call_deferred()


func update() -> void:
	is_current = false
	if _busy:
		return
	_busy = true
	var map := NavigationMesh.new()
	map.agent_radius = walker_radius
	map.agent_height = walker_height
	map.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	map.geometry_collision_mask = 1
	var solids := NavigationMeshSourceGeometryData3D.new()
	var platforms := get_parent().find_children("*", "MovingPlatform", true, false)
	var layers := platforms.map(
		func(platform: MovingPlatform) -> int:
			return platform.collision_layer,
	)
	for platform: MovingPlatform in platforms:
		platform.collision_layer = 0
	NavigationServer3D.parse_source_geometry_data(map, solids, get_parent())
	for index in platforms.size():
		platforms[index].collision_layer = layers[index]
	is_current = true
	if at_once:
		NavigationServer3D.bake_from_source_geometry_data(map, solids)
		_use(map)
	else:
		NavigationServer3D.bake_from_source_geometry_data_async(map, solids, _use.bind(map))


## If the level changed in the meantime, it looks again.
func _use(map: NavigationMesh) -> void:
	_busy = false
	navigation_mesh = map
	if not is_current:
		update()
