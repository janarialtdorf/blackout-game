class_name PowerUpEffect
extends Resource
## What a PowerUp (or a side-mission reward) does to the squad. A new kind of power-up = a new
## subclass that overrides apply(), stored as a sub-resource in the pickup scene.


## `heroes` = the living squad members.
func apply(_heroes: Array[Node]) -> void:
	pass
