class_name HUD
extends CanvasLayer
## The squad panel on the left. The Squad calls show_squad() once and set_active() on every switch.

const HERO_CARD := preload("res://ui/hero_card.tscn")

var _cards: Dictionary[Hero, HeroCard] = {}

@onready var _card_list: VBoxContainer = %Cards


func show_squad(heroes: Array[Hero]) -> void:
	for i in heroes.size():
		var card: HeroCard = HERO_CARD.instantiate()
		_card_list.add_child(card)
		card.show_hero(heroes[i], i + 1)
		_cards[heroes[i]] = card


func set_active(active: Hero) -> void:
	for hero in _cards:
		_cards[hero].set_active(hero == active)
