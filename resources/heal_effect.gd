class_name HealEffect
extends PowerUpEffect
## Medkit: heals every living hero, up to their max HP.

@export var amount: int = 40


func apply(heroes: Array[Node]) -> void:
	for hero: Hero in heroes:
		hero.health.heal(amount)
