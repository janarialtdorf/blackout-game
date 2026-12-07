extends GameTest
## At half HP the boss blinds the heroes for a while (shorter vision), turns invulnerable, shows the safe zones, counts down and kills every hero
## that isn't the one hero sheltering in a zone; then it can be hurt again. Only once. AI teammates
## walk into their own zones by themselves, leaving the player's nearest one free.


func _run() -> void:
	await load_scene("res://levels/level_3.tscn")
	var boss: Boss = current_scene.find_children("*", "Boss")[0]
	for enemy: Enemy in get_nodes_in_group(&"enemies"):
		if enemy != boss:
			enemy.free()
	var zones := get_nodes_in_group(&"safe_zones")
	check(zones.size() == 3 and zones.all(func(zone: Node2D) -> bool: return not zone.visible), "level 3 has 3 hidden safe zones")
	var team := squad()
	var sheltered: Hero = team.heroes[0]
	var exposed: Hero = team.heroes[1]
	var teammate: Hero = team.heroes[2]
	check(not teammate.controlled, "the third hero is an AI teammate")
	for hero: Hero in [sheltered, exposed]:
		hero.set_physics_process(false) # stay where the test puts them
	sheltered.global_position = zones[0].global_position
	exposed.global_position = zones[0].global_position + Vector2(200, 0)
	teammate.global_position = zones[0].global_position + Vector2(0, 150) # open floor south of the west zone

	var full_range := sheltered.vision.range_now()
	boss.health.take_damage(boss.health.max_health / 2)
	check(boss.health.invulnerable, "the boss turns invulnerable at half HP")
	var start := boss.global_position
	await create_timer(0.3).timeout
	check(zones.all(func(zone: Node2D) -> bool: return zone.visible), "the safe zones appear")
	check(zones[0].occupant == sheltered, "the first hero in a zone shelters there")
	check(is_equal_approx(sheltered.vision.range_now(), full_range * boss.blind_scale), "'eyes blinded': the heroes' vision shrinks")
	check(teammate.safe_zone != null and exposed.safe_zone != null and teammate.safe_zone != exposed.safe_zone, "teammates head for two different zones")
	check(teammate.safe_zone != zones[0] and exposed.safe_zone != zones[0], "the zone nearest the player is left for the player")
	var objective: ObjectivePanel = current_scene.find_child("ObjectivePanel", false, false)
	check(objective.get_node("%Goal").text == "Get to a safe zone!", "the objective says to find a safe zone")
	var countdown: NumberImage = current_scene.get_node_or_null("Countdown/Center/Number")
	check(countdown != null and countdown.number == 5 and countdown.visible, "a big countdown shows the seconds left")
	check(boss.health.take_damage(100) == 0, "the charging boss takes no damage")

	await create_timer(2.0).timeout
	exposed.global_position = zones[0].global_position + Vector2(10, 0) # second one into the player's zone
	await create_timer(2.0).timeout
	check(zones[0].occupant == sheltered, "a hero stepping into a taken zone doesn't take it over")
	check(boss.global_position == start, "the boss stands still while charging")
	await create_timer(1.0).timeout
	check(sheltered.is_alive(), "a hero in a safe zone survives")
	check(not exposed.is_alive(), "a second hero in a taken zone dies (one hero per zone)")
	check(teammate.is_alive(), "an AI teammate walks into a safe zone in time")
	check(zones.all(func(zone: Node2D) -> bool: return not zone.visible), "the zones go away after the shockwave")
	await process_frame
	check(not is_instance_valid(countdown), "the countdown goes away after the shockwave")
	check(objective.get_node("%Goal").text.begins_with("Defeat the boss"), "the objective goes back to the boss")
	check(boss.health.take_damage(100) == 100, "the boss can be hurt again")
	await create_timer(boss.blind_time - 5.0).timeout
	check(is_equal_approx(sheltered.vision.range_now(), full_range), "the vision comes back after blind_time")

	boss.health.take_damage(10)
	await create_timer(0.3).timeout
	check(not boss.health.invulnerable and zones.all(func(zone: Node2D) -> bool: return not zone.visible), "the shockwave happens only once")
