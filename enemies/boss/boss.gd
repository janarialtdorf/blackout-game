class_name Boss
extends Enemy
## An Enemy with a different attack: alternates an aimed burst with a ring of bullets.
## The first time it drops to half HP it blinds the heroes (shorter vision), turns invulnerable, stands still and charges a
## shockwave that kills every hero that isn't the occupant of a SafeZone (group "safe_zones"; one hero each), walls or not.
## A level keeps its exit locked while any Boss in it is alive (see level.gd).

const SCREEN_FLASH := preload("res://abilities/screen_flash.tscn")
const SCREEN_SHAKE := preload("res://abilities/screen_shake.tscn")
const PULSE_COLOR := Color(1, 0.1, 0.1, 0.25)
const BLAST_COLOR := Color(1, 0.1, 0.1, 0.7)
## The shockwave shakes much harder and longer than an ultimate (4 px, 0.25 s).
const BLAST_SHAKE_STRENGTH := 12.0
const BLAST_SHAKE_TIME := 0.8

## Emitted once: the first time a hero sees the boss, or the boss notices a hero.
signal appeared
## Every second of the shockwave charge: seconds left until it hits, then 0 once it has.
signal shockwave_countdown(seconds_left: int)

@export var burst_count: int = 3
## Seconds between the shots of a burst.
@export var burst_interval: float = 0.15
@export var ring_count: int = 12
## Seconds the heroes get to reach a safe zone.
@export var shockwave_charge_time: int = 5
## "Eyes blinded": from the start of the shockwave charge, every hero sees only this share
## of its vision range for blind_time seconds.
@export var blind_scale: float = 0.5
@export var blind_time: float = 10.0

var _ring_next := false
var _has_appeared := false
var _shockwave_used := false
var _charging := false


func _ready() -> void:
	super()
	health.health_changed.connect(_on_health_changed)


func _physics_process(delta: float) -> void:
	if _charging:
		queue_redraw() # the pulsing ring
	else:
		super(delta)
	if not _has_appeared and (visible or is_instance_valid(target)):
		_has_appeared = true
		appeared.emit()


func _attack() -> void:
	if not weapon.use_cooldown():
		return
	visual.play(&"shoot")
	_ring_next = not _ring_next
	if not _ring_next:
		for i in ring_count:
			weapon.fire_projectile(TAU * i / ring_count, weapon.stats.damage)
		return
	for i in burst_count:
		if health.current == 0:
			return
		weapon.fire_projectile(weapon.global_rotation, weapon.stats.damage)
		await get_tree().create_timer(burst_interval, false).timeout


func _on_health_changed(current: int, maximum: int) -> void:
	if not _shockwave_used and current > 0 and current * 2 <= maximum:
		_shockwave_used = true
		_shockwave()


func _shockwave() -> void:
	health.invulnerable = true # at once, so the rest of the same volley can't hurt it
	_charging = true
	# The Level pauses for the half-health dialogue right after this; count down once it is over.
	await get_tree().create_timer(0.05, false).timeout
	VisionComponent.blind(blind_time, blind_scale)
	var zones := get_tree().get_nodes_in_group(&"safe_zones")
	for zone: Node2D in zones:
		zone.show()
	for seconds_left in range(shockwave_charge_time, 0, -1):
		shockwave_countdown.emit(seconds_left)
		for pulse in 2:
			_add_for(_flash(PULSE_COLOR, 0.4), 0.4)
			await get_tree().create_timer(0.5, false).timeout
	for hero: Hero in get_tree().get_nodes_in_group(&"heroes"):
		if not zones.any(func(zone: SafeZone) -> bool: return zone.occupant == hero):
			hero.health.take_damage(hero.health.current)
	$ShockwaveSound.play()
	_add_for(_flash(BLAST_COLOR, 0.8), 0.8)
	var shake := SCREEN_SHAKE.instantiate()
	shake.strength = BLAST_SHAKE_STRENGTH
	shake.duration = BLAST_SHAKE_TIME
	_add_for(shake, BLAST_SHAKE_TIME)
	for zone: Node2D in zones:
		zone.hide()
	_charging = false
	queue_redraw()
	health.invulnerable = false
	shockwave_countdown.emit(0)


func _flash(color: Color, fade_time: float) -> Node:
	var flash := SCREEN_FLASH.instantiate()
	flash.color = color # before add_child: it applies them in _ready()
	flash.fade_time = fade_time
	return flash


# Screen flashes and shakes don't free themselves (their effect scene normally does).
func _add_for(effect: Node, seconds: float) -> void:
	add_child(effect)
	get_tree().create_timer(seconds, false).timeout.connect(effect.queue_free)


func _draw() -> void:
	if _charging:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 64, Color(1, 1, 1, 0.4 + 0.6 * pulse), 4.0)
