class_name Difficulty
## Easy, or hard: enemies then have more health, do more damage and wait less, and
## a new level does not give the health back. `GameMenu` lets the player choose it.

## How much more health an enemy has, and how much of its warning is left.
const HEALTH := 1.5
const WARNING := 0.7
const DAMAGE := 1

static var is_hard := false


## The enemies that are there change at once.
static func choose(tree: SceneTree, hard: bool) -> void:
	is_hard = hard
	tree.call_group(ThirdPersonCharacter.GROUP, "apply_difficulty")
