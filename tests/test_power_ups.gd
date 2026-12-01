extends GameTest
## Power-ups (medkit, adrenaline) and side-mission rewards.

const MEDKIT := preload("res://levels/medkit.tscn")
const ADRENALINE := preload("res://levels/adrenaline.tscn")
const COLLECTIBLE := preload("res://levels/collectible.tscn")


func _run() -> void:
	await load_scene(TEST_ROOM, true)
	var team := squad()
	var fighter: Hero = team.heroes[0]
	var sniper: Hero = team.heroes[1]
	var seer: Hero = team.heroes[2]
	sniper.set_physics_process(false) # teammates stand where the test puts them
	seer.set_physics_process(false)

	# --- Medkit: heals every living hero, capped, only for the hero you control
	fighter.health.take_damage(100)
	sniper.health.take_damage(50)
	var fighter_before := fighter.health.current
	var sniper_before := sniper.health.current
	seer.health.take_damage(seer.health.current)
	var medkit := _spawn(MEDKIT, Vector2(176, 340))
	sniper.global_position = medkit.position
	await wait(3)
	check(is_instance_valid(medkit) and sniper.health.current == sniper_before, "an AI teammate can't pick up a power-up")
	sniper.global_position = Vector2(112, 112)
	fighter.global_position = medkit.position
	await wait(3)
	check(fighter.health.current == fighter_before + 40 and sniper.health.current == sniper_before + 40, "a medkit heals the whole living squad by 40")
	check(seer.health.current == 0, "a medkit doesn't bring back a dead hero")
	check(not is_instance_valid(medkit), "a power-up is used up")
	medkit = _spawn(MEDKIT, Vector2(240, 340))
	fighter.health.heal(fighter.health.max_health)
	fighter.health.take_damage(10)
	fighter.global_position = medkit.position
	await wait(3)
	check(fighter.health.current == fighter.health.max_health, "healing stops at max HP")

	# --- Adrenaline: faster for a while, then back to normal
	var adrenaline := _spawn(ADRENALINE, Vector2(112, 340))
	(adrenaline.effect as BoostEffect).seconds = 0.3
	fighter.global_position = adrenaline.position
	await wait(3)
	check(fighter.is_boosted() and sniper.is_boosted(), "adrenaline boosts every living hero")
	check(fighter.weapon.fire_rate_scale == 1.5, "a boosted hero fires 1.5x as fast")
	await wait(30)
	check(not fighter.is_boosted() and fighter.weapon.fire_rate_scale == 1.0, "the boost wears off")

	# --- Side-mission reward: a bonus item can carry an effect for the squad
	var bonus: Collectible = COLLECTIBLE.instantiate()
	bonus.required = false
	bonus.reward = ChargeEffect.new()
	bonus.position = Vector2(300, 300)
	current_scene.add_child(bonus)
	var charge_before := sniper.ultimate.charge
	fighter.global_position = bonus.position
	await wait(3)
	check(sniper.ultimate.charge >= charge_before + 50.0 - 0.01 or sniper.ultimate.is_full(), "collecting a side-mission item gives its reward (+50 % ultimate)")


func _spawn(scene: PackedScene, at: Vector2) -> PowerUp:
	var power_up: PowerUp = scene.instantiate()
	power_up.position = at
	current_scene.add_child(power_up)
	return power_up
