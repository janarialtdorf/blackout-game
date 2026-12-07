class_name Interference
extends Node
## The boss's "system override": every few seconds the given UI layers glitch for a moment,
## jumping around and flickering. Freeing this node puts them back.

## The UI to jam (e.g. the HUD and the objective panel).
@export var layers: Array[CanvasLayer] = []
## Seconds between glitches, picked at random in this range.
@export var interval_min: float = 2.0
@export var interval_max: float = 4.0
## How long one glitch lasts.
@export var glitch_time: float = 0.6
## How far (px) the UI jumps during a glitch.
@export var jitter: float = 10.0

var _wait := 1.0
var _glitch_left := 0.0


func _process(delta: float) -> void:
	if _glitch_left > 0.0:
		_glitch_left -= delta
		if _glitch_left > 0.0:
			_show(Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter)), randf_range(0.15, 1.0))
		else:
			_show(Vector2.ZERO, 1.0)
		return
	_wait -= delta
	if _wait <= 0.0:
		_glitch_left = glitch_time
		_wait = randf_range(interval_min, interval_max)


func is_glitching() -> bool:
	return _glitch_left > 0.0


func _exit_tree() -> void:
	_show(Vector2.ZERO, 1.0)


func _show(offset: Vector2, alpha: float) -> void:
	for layer in layers:
		if not is_instance_valid(layer):
			continue
		layer.offset = offset
		for child in layer.get_children():
			if child is CanvasItem:
				child.modulate.a = alpha
