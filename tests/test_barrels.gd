extends GameTest
## Explosive barrels: shot until they blow, area damage to heroes and enemies, chain reactions,
## and barrels as (side) mission objectives.

const BARREL := preload("res://levels/explosive_barrel.tscn")


func _run() -> void:
	await load_scene(TEST_ROOM, true)
	var team := squad()
	var fighter: Hero = team.heroes[0]
	var sniper: Hero = team.heroes[1]
	for hero in team.heroes:
		hero.set_physics_process(false) # stand where the test puts them
	var barrel := _spawn(Vector2(176, 320))
	var chained := _spawn(Vector2(100, 380)) # ~97 px away: inside the blast
	var far := _spawn(Vector2(336, 400))
	var enemy := spawn_target(Vector2(240, 320))
	sniper.global_position = Vector2(140, 260)
	fighter.global_position = Vector2(176, 112)

	spawn_bullet(Vector2(176, 270), PI / 2.0, 10, 200.0)
	await wait(10)
	check(not barrel.is_collected and barrel.health.current == 20, "a bullet damages a barrel and stops on it")
	spawn_bullet(Vector2(176, 270), PI / 2.0, 10, 200.0)
	spawn_bullet(Vector2(176, 270), PI / 2.0, 10, 200.0)
	await wait(10)
	check(barrel.is_collected and not barrel.visible, "enough hits blow it up")
	check(damage_taken(enemy) == barrel.damage, "the blast damages enemies in range")
	check(sniper.health.current == sniper.health.max_health - barrel.damage, "the blast damages heroes in range too")
	check(fighter.health.current == fighter.health.max_health, "heroes out of range are safe")
	check(chained.is_collected, "a barrel in range goes off too (chain reaction)")
	check(not far.is_collected, "a barrel out of range stays")
	check(barrel.collision_layer == 0, "a blown barrel no longer blocks")

	# --- As objectives: required caches lock the exit; an optional one is a side mission with a reward
	var level: Level = load(TEST_ROOM).instantiate()
	var caches: Array[ExplosiveBarrel] = []
	for x in [64, 200]: # far enough apart not to set each other off
		var cache := _make(Vector2(x, 400), "Destroy weapon caches")
		level.add_child(cache)
		caches.append(cache)
	var hidden := _make(Vector2(336, 400), "Destroy the hidden cache")
	hidden.required = false
	hidden.reward = ChargeEffect.new()
	level.add_child(hidden)
	get_tree().change_scene_to_node(level)
	await process_frame
	await process_frame
	for node in get_nodes_in_group(&"enemies"):
		node.free()
	var exit: LevelExit = current_scene.find_children("*", "LevelExit")[0]
	var goal: Label = current_scene.find_child("ObjectivePanel", false, false).get_node("%Goal")
	check(exit.locked and goal.text == "Destroy weapon caches (0/2)\nDestroy the hidden cache (0/1)", "labelled barrels are listed as objectives")
	check(not _spawn(Vector2(600, 300)).is_in_group(&"objectives"), "a barrel without a label is just a hazard")
	var hero := squad().active
	var charge_before := hero.ultimate.charge
	hidden.health.take_damage(hidden.health.current)
	check(goal.text.ends_with("Destroy the hidden cache (1/1)") and exit.locked, "an optional cache is a side mission; the exit doesn't wait for it")
	check(hero.ultimate.charge >= charge_before + 50.0 - 0.01 or hero.ultimate.is_full(), "blowing it up gives its reward")
	for cache in caches:
		cache.health.take_damage(cache.health.current)
	check(not exit.locked and goal.text.begins_with("Reach the exit"), "blowing up every required cache unlocks the exit")


func _make(at: Vector2, label := "") -> ExplosiveBarrel:
	var barrel: ExplosiveBarrel = BARREL.instantiate()
	barrel.position = at
	barrel.label = label
	return barrel


func _spawn(at: Vector2) -> ExplosiveBarrel:
	var barrel := _make(at)
	current_scene.add_child(barrel)
	return barrel
