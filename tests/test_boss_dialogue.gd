extends GameTest
## Level 3's boss dialogues: one when the boss appears, one the first time it drops to half HP.
## A dialogue that starts while another is open waits for it. The boss also jams the HUD while it lives.


func _run() -> void:
	await load_scene("res://levels/level_3.tscn")
	Level.intros_enabled = true # loaded without the intro; the boss dialogues should still play
	var boss: Boss = current_scene.find_children("*", "Boss")[0]
	boss.target = squad().active
	await wait(2)
	var box := _open_box()
	check(box != null and paused, "the boss's first appearance opens a dialogue and pauses the game")
	check(box != null and box.get_node("%Name").text == "Boss", "the boss speaks first")

	boss.health.take_damage(1)
	check(_open_boxes() == 1, "a small hit doesn't start the half-health dialogue")
	boss.health.take_damage(boss.health.current - boss.health.max_health / 2)
	await process_frame
	check(_open_boxes() == 1, "the half-health dialogue waits for the open one")
	_finish(box)
	await process_frame
	box = _open_box()
	check(box != null and paused, "the half-health dialogue plays after the first ends")
	check(box != null and box.get_node("%Text").text.begins_with("Eyes blinded"), "it is the closing lines")
	_finish(box)
	await process_frame
	check(not paused, "the game resumes after the last dialogue")

	boss.health.take_damage(1)
	await process_frame
	check(_open_boxes() == 0, "the half-health dialogue plays only once")
	Level.intros_enabled = false

	# "System override": while the boss lives, the HUD and objective glitch now and then.
	var interference: Interference = current_scene.find_children("*", "Interference", false, false).front()
	check(interference != null, "the boss's appearance jams the HUD")
	var hud: CanvasLayer = squad().get_node("HUD")
	var jumped := false
	for i in 400: # glitches come every 2-4 s
		await process_frame
		if interference.is_glitching() and hud.offset != Vector2.ZERO:
			jumped = true
			break
	check(jumped, "the HUD jumps around during a glitch")
	boss.health.invulnerable = false
	boss.health.take_damage(boss.health.current)
	await process_frame
	check(not is_instance_valid(interference) and hud.offset == Vector2.ZERO, "killing the boss ends the interference and puts the HUD back")


func _open_boxes() -> int:
	return current_scene.find_children("*", "DialogueBox", false, false).filter(
		func(box: DialogueBox) -> bool: return box.visible).size()


func _open_box() -> DialogueBox:
	for box: DialogueBox in current_scene.find_children("*", "DialogueBox", false, false):
		if box.visible:
			return box
	return null


# Clicks through every line, as the player would.
func _finish(box: DialogueBox) -> void:
	while box.visible:
		box._next()
