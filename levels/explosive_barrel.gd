@tool
class_name ExplosiveBarrel
extends StaticBody2D
## Blocks movement and bullets like a wall piece. Hero bullets damage it (its Hurtbox is on the
## enemy_hurtbox layer); when its health runs out it explodes: `damage` to every hero and enemy
## within `radius` with no wall in between, and other barrels in range go off too.
## With a `label` it is also a mission objective, counted by the Level like a Collectible
## ("Destroy weapon caches (1/3)"); `required = false` makes it a side mission.

## Same name as Collectible's, so the Level can treat every objective alike.
signal collected

const EXPLOSION := preload("res://abilities/ring_effect.tscn")

@export var radius := 110.0
@export var damage := 60
## Empty = just a hazard. Otherwise shown in the objective panel as "<label> (blown/total)".
@export var label := ""
## A side mission (bonus line): the exit does not wait for it.
@export var required := true
## Given to the living squad when it blows up (side-mission reward). Empty = none.
@export var reward: PowerUpEffect
@export var color := Color(0.9, 0.35, 0.1):
	set(value): color = value; queue_redraw()

var is_collected := false

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if label:
		add_to_group(&"objectives")
	health.health_changed.connect(func(_current: int, _maximum: int) -> void: queue_redraw())
	health.died.connect(_explode)


func _explode() -> void:
	is_collected = true
	remove_from_group(&"barrels") # so a chain reaction never comes back to this one
	hide()
	collision_layer = 0
	$Hurtbox.collision_layer = 0
	var effect: Node2D = EXPLOSION.instantiate()
	effect.color = color
	effect.scale = Vector2.ONE * radius / 100.0 # the ring is authored at 100 px
	effect.global_position = global_position
	get_tree().current_scene.add_child(effect)
	for body: Node2D in get_tree().get_nodes_in_group(&"heroes") + get_tree().get_nodes_in_group(&"enemies"):
		if global_position.distance_to(body.global_position) <= radius \
				and LineOfSight.is_clear(self, global_position, body.global_position):
			body.get_node(^"HealthComponent").take_damage(damage)
	for barrel: ExplosiveBarrel in get_tree().get_nodes_in_group(&"barrels"):
		if global_position.distance_to(barrel.global_position) <= radius:
			barrel.health.take_damage(barrel.health.current)
	if reward:
		reward.apply(get_tree().get_nodes_in_group(&"heroes"))
	collected.emit()


func _draw() -> void:
	var damaged := 1.0 - float(health.current) / health.max_health if health else 0.0
	var fill := color.lerp(Color.WHITE, damaged * 0.5) # paler with every hit
	draw_circle(Vector2.ZERO, 13.0, color.darkened(0.35), true, -1.0, true)
	draw_circle(Vector2.ZERO, 10.0, fill, true, -1.0, true)
	draw_line(Vector2(-10, -4), Vector2(10, -4), color.darkened(0.35), 2.0)
	draw_line(Vector2(-10, 4), Vector2(10, 4), color.darkened(0.35), 2.0)
	if label: # objective barrels (weapon caches) get a white ring, so they read as a target
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, Color.WHITE, 2.0, true)
