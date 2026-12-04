extends GameTest
## Switching heroes with 1/2/3 and the AI teammates.


func _run() -> void:
	await load_scene(TEST_ROOM, true)
	var team := squad()
	var fighter := team.heroes[0]
	var sniper := team.heroes[1]
	var seer := team.heroes[2]

	check(team.active == fighter and fighter.controlled and fighter.vision.active, "starts as hero 1 with its vision on")
	check(not sniper.vision.active and not seer.vision.active, "teammates' vision is off")
	check(team.camera.zoom == Vector2.ONE * 1.25, "the Fighter's camera starts zoomed in")

	var fighter_spot := fighter.global_position
	var sniper_spot := sniper.global_position
	_press("switch_2")
	check(sniper.global_position == fighter_spot and fighter.global_position == sniper_spot, "switching swaps the two heroes' places")
	var sniper_player: AnimationPlayer = sniper.visual.get_node("AnimationPlayer")
	check(sniper_player.current_animation == &"land", "the hero you switch to drops in")
	sniper.health.take_damage(1) # a hit mid-drop must not leave it stuck oversized
	await wait(30)
	check(sniper.visual.scale == Vector2.ONE and sniper.visual.modulate == Color.WHITE, "after the drop (even if hit mid-drop) the hero is normal size")
	await physics_frame
	check(team.active == sniper and sniper.controlled and not fighter.controlled, "key 2 switches control to hero 2")
	check(sniper.vision.active and not fighter.vision.active, "vision moves with control")
	check(team.camera.zoom == Vector2.ONE, "the camera zooms out to the Sniper's zoom after a switch")
	check(not team.try_switch(1), "switching to the active hero does nothing")
	check(not fighter.switch_cooldown.is_stopped() and is_equal_approx(fighter.switch_cooldown.wait_time, 3.0), "the hero you switch off gets a 3 s cooldown")
	check(sniper.switch_cooldown.is_stopped() and seer.switch_cooldown.is_stopped(), "the other heroes have no cooldown")
	_press("switch_3")
	await physics_frame
	check(team.active == seer, "switching to a hero that isn't on cooldown works right away")
	check(not team.try_switch(0) and team.active == seer, "the hero you just left can't be picked during its cooldown")

	# Teleport the leader across the room; the AI teammates walk after it.
	seer.set_physics_process(false)
	seer.global_position = Vector2(464, 272)
	seer.global_rotation = 0.0 # it turned toward the mouse while controlled; keep the spot behind it inside the room
	var spot := seer.global_position + fighter.follow_offset.rotated(seer.global_rotation)
	check(fighter.global_position.distance_to(spot) > Hero.FOLLOW_SLACK, "the teleport puts the teammate outside its free area")
	await wait(180)
	# A small margin: the teammate stops on the first frame it is inside the free area.
	check(fighter.global_position.distance_to(spot) <= Hero.FOLLOW_SLACK + 8.0, "AI teammates walk back into their free area behind the leader")
	check(fighter.global_position.distance_to(sniper.global_position) > 20.0, "teammates take different spots behind the leader")

	# An enemy in a teammate's clear line of fire gets shot.
	var target: Enemy
	for offset: Vector2 in [Vector2(60, 0), Vector2(0, 60), Vector2(-60, 0), Vector2(0, -60)]:
		if LineOfSight.is_clear(fighter, fighter.global_position, fighter.global_position + offset):
			target = spawn_target(fighter.global_position + offset)
			break
	await wait(60)
	check(damage_taken(target) > 0, "AI teammates shoot enemies they have a clear line to")

	# Teammates take no damage from hits and deal 90 %; the controlled hero takes and deals full.
	check(fighter.get_node("Hurtbox").take_hit(20) == 0, "a teammate takes no damage from a hit")
	check(seer.get_node("Hurtbox").take_hit(20) == 20, "the controlled hero takes full damage")
	check(_fired_damage(fighter, 15) == 14 and _fired_damage(seer, 15) == 15, "a teammate's bullets do 90 % damage (rounded)")
	var health_before := fighter.health.current
	var bullet_start := fighter.global_position + Vector2(-30, 0)
	check(LineOfSight.is_clear(fighter, bullet_start, fighter.global_position), "no wall between the test bullet and the teammate")
	var enemy_bullet := spawn_bullet(bullet_start, 0.0, 20, 200.0, true)
	enemy_bullet.hit_mask = 1 | 8 # walls + hero_hurtbox
	await wait(5)
	check(not is_instance_valid(enemy_bullet) and fighter.health.current == health_before, "an enemy bullet (even piercing) vanishes on a teammate for 0 damage")
	fighter.switch_cooldown.stop()
	check(team.try_switch(0), "after its cooldown the hero can be picked again")
	check(_fired_damage(fighter, 15) == 15 and _fired_damage(seer, 15) == 14, "switching gives the new active hero full damage")


func _fired_damage(hero: Hero, damage: int) -> int:
	hero.weapon.fire_projectile(0.0, damage)
	var projectile: Projectile = current_scene.get_child(-1)
	var dealt := projectile.damage
	projectile.free()
	return dealt


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
