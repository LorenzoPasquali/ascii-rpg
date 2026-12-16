class_name PlayerAbilities
extends Resource
## O que o personagem já recuperou. No começo do jogo, nada.

signal changed_ability(ability: StringName)

@export var second_hand := false:
	set(value):
		if value == second_hand:
			return
		second_hand = value
		changed_ability.emit(&"second_hand")
## Os olhos do Pântano: ver longe no escuro e os afogados escondidos.
@export var eyes := false:
	set(value):
		if value == eyes:
			return
		eyes = value
		changed_ability.emit(&"eyes")
## Os ouvidos das Ruínas: aviso de golpe pelas costas e aparo maior.
@export var ears := false:
	set(value):
		if value == ears:
			return
		ears = value
		changed_ability.emit(&"ears")
@export var jump := false:
	set(value):
		if value == jump:
			return
		jump = value
		changed_ability.emit(&"jump")
