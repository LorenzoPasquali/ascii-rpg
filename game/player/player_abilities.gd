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
@export var jump := false:
	set(value):
		if value == jump:
			return
		jump = value
		changed_ability.emit(&"jump")
