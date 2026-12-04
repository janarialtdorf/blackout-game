class_name HeroCard
extends PanelContainer
## One hero's box in the HUD: key + name, HP bar, ultimate bar and its switch cooldown.
## It only reads the hero (signals, its cooldown timer); it never changes it.

## Card tint while this hero is on its switch cooldown.
const LOCKED_TINT := Color(0.7, 0.7, 0.7)

@export var normal_style: StyleBox
## Panel look for the hero you control.
@export var active_style: StyleBox
@export var ultimate_full_style: StyleBox

var _hero: Hero
var _ultimate_fill_style: StyleBox

@onready var _title: Label = %Title
@onready var _portrait: TextureRect = %Portrait
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _ultimate_bar: ProgressBar = %UltimateBar
## Hand-drawn scribble around the card while the ultimate is ready.
@onready var _ready_frame: AnimatedSprite2D = %ReadyFrame
@onready var _cooldown_digit: NumberImage = %CooldownDigit


func _ready() -> void:
	_ultimate_fill_style = _ultimate_bar.get_theme_stylebox(&"fill")


func show_hero(hero: Hero, key: int) -> void:
	_hero = hero
	_title.text = "%d   %s" % [key, hero.stats.display_name]
	_portrait.texture = hero.stats.portrait
	_portrait.visible = hero.stats.portrait != null
	_on_health_changed(hero.health.current, hero.health.max_health)
	_on_charge_changed(hero.ultimate.charge)
	hero.health.health_changed.connect(_on_health_changed)
	hero.health.died.connect(_on_died.bind(hero.stats.dead_portrait))
	hero.ultimate.charge_changed.connect(_on_charge_changed)


func set_active(active: bool) -> void:
	add_theme_stylebox_override(&"panel", active_style if active else normal_style)


func _process(_delta: float) -> void:
	_ready_frame.position = size / 2 # a Node2D child isn't placed by the container
	if _hero and _hero.is_alive(): # a dead card keeps its own grey and shows no countdown
		var seconds := ceili(_hero.switch_cooldown.time_left)
		_cooldown_digit.show_number(seconds)
		modulate = LOCKED_TINT if seconds > 0 else Color.WHITE
	# A full ultimate bar pulses so it catches the eye.
	if _ultimate_bar.value >= _ultimate_bar.max_value:
		_ultimate_bar.self_modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)


func _on_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func _on_charge_changed(charge: float) -> void:
	_ultimate_bar.value = charge
	var full := charge >= _ultimate_bar.max_value
	_ultimate_bar.add_theme_stylebox_override(&"fill", ultimate_full_style if full else _ultimate_fill_style)
	_ready_frame.visible = full
	if not full:
		_ultimate_bar.self_modulate.a = 1.0


func _on_died(dead_portrait: Texture2D) -> void:
	if dead_portrait:
		_portrait.texture = dead_portrait
	_cooldown_digit.show_number(0)
	modulate = Color(0.45, 0.45, 0.45, 0.8)
