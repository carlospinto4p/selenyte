class_name Item
extends Resource
## Something a character can carry. Save each one as a `.tres` file: a saved game
## remembers it by its file.

@export var picture: Texture2D
## What a `Pickup` shows, and what the hand holds. Its origin is where the hand
## grips it, and it points up.
@export var model: PackedScene
## The health it gives back. It is used up by that. 0 for an item that does not.
@export_range(0, 100, 1, "or_greater") var heals := 0
