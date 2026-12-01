@tool
class_name PowerUp
extends Area2D
## A pickup: when the hero you control touches it, its `effect` is applied to the whole living
## squad, then it is gone. The kind (medkit, adrenaline...) is just the effect + colour + icon.

enum Icon { CROSS, BOLT }

const RADIUS := 10.0
const ICON_COLOR := Color.WHITE

@export var effect: PowerUpEffect
@export var color := Color(1.0, 0.35, 0.6):
	set(value): color = value; queue_redraw()
@export var icon := Icon.CROSS:
	set(value): icon = value; queue_redraw()


func _ready() -> void:
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	queue_redraw() # bobbing


func _on_body_entered(body: Node2D) -> void:
	if body is Hero and body.controlled:
		effect.apply(get_tree().get_nodes_in_group(&"heroes")) # living heroes only
		queue_free()


func _draw() -> void:
	draw_set_transform(Vector2(0.0, sin(Time.get_ticks_msec() / 250.0) * 2.0))
	draw_circle(Vector2.ZERO, RADIUS, color.darkened(0.35), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS - 2.0, color, true, -1.0, true)
	if icon == Icon.CROSS:
		draw_rect(Rect2(-5, -1.5, 10, 3), ICON_COLOR)
		draw_rect(Rect2(-1.5, -5, 3, 10), ICON_COLOR)
	else:
		draw_polyline(PackedVector2Array([Vector2(2, -6), Vector2(-2, 0), Vector2(2, 0), Vector2(-2, 6)]), ICON_COLOR, 2.0)
