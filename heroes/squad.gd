class_name Squad
extends Node2D
## The player's team. Its Hero children are the squad in key order (1, 2, 3...).
## Number keys switch which hero you control; the others follow as AI teammates.

## Every hero is down.
signal wiped

## Where teammates walk to, behind the hero you control (x = forward, y = sideways).
const FOLLOW_OFFSETS: Array[Vector2] = [Vector2(-120, -90), Vector2(-80, 60)]
## How fast the camera eases to the active hero's zoom, in zoom units per second.
const ZOOM_SPEED := 1.0

## Seconds after you switch off a hero before you can switch back to it.
@export var switch_cooldown_time: float = 3.0

var heroes: Array[Hero] = []
var active: Hero

@onready var camera: Camera2D = $Camera2D
@onready var _hud: HUD = $HUD


func _ready() -> void:
	heroes.assign(get_children().filter(func(node: Node) -> bool: return node is Hero))
	for hero in heroes:
		hero.health.died.connect(_on_hero_died.bind(hero))
	_hud.show_squad(heroes)
	_set_active(heroes[0])
	camera.zoom = Vector2.ONE * active.camera_zoom() # no zoom animation at level start
	camera.global_position = active.global_position
	camera.reset_smoothing()


func _physics_process(delta: float) -> void:
	camera.global_position = active.global_position
	# Eased every frame (not tweened once), so a zoom that ends mid-ultimate or a switch both just work.
	camera.zoom = camera.zoom.move_toward(Vector2.ONE * active.camera_zoom(), ZOOM_SPEED * delta)
	_assign_safe_zones()


func _unhandled_input(event: InputEvent) -> void:
	for i in heroes.size():
		if event.is_action_pressed("switch_%d" % (i + 1)):
			try_switch(i)



func set_hud_visible(on: bool) -> void:
	_hud.visible = on


## Switches control to heroes[index]. Returns false if it's already active, dead, or on its cooldown.
func try_switch(index: int) -> bool:
	var hero := heroes[index]
	if hero == active or not hero.is_alive() or not hero.switch_cooldown.is_stopped():
		return false
	active.switch_cooldown.start(switch_cooldown_time)
	# Swap places, so the hero you pick appears where you were and your position never jumps.
	var your_spot := active.global_position
	active.global_position = hero.global_position
	hero.global_position = your_spot
	_set_active(hero)
	hero.switch_in()
	return true


func _set_active(hero: Hero) -> void:
	active = hero
	_hud.set_active(hero)
	var slot := 0
	for member in heroes:
		member.controlled = member == hero and member.is_alive()
		member.leader = hero
		if member != hero and member.is_alive():
			member.follow_offset = FOLLOW_OFFSETS[slot % FOLLOW_OFFSETS.size()]
			slot += 1


# Each safe zone shelters one hero: the one nearest the hero you control is left for you, and the living
# teammates (in key order) take the nearest of the rest. Redone every frame, so it follows you and switches.
func _assign_safe_zones() -> void:
	var free := get_tree().get_nodes_in_group(&"safe_zones").filter(func(zone: Node2D) -> bool: return zone.visible)
	free.erase(_nearest(free, active.global_position))
	for member in heroes:
		if member != active and member.is_alive():
			member.safe_zone = _nearest(free, member.global_position)
			free.erase(member.safe_zone)


func _nearest(zones: Array, point: Vector2) -> SafeZone:
	var nearest: SafeZone = null
	for zone: SafeZone in zones:
		if nearest == null or point.distance_to(zone.global_position) < point.distance_to(nearest.global_position):
			nearest = zone
	return nearest


# Losing the hero you control hands control to a living one (no ultimate: it wasn't your choice).
func _on_hero_died(hero: Hero) -> void:
	var living := heroes.filter(func(member: Hero) -> bool: return member.is_alive())
	if living.is_empty():
		wiped.emit()
	elif hero == active:
		_set_active(living[0])
