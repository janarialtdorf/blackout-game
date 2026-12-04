extends GameTest
## Enemies notice any hero but always target the one the player controls, and follow switches.


func _run() -> void:
	await load_scene(TEST_ROOM, true)
	var team := squad()
	var fighter := team.heroes[0]
	var sniper := team.heroes[1]
	for hero in team.heroes:
		hero.set_physics_process(false) # stand still, no teammate shooting
		hero.health.max_health = 1_000_000
	var enemy := spawn_enemy(Vector2(240, 112))
	enemy.patrol = false

	enemy.target = sniper # it noticed a teammate
	await wait(2)
	check(enemy.target == fighter, "an enemy that noticed a teammate goes for the controlled hero")
	check(_marks(enemy) == 1, "it shows one \"!\" when it notices")

	check(team.try_switch(1), "switch to the Sniper")
	await wait(2)
	check(enemy.target == sniper, "after a switch the enemy targets the new controlled hero")
	check(_marks(enemy) == 1, "retargeting on a switch shows no new \"!\"")


func _marks(enemy: Enemy) -> int:
	return enemy.get_children().filter(func(node: Node) -> bool: return node.scene_file_path == "res://enemies/exclamation.tscn").size()
