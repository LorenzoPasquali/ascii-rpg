class_name StaminaBar
extends Label
## Barra de stamina feita de caracteres.

const WIDTH := 20
const FULL := "▓"
const EMPTY := "░"


## Com qualquer resto sobra um bloco aceso: ainda dá para agir.
static func format_bar(ratio: float, width: int) -> String:
	var filled := ceili(clampf(ratio, 0.0, 1.0) * width - 0.0001)
	return FULL.repeat(filled) + EMPTY.repeat(width - filled)


func watch(stamina: Stamina) -> void:
	stamina.changed.connect(_show)
	_show(stamina.current, stamina.maximum)


func _show(current: float, maximum: float) -> void:
	text = format_bar(current / maximum, WIDTH)
