class_name Hero
extends CharacterBody2D
## One squad member. Controlled by the player, or (when not controlled) an AI teammate
## that follows the leader and shoots the nearest enemy it has a clear line to. While safe zones
## are shown (the boss's shockwave), it runs to the one the Squad gives it instead of following.

## A dash() reached its distance or was blocked.
signal dash_finished

## Teammates stop walking once they are this close to their spot behind the leader.
const FOLLOW_SLACK := 120.0
## AI teammates deal this share of damage, so the hero you play matters most.
const TEAMMATE_DAMAGE_SCALE := 0.9

@export var stats: HeroStats

## Set by the Squad. The controlled hero takes input and owns the vision.
var controlled := true:
	set(value):
		controlled = value
		vision.active = value
		if value:
			add_to_group(&"controlled_hero") # enemies always go for this one
		else:
			remove_from_group(&"controlled_hero")
		weapon.damage_scale = 1.0 if value else TEAMMATE_DAMAGE_SCALE
		# Teammates can't be hurt by hits, but still stop bullets (a 0 scale hurtbox works like a shield).
		$Hurtbox.damage_scale = 1.0 if value else 0.0
var leader: Hero
## Where this teammate walks to, relative to the leader (rotates with the leader).
var follow_offset := Vector2.ZERO
## Set by the Squad while the boss's safe zones are shown: the zone this teammate runs to (null = follow).
var safe_zone: SafeZone
var visual: Visual
var _dash_velocity := Vector2.ZERO
var _dash_time_left := 0.0
var _zoom_override := 0.0
var _zoom_override_left := 0.0
var _speed_scale := 1.0
var _boost_left := 0.0

@onready var weapon: WeaponComponent = $WeaponComponent
@onready var health: HealthComponent = $HealthComponent
@onready var vision: VisionComponent = $VisionComponent
@onready var nav: NavigationAgent2D = $NavigationAgent2D
@onready var ultimate: UltimateComponent = $UltimateComponent
@onready var knockback: KnockbackComponent = $KnockbackComponent
## Runs after you switch off this hero; you can't switch back to it until it stops.
@onready var switch_cooldown: Timer = $SwitchCooldown


func _ready() -> void:
	visual = stats.visual_scene.instantiate()
	add_child(visual)
	weapon.stats = stats.weapon
	health.max_health = stats.max_health
	vision.configure(stats.vision_range, stats.vision_angle, stats.sees_through_walls)
	health.damaged.connect(visual.play.bind(&"hurt"))
	health.died.connect(_on_died)
	weapon.damage_dealt.connect(ultimate.add_damage)


## Called by the Squad when the player switches to this hero: fires the ultimate if the meter is full.
func switch_in() -> void:
	visual.play(&"land")
	if ultimate.is_full() and stats.ultimate:
		look_at(get_global_mouse_position())
		ultimate.consume()
		stats.ultimate.activate(self)


## Uses `zoom` instead of stats.camera_zoom for `seconds` (e.g. during an ultimate).
func override_camera_zoom(zoom: float, seconds: float) -> void:
	_zoom_override = zoom
	_zoom_override_left = seconds


## The camera zoom the Squad should use while you play this hero.
func camera_zoom() -> float:
	return _zoom_override if _zoom_override_left > 0.0 else stats.camera_zoom


## Faster movement and fire rate for `seconds` (adrenaline). A new boost replaces the old one.
func boost(speed_scale: float, fire_rate_scale: float, seconds: float) -> void:
	_speed_scale = speed_scale
	weapon.fire_rate_scale = fire_rate_scale
	_boost_left = seconds


func is_boosted() -> bool:
	return _boost_left > 0.0


## Moves the hero by `offset` over `duration` seconds, ignoring input. Ends early at a wall or
## body in the way. Use with `await`.
func dash(offset: Vector2, duration: float) -> void:
	_dash_velocity = offset / duration
	_dash_time_left = duration
	await dash_finished


func _physics_process(delta: float) -> void:
	_zoom_override_left -= delta
	if _boost_left > 0.0:
		_boost_left -= delta
		if _boost_left <= 0.0:
			boost(1.0, 1.0, 0.0)
	if _dash_time_left > 0.0:
		_dash_step(delta)
		return
	if controlled:
		_player_control()
	else:
		_ai_control()
	velocity += knockback.step(delta) # added, so you keep steering while pushed
	move_and_slide()
	visual.play(&"walk" if velocity != Vector2.ZERO else &"idle")


func _dash_step(delta: float) -> void:
	# The last step is shortened so the dash covers exactly its distance.
	velocity = _dash_velocity * minf(_dash_time_left, delta) / delta
	move_and_slide()
	visual.play(&"walk")
	_dash_time_left -= delta
	if _dash_time_left <= 0.0 or get_slide_collision_count() > 0:
		_dash_time_left = 0.0
		dash_finished.emit()


func _player_control() -> void:
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * stats.move_speed * _speed_scale
	look_at(get_global_mouse_position())
	if Input.is_action_pressed("shoot"):
		_fire()


func _ai_control() -> void:
	var zone := safe_zone
	var spot := zone.global_position if zone else leader.global_position + follow_offset.rotated(leader.global_rotation)
	var slack := zone.radius / 2.0 if zone else FOLLOW_SLACK # well inside, not on the edge
	if global_position.distance_to(spot) > slack:
		nav.target_position = spot
		velocity = global_position.direction_to(nav.get_next_path_position()) * stats.move_speed * _speed_scale
	else:
		velocity = Vector2.ZERO
	var enemy := _nearest_shootable_enemy()
	if enemy:
		look_at(enemy.global_position)
		_fire()
	elif velocity != Vector2.ZERO:
		rotation = velocity.angle()


func _fire() -> void:
	if weapon.try_fire():
		visual.play(&"shoot")


func _nearest_shootable_enemy() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := stats.weapon.max_range
	for enemy: Node2D in get_tree().get_nodes_in_group(&"enemies"):
		var distance := global_position.distance_to(enemy.global_position)
		if distance < nearest_distance and LineOfSight.is_clear(self, global_position, enemy.global_position):
			nearest = enemy
			nearest_distance = distance
	return nearest


func is_alive() -> bool:
	return health.current > 0


# Dead heroes stay on the floor for the rest of the level. The Squad handles switching away.
func _on_died() -> void:
	remove_from_group(&"heroes") # enemies stop targeting it
	$DeathSound.play()
	set_physics_process(false)
	ultimate.set_process(false)
	vision.active = false
	set_deferred(&"collision_layer", 0)
	$Hurtbox.set_deferred(&"collision_layer", 0)
	await visual.play_to_end(&"die")
	visual.modulate = Color(0.35, 0.35, 0.35, 0.7)
