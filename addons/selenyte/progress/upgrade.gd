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
