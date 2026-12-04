class_name BurnComponent
extends Node2D
## Burning: when `hurtbox` is ignited, hurts its health once a second (full damage: the hurtbox's
## damage_scale is skipped, so AI teammates burn too) and shows flames until the time runs out. A new ignite restarts the
## time but never stacks. Stops when the owner dies.

@export var hurtbox: Hurtbox

var _damage_per_second := 0
var _seconds_left := 0.0

@onready var _tick: Timer = $Tick
@onready var _flames: CPUParticles2D = $Flames


func _ready() -> void:
	hurtbox.ignited.connect(_on_ignited)
	hurtbox.health.died.connect(extinguish)
	_tick.timeout.connect(_on_tick)


func is_burning() -> bool:
	return not _tick.is_stopped()


func extinguish() -> void:
	_tick.stop()
	_flames.emitting = false


func _on_ignited(damage_per_second: int, time: float) -> void:
	if hurtbox.health.current <= 0:
		return
	_damage_per_second = damage_per_second
	_seconds_left = time
	# Only start the timer if it isn't running: restarting it on every pellet would mean
	# a hero standing in the flames never ticks.
	if not is_burning():
		_tick.start()
		_flames.emitting = true


func _on_tick() -> void:
	hurtbox.health.take_damage(_damage_per_second)
	_seconds_left -= _tick.wait_time
	if _seconds_left <= 0.0:
		extinguish()
