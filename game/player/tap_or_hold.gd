class_name TapOrHold
extends RefCounted
## Uma tecla com duas funções: toque curto (esquiva) ou segurar (correr).

## A partir deste tempo, apertar vira "segurar".
const HOLD_S := 0.2
## Quanto um quadro da tela conta, no máximo. Numa travada a física roda
## vários passos de uma vez; sem este teto, um toque viraria "segurar".
const MAX_FRAME_S := 0.05

## Verdadeiro só na atualização em que a tecla foi solta depressa.
var tapped := false
var holding := false

var _pressed := false
var _held_s := 0.0
var _frame := -1
var _frame_s := 0.0


## `frame` é o número do quadro da tela (`Engine.get_process_frames()`).
func update(just_pressed: bool, just_released: bool, delta: float, frame: int) -> void:
	tapped = false
	if frame != _frame:
		_frame = frame
		_frame_s = 0.0
	if just_pressed:
		_pressed = true
		_held_s = 0.0
		# O resto deste quadro é tempo de antes do toque.
		_frame_s = MAX_FRAME_S
	elif _pressed:
		var counted := minf(delta, MAX_FRAME_S - _frame_s)
		_frame_s += counted
		_held_s += counted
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
