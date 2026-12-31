class_name Upgrade
extends Resource
## Something a character gets better at. Save each one as a `.tres` file: a saved
## game remembers it by its file.

@export var picture: Texture2D
## What the player reads under the picture, such as `+1`.
@export var text := "+1"
## The value it raises: the node it is in, from the character, and its name.
@export var node := ^"."
@export var property: StringName
@export var amount := 1.0
## The value to show for it on the stats page, if it is not `property` itself.
@export var shown: StringName


## Its value now, for the stats page.
func value(character: ThirdPersonCharacter) -> String:
	var now: float = character.get_node(node).get(shown if shown else property)
	return String.num(now, 1).trim_suffix(".0")
