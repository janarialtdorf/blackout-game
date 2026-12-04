class_name BoostEffect
extends PowerUpEffect
## Adrenaline: every living hero moves and shoots faster for a while.

@export var speed_scale: float = 1.4
@export var fire_rate_scale: float = 1.5
@export var seconds: float = 8.0


func apply(heroes: Array[Node]) -> void:
	for hero: Hero in heroes:
		hero.boost(speed_scale, fire_rate_scale, seconds)
