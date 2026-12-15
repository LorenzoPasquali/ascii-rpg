class_name AttackButton
extends RefCounted
## Um botão do mouse: guarda o clique por um instante, para valer assim que
## o golpe anterior terminar, e diz se continua apertado.

const BUFFER_S := 0.2

var held := false

var _wait := 0.0


func update(just_pressed: bool, pressed: bool, delta: float) -> void:
	held = pressed
	_wait = BUFFER_S if just_pressed else maxf(_wait - delta, 0.0)


func wants() -> bool:
	return _wait > 0.0


func consume() -> void:
	_wait = 0.0


func reset() -> void:
	held = false
	_wait = 0.0
