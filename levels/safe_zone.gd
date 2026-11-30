@tool
class_name SafeZone
extends Node2D
## A flashing yellow circle that shelters heroes from the boss's shockwave. Saved hidden; the boss shows the
## zones (group "safe_zones") while it charges and hides them again after.

@export var radius := 40.0:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color(1, 0.9, 0.1)
## Flashes per second, in step with the boss's red screen pulses.
@export var flash_rate := 2.0


## The hero's centre counts: standing on the edge is enough.
func covers(hero: Node2D) -> bool:
	return global_position.distance_to(hero.global_position) <= radius


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var flash := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * flash_rate)
	draw_circle(Vector2.ZERO, radius, Color(color, 0.15 + 0.25 * flash))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(color, 0.5 + 0.5 * flash), 3.0)
