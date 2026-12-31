class_name SaveGame
## Saves a game, and brings it back.
##
## A node takes part by being in the group `saved` and having two methods:
## `save_state()`, which returns a Dictionary, and `load_state(state)`. The
## characters, switches, doors, platforms and checkpoints of Selenyte do.
##
## `capture` and `restore` do it in memory, which also starts a level again.
## `write` and `read` keep it in a file.

const GROUP := &"saved"

## `PlayTest` changes it, to leave the player's alone.
static var path := "user://save.dat"
## Raise it in a game whose older saved games no longer fit. They are then not used.
## Set it before the menu is ready, such as in `_init` of the main scene.
static var version := 1
## Whether the last `write` failed. A `Checkpoint` then does not say "Saved".
static var failed := false


## The state of `root` and everything in it.
static func capture(root: Node) -> Dictionary:
	var data := { }
	for node in root.get_tree().get_nodes_in_group(GROUP):
		if node == root or root.is_ancestor_of(node):
			data[String(root.get_path_to(node))] = node.save_state()
	return data


## Puts it back. What is no longer in the game is left out.
static func restore(root: Node, data: Dictionary) -> void:
	for place: String in data:
		var node := root.get_node_or_null(place)
		if node and node.is_in_group(GROUP) and data[place] is Dictionary:
			node.load_state(data[place])


static func exists() -> bool:
	return not read().is_empty()


## Writes a new file first, so that the old one is safe until this one is whole.
static func write(data: Dictionary) -> bool:
	var problem := _write(data)
	failed = not problem.is_empty()
	if failed:
		push_warning("The game is not saved: " + problem)
	return not failed


## Empty if there is no saved game, or if its file is damaged or of another version.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return { }
	var all := FileAccess.get_file_as_bytes(path)
	var bytes := all.slice(32)
	if bytes.is_empty() or _checksum(bytes) != all.slice(0, 32):
		push_warning("The saved game is damaged, so it is not used: " + path)
		return { }
	var data: Variant = bytes_to_var(bytes)
	if not data is Array or data.size() != 2 or not data[0] is int or not _is_whole(data[1]):
		push_warning("The saved game is not one of this game, so it is not used: " + path)
		return { }
	return data[1] if data[0] == version else { }


## What a state has under `key`, for `load_state`. It is `otherwise` if it is missing or of
## another type, such as in a file that someone changed.
static func value(state: Dictionary, key: String, otherwise: Variant) -> Variant:
	var found: Variant = state.get(key)
	return found if typeof(found) == typeof(otherwise) else otherwise


static func erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## What went wrong, or nothing.
static func _write(data: Dictionary) -> String:
	var bytes := var_to_bytes([version, data])
	bytes = _checksum(bytes) + bytes
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return error_string(FileAccess.get_open_error())
	file.store_buffer(bytes)
	file.close()
	# A full disk may give no error until the file is closed.
	if FileAccess.get_file_as_bytes(path + ".new") != bytes:
		return "the new file is not whole"
	var error := DirAccess.rename_absolute(path + ".new", path)
	return error_string(error) if error else ""


## Whether it has a state for each place, as `capture` makes it.
static func _is_whole(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for place: Variant in data:
		if not place is String or not data[place] is Dictionary:
			return false
	return true


static func _checksum(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()
