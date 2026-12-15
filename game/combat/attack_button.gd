class_name AttackButton
extends RefCounted
## Um botão de ataque: guarda o clique por um instante, para valer assim que
## o golpe anterior terminar, e diz se continua apertado (ou se veio do
## gatilho dedicado de ataque pesado no controle, RT/LT).

const BUFFER_S := 0.2

var held := false
## Verdadeiro quando o golpe consumido veio do botão dedicado de pesado (RT/LT).
var heavy_requested := false
var heavy_held := false
## No controle, RB/LB ficam no ataque leve (o pesado vai para RT/LT).
var light_only := false

var _wait := 0.0
var _heavy_wait := 0.0


func update(just_pressed: bool, pressed: bool, delta: float,
		heavy_just_pressed := false, heavy_pressed := false,
		p_light_only := false) -> void:
	held = pressed or heavy_pressed
	heavy_held = heavy_pressed
	light_only = p_light_only and not heavy_pressed
	_wait = BUFFER_S if just_pressed else maxf(_wait - delta, 0.0)
	_heavy_wait = BUFFER_S if heavy_just_pressed else maxf(_heavy_wait - delta, 0.0)


func wants() -> bool:
	return _wait > 0.0 or _heavy_wait > 0.0


func wants_heavy() -> bool:
	return _heavy_wait > 0.0


func consume() -> void:
	heavy_requested = _heavy_wait > 0.0
	_wait = 0.0
	_heavy_wait = 0.0


func reset() -> void:
	held = false
	heavy_requested = false
	heavy_held = false
	light_only = false
	_wait = 0.0
	_heavy_wait = 0.0
