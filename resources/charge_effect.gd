class_name ChargeEffect
extends PowerUpEffect
## Adds ultimate charge to every living hero (a side-mission reward).

@export var percent: float = 50.0


func apply(heroes: Array[Node]) -> void:
	for hero: Hero in heroes:
		hero.ultimate.add_charge(percent)
