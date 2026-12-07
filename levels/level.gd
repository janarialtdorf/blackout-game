class_name Level
extends Node2D
## Root of every level. Runs the mission: a wiped squad fails it; reaching a LevelExit goes
## to next_level, or wins the game if there is none. While any Boss in the level is alive,
## any required objective (a Collectible, or an ExplosiveBarrel with a label: nodes in group
## "objectives") is left, or (with clear_all_enemies) any enemy lives, the exits stay locked.
## Expects a child named "Squad".

const RESULT_SCREEN := preload("res://ui/result_screen.tscn")
const BOSS_BAR := preload("res://ui/boss_bar.tscn")
const OBJECTIVE_PANEL := preload("res://ui/objective_panel.tscn")
const GAME_OVER_SOUND := preload("res://assets/audio/game_over.wav")
const DIALOGUE_BOX := preload("res://dialogue/dialogue_box.tscn")
const COUNTDOWN := preload("res://ui/countdown.tscn")

## Emitted when a dialogue ends, so the next one can wait for it.
signal dialogue_finished

## Tests turn this off, so the game never stops on a dialogue (intro or boss).
static var intros_enabled := true

## The level to load when the exit is reached. Empty = this is the last level.
@export_file("*.tscn") var next_level: String
## Conversation played over the paused level as soon as it loads. Empty = none.
@export var intro: Dialogue
## Played when a Boss is first seen. Empty = none.
@export var boss_appear: Dialogue
## Played the first time a Boss drops to half HP or less (not when that hit kills it). Empty = none.
@export var boss_half_health: Dialogue
## Mission "Eliminate all hostiles": the exits stay locked until every enemy is dead.
@export var clear_all_enemies := false

var _exits: Array[LevelExit] = []
var _bosses_alive := 0
var _enemies_alive := 0
## Collectibles and objective barrels: each has label, required, is_collected and `collected`.
var _objectives: Array[Node] = []
var _objective: ObjectivePanel
var _countdown: CanvasLayer
var _talking := false
var _boss_half_played := false
var _interference: Interference


func _ready() -> void:
	VisionComponent.clear_effects() # every level starts with no ultimate effects active
	$Squad.wiped.connect(_on_squad_wiped)
	_exits.assign(find_children("*", "LevelExit"))
	for exit in _exits:
		exit.reached.connect(_on_exit_reached)
	for boss: Boss in find_children("*", "Boss"):
		_bosses_alive += 1
		boss.health.died.connect(_on_boss_died)
		boss.appeared.connect(_show_boss_bar.bind(boss))
		boss.appeared.connect(_play_dialogue.bind(boss_appear))
		boss.appeared.connect(_start_interference)
		boss.health.health_changed.connect(_on_boss_health_changed)
		boss.shockwave_countdown.connect(_on_shockwave_countdown)
	if clear_all_enemies:
		for enemy: Enemy in find_children("*", "Enemy"):
			_enemies_alive += 1
			enemy.health.died.connect(_on_enemy_died)
	_objectives.assign(get_tree().get_nodes_in_group(&"objectives").filter(is_ancestor_of))
	for item in _objectives:
		item.collected.connect(_update_objective)
	_objective = OBJECTIVE_PANEL.instantiate()
	add_child(_objective)
	_update_objective()
	_play_dialogue(intro)


# The level stays visible behind the dialogue; the HUD and objective come back when it ends.
# A dialogue that starts while another is playing waits for it.
func _play_dialogue(dialogue: Dialogue) -> void:
	if not dialogue or not intros_enabled:
		return
	while _talking:
		await dialogue_finished
	_talking = true
	$Squad.set_hud_visible(false)
	_objective.hide()
	get_tree().paused = true
	var box: DialogueBox = DIALOGUE_BOX.instantiate()
	add_child(box)
	box.play(dialogue)
	await box.finished
	get_tree().paused = false
	$Squad.set_hud_visible(true)
	_objective.show()
	_talking = false
	dialogue_finished.emit()


func _show_boss_bar(boss: Boss) -> void:
	var bar: BossBar = BOSS_BAR.instantiate()
	add_child(bar)
	bar.show_boss(boss)


# "System override": the HUD and objective glitch while a boss is alive.
func _start_interference() -> void:
	if _interference:
		return
	_interference = Interference.new()
	_interference.layers = [$Squad/HUD, _objective]
	add_child(_interference)


func _on_boss_health_changed(current: int, maximum: int) -> void:
	if not _boss_half_played and current > 0 and current * 2 <= maximum:
		_boss_half_played = true
		_play_dialogue(boss_half_health)


func _on_shockwave_countdown(seconds_left: int) -> void:
	if seconds_left > 0:
		if not _countdown:
			_countdown = COUNTDOWN.instantiate()
			add_child(_countdown)
		_countdown.get_node(^"%Number").show_number(seconds_left)
		_countdown.get_node(^"Tick" if seconds_left > 1 else ^"LastTick").play()
		_objective.show_objective("Get to a safe zone!")
	else:
		_countdown.queue_free()
		_countdown = null
		_update_objective()


func _on_boss_died() -> void:
	_bosses_alive -= 1
	if _bosses_alive == 0 and _interference:
		_interference.queue_free()
		_interference = null
	_update_objective()


func _on_enemy_died() -> void:
	_enemies_alive -= 1
	_update_objective()


# Lists what is left to do, one line each, and locks the exits until only the exit is left.
func _update_objective() -> void:
	var goals: Array[String] = []
	if _bosses_alive > 0:
		goals.append("Defeat the boss")
	if _enemies_alive > 0:
		goals.append("Eliminate all hostiles (%d left)" % _enemies_alive)
	goals.append_array(_collectible_goals(true))
	var locked := not goals.is_empty()
	if not locked:
		goals.append("Reach the exit")
	goals.append_array(_collectible_goals(false))
	for exit in _exits:
		exit.locked = locked
	_objective.show_objective("\n".join(goals))


# "<label> (found/total)" per label. Finished required labels are left out; bonus ones stay.
func _collectible_goals(required: bool) -> Array[String]:
	var counts := {} # label -> Vector2i(found, total)
	for item in _objectives:
		if item.required == required:
			counts[item.label] = counts.get(item.label, Vector2i.ZERO) + Vector2i(int(item.is_collected), 1)
	var goals: Array[String] = []
	for label: String in counts:
		var count: Vector2i = counts[label]
		if not required or count.x < count.y:
			goals.append("%s (%d/%d)" % [label, count.x, count.y])
	return goals


func _on_squad_wiped() -> void:
	_show_result("Mission failed", "Retry", SceneFader.change_scene, GAME_OVER_SOUND)


func _on_exit_reached() -> void:
	if next_level:
		SceneFader.change_scene(next_level)
	else:
		_show_result("Mission complete!", "Play again", SceneFader.change_scene.bind(StartMenu.FIRST_LEVEL))


func _show_result(title: String, button_text: String, on_confirmed: Callable, sound: AudioStream = null) -> void:
	var screen: ResultScreen = RESULT_SCREEN.instantiate()
	add_child(screen)
	screen.show_result(title, button_text, sound)
	screen.confirmed.connect(on_confirmed)
	get_tree().paused = true
