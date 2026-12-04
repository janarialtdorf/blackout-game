class_name HealthComponent
extends Node
## Tracks hit points. Owners listen to the signals to react (flash, die, update HUD).

signal health_changed(current: int, maximum: int)
## Health went down (health_changed also fires on heals).
signal damaged
signal died
signal invulnerable_changed(invulnerable: bool)

## Setting this (e.g. from a stats file) also refills current health.
@export var max_health: int = 100:
	set(value):
		max_health = value
		current = value

## While on, every hit (bullets and ultimates alike) does 0 damage.
var invulnerable := false:
	set(value):
		if value != invulnerable:
			invulnerable = value
			invulnerable_changed.emit(value)
var current: int = max_health


## Returns the damage actually dealt (never more than the health that was left).
func take_damage(amount: int) -> int:
	if invulnerable:
		return 0
	var dealt := mini(amount, current)
	if dealt <= 0:
		return 0
	current -= dealt
	health_changed.emit(current, max_health)
	damaged.emit()
	if current == 0:
		died.emit()
	return dealt


## Adds HP up to max_health (e.g. a medkit). Does nothing once dead.
func heal(amount: int) -> void:
	if current == 0 or current == max_health:
		return
	current = mini(current + amount, max_health)
	health_changed.emit(current, max_health)
