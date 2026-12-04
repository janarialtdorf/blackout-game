extends GameTest
## Burning: a flamethrower hit sets a hero on fire (5 damage once a second); a new hit restarts
## the time without stacking; teammates burn for full damage; flames show only while burning; death stops it.


func _run() -> void:
	await load_scene(TEST_ROOM, true)
	var hero := solo_hero()
	hero.set_physics_process(false)
	hero.health.max_health = 1_000_000 # never wipe (and reload the room) mid-test
	var burn: BurnComponent = hero.get_node("BurnComponent")
	var hurtbox: Hurtbox = hero.get_node("Hurtbox")
	var flames: CPUParticles2D = burn.get_node("Flames")

	# A flamethrower-style pellet (hits walls + hero hurtboxes) from the left.
	var pellet: Projectile = preload("res://weapons/projectile.tscn").instantiate()
	pellet.position = hero.global_position - Vector2(60, 0)
	pellet.speed = 700.0
	pellet.max_distance = 100.0
	pellet.damage = 3
	pellet.hit_mask = 1 | 8
	pellet.burn_damage = 5
	pellet.burn_time = 5.0
	current_scene.add_child(pellet)
	await wait(10)
	check(burn.is_burning() and flames.emitting, "a flamethrower pellet sets the hero on fire, with flames")
	burn.extinguish()
	hero.health.max_health = 1_000_000

	hurtbox.ignite(5, 2.0)
	await wait(66) # 1.1 s
	check(lost(hero) == 5, "burning deals 5 damage after one second")
	await wait(90) # 2.6 s
	check(lost(hero) == 10 and not burn.is_burning() and not flames.emitting, "it stops after its time, flames off")

	hero.health.max_health = 1_000_000
	hurtbox.ignite(5, 2.0)
	await wait(90) # 1.5 s: one tick done
	hurtbox.ignite(5, 2.0) # restart the time
	await wait(36) # 2.1 s
	check(lost(hero) == 10, "a new hit doesn't stack: still 5 per second")
	await wait(84) # 3.5 s
	check(lost(hero) == 15 and not burn.is_burning(), "a new hit restarts the time: 2 s after it, not after the first")

	hero.health.max_health = 1_000_000
	hero.controlled = false
	hurtbox.ignite(5, 1.0)
	await wait(66)
	check(lost(hero) == 5, "an AI teammate burns for the full 5 damage")
	hero.controlled = true

	hurtbox.ignite(5, 5.0)
	hero.health.take_damage(hero.health.current)
	check(not burn.is_burning() and not flames.emitting, "a dead hero stops burning")


func lost(hero: Hero) -> int:
	return hero.health.max_health - hero.health.current
