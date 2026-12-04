class_name WeaponStats
extends Resource
## All tunable numbers and the projectile look of one weapon.

## Damage per projectile (a shotgun shot deals this per pellet).
@export var damage: int = 10
## Shots per second.
@export var fire_rate: float = 2.0
@export var projectile_speed: float = 700.0
## How far a projectile flies before disappearing, in pixels.
@export var max_range: float = 400.0
## Projectiles per shot (more than 1 = shotgun).
@export var pellet_count: int = 1
## Total fan angle the pellets are spread across.
@export var spread_degrees: float = 0.0
## Bullets pass through enemies (hitting each once) and only stop at walls.
@export var pierces: bool = false
## Sets a hit target on fire: this much damage per second (0 = no burning), for burn_time seconds.
@export var burn_damage: int = 0
@export var burn_time: float = 5.0
## A scene whose root uses visual.gd. Point this at your art scene to reskin the bullet.
@export var projectile_visual: PackedScene
## Played on every shot (a shotgun blast or boss ring plays it once). Empty = silent.
@export var sound: AudioStream
