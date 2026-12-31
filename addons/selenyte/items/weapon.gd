class_name Weapon
extends Item
## An item to hold and fight with. While a character holds it, its `Attack` uses
## these numbers in place of its own.

@export_range(0, 100, 1, "or_greater") var damage := 2
@export_range(0.1, 10.0, 0.05, "or_greater", "suffix:m") var reach := 2.0
## From the start of the blow to the hit, then until the next.
@export_range(0.0, 3.0, 0.01, "suffix:s") var contact := 0.17
@export_range(0.0, 5.0, 0.05, "suffix:s") var recovery := 0.5
@export_group("Dive")
## The damage of an attack in the air, which strikes everyone around where it
## lands. 0 for a weapon without one.
@export_range(0, 100, 1, "or_greater") var dive_damage := 3
@export_range(0.1, 10.0, 0.05, "or_greater", "suffix:m") var dive_reach := 2.4
@export_group("Animations")
## Names of animations of the model: how it stands with it, and the blows in turn.
## The fingers of the stance hold the weapon in every other animation too.
@export var stance := &"Sword_Idle"
@export var blows: Array[StringName] = [&"Sword_Attack"]
@export_range(0.0, 3.0, 0.01, "suffix:s") var blow_start := 0.15
@export_range(0.1, 5.0, 0.05) var blow_speed := 1.5
## Where in a blow the weapon is furthest back. It waits there while an enemy warns.
@export_range(0.0, 3.0, 0.01, "suffix:s") var blow_hold := 0.28
## The attack in the air. It waits at `dive_hold` until it lands.
@export var dive: Animation
@export_range(0.0, 3.0, 0.01, "suffix:s") var dive_hold := 0.3
