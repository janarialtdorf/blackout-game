class_name BossBar
extends CanvasLayer
## A big health bar at the top of the screen for one boss. Frees itself when the boss dies.
## Greys out while the boss is invulnerable.

## Replaces the bar's fill while the boss can't be hurt.
@export var immune_fill: StyleBox

@onready var _name: Label = %Name
@onready var _bar: ProgressBar = %Bar
@onready var _normal_fill: StyleBox = _bar.get_theme_stylebox(&"fill")


func show_boss(boss: Enemy) -> void:
	_name.text = boss.stats.display_name
	_bar.max_value = boss.health.max_health
	_bar.value = boss.health.current
	boss.health.health_changed.connect(_on_health_changed)
	boss.health.died.connect(queue_free)
	boss.health.invulnerable_changed.connect(_on_invulnerable_changed)
	_on_invulnerable_changed(boss.health.invulnerable)


func _on_health_changed(current: int, _maximum: int) -> void:
	_bar.value = current


func _on_invulnerable_changed(invulnerable: bool) -> void:
	_bar.add_theme_stylebox_override(&"fill", immune_fill if invulnerable else _normal_fill)
