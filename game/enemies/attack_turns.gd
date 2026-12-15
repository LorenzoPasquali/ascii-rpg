class_name AttackTurns
extends RefCounted
## A vez de atacar, dividida pelo grupo: um por vez, com uma pausa entre
## eles. É o que deixa três inimigos juntos difíceis, mas justos.

const AT_ONCE := 1
const GAP_S := 0.5

var _holders: Array[int] = []
var _gap := 0.0


## Pede a vez, ou confirma que ainda a tem.
func ask(who: Object) -> bool:
	var id := who.get_instance_id()
	if id in _holders:
		return true
	if _gap > 0.0 or _holders.size() >= AT_ONCE:
		return false
	_holders.append(id)
	return true


func release(who: Object) -> void:
	_drop(who.get_instance_id())


func tick(delta: float) -> void:
	# Quem foi apagado da cena devolve a vez.
	for id: int in _holders.duplicate():
		if not is_instance_id_valid(id):
			_drop(id)
			return
	_gap = maxf(_gap - delta, 0.0)


func _drop(id: int) -> void:
	if id in _holders:
		_holders.erase(id)
		_gap = GAP_S
