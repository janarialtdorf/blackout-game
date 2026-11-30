class_name NumberImage
extends TextureRect
## A hand-drawn digit from assets/ui/numbers/ that pops (starts big, settles) whenever it changes.
## 0 = hidden.

const DIGITS: Array[Texture2D] = [
	preload("res://assets/ui/numbers/1.png"),
	preload("res://assets/ui/numbers/2.png"),
	preload("res://assets/ui/numbers/3.png"),
	preload("res://assets/ui/numbers/4.png"),
	preload("res://assets/ui/numbers/5.png"),
]
const POP_SCALE := 1.4
const POP_TIME := 0.2

var number := 0


func show_number(value: int) -> void:
	if value == number:
		return
	number = value
	visible = value > 0
	if not visible:
		return
	texture = DIGITS[clampi(value, 1, DIGITS.size()) - 1] # shortcut: only 1-5 drawn, add images for longer timers
	pivot_offset = size / 2.0
	scale = Vector2.ONE * POP_SCALE
	create_tween().tween_property(self, ^"scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
