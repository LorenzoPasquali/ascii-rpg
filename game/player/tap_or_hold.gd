class_name TapOrHold
extends RefCounted
## Uma tecla com duas funções: toque curto (esquiva) ou segurar (correr).

## A partir deste tempo, apertar vira "segurar".
const HOLD_S := 0.2

## Verdadeiro só na atualização em que a tecla foi solta depressa.
var tapped := false
var holding := false

var _pressed := false
var _held_s := 0.0


func update(just_pressed: bool, just_released: bool, delta: float) -> void:
	tapped = false
	if just_pressed:
		_pressed = true
		_held_s = 0.0
	elif _pressed:
		_held_s += delta
	if just_released:
		tapped = _pressed and not holding and _held_s < HOLD_S
		_pressed = false
	holding = _pressed and _held_s >= HOLD_S


## Esquece a tecla apertada (ex.: a janela perdeu o foco).
func reset() -> void:
	_pressed = false
	holding = false
	tapped = false
	_held_s = 0.0
