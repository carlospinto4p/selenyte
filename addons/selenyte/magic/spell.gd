class_name Spell
extends Resource
## Something to throw at enemies. See `Magic`.

@export var picture: Texture2D
## What flies. Its script is `Fireball`, or extends it.
@export var projectile: PackedScene
@export_range(0, 100, 1, "or_greater") var damage := 2
## The charges it uses.
@export_range(0, 100, 1, "or_greater") var cost := 1
@export_range(1.0, 50.0, 0.5, "or_greater", "suffix:m/s") var speed := 14.0
## How far it flies, and how far away it finds a target by itself.
@export_range(1.0, 100.0, 0.5, "or_greater", "suffix:m") var distance := 16.0
## Everyone this near to where it bursts is hit.
@export_range(0.1, 10.0, 0.1, "suffix:m") var blast := 1.4
@export_range(0.0, 30.0, 0.5, "or_greater", "suffix:m/s") var push := 5.0
## From the start until it flies, then until the next.
@export_range(0.0, 3.0, 0.01, "suffix:s") var contact := 0.14
@export_range(0.0, 5.0, 0.05, "suffix:s") var recovery := 0.35
## An animation of the model.
@export var animation := &"Spell_Simple_Shoot"
