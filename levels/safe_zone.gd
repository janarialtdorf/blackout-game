@tool
class_name SafeZone
extends Node2D
## A flashing yellow circle that shelters one hero from the boss's shockwave. Saved hidden; the boss shows the
## zones (group "safe_zones") while it charges and hides them again after.

@export var radius := 40.0:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color(1, 0.9, 0.1)
## Flashes per second, in step with the boss's red screen pulses.
@export var flash_rate := 2.0

## The one hero this zone shelters: the first to step in. It flashes in that hero's colour.
var occupant: Hero


## The hero's centre counts: standing on the edge is enough.
func covers(hero: Node2D) -> bool:
	return global_position.distance_to(hero.global_position) <= radius


func _process(_delta: float) -> void:
	if not visible:
		occupant = null
		return
	if not Engine.is_editor_hint(): # heroes' scripts don't run in the editor
		_update_occupant()
	queue_redraw()


# The first hero in keeps the zone until it leaves or dies; then the next hero inside takes it.
func _update_occupant() -> void:
	if is_instance_valid(occupant) and occupant.is_alive() and covers(occupant):
		return
	occupant = null
	for hero: Hero in get_tree().get_nodes_in_group(&"heroes"):
		if covers(hero):
			occupant = hero
			return


func _draw() -> void:
	var tint := color
	if occupant:
		# shortcut: reads the colour off the hero's BodyDrawing; a reskin without one keeps yellow.
		var body := occupant.visual.get_node_or_null(^"Body") as BodyDrawing
		if body:
			tint = body.color
	var flash := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * flash_rate)
	draw_circle(Vector2.ZERO, radius, Color(tint, 0.15 + 0.25 * flash))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(tint, 0.5 + 0.5 * flash), 3.0)
