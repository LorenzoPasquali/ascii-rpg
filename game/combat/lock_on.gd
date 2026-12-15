class_name LockOn
extends RefCounted
## Alvo travado: escolher, trocar e soltar sozinho.

signal changed(target: Node3D)

const REACH_M := 14.0
const LOSE_M := 18.0
## Quanto a distância pesa na escolha, perto do ângulo do olhar.
const DISTANCE_WEIGHT := 0.6

var target: Node3D


## Trava em quem está mais perto do olhar; travado, solta.
func toggle(center: Vector3, facing: Vector3, targets: Array[Node3D]) -> void:
	if target != null:
		release()
		return
	var best: Node3D = null
	var best_score := INF
	for candidate in _in_reach(center, targets):
		var to := _flat(candidate, center)
		var score := facing.angle_to(to) + to.length() / REACH_M * DISTANCE_WEIGHT
		if score < best_score:
			best = candidate
			best_score = score
	if best != null:
		_set_target(best)


## O próximo alvo no sentido do relógio (ou contrário), visto de cima.
func next(center: Vector3, targets: Array[Node3D], clockwise := true) -> void:
	if target == null:
		return
	var from := _angle(target, center)
	var best: Node3D = null
	var best_turn := INF
	for candidate in _in_reach(center, targets):
		if candidate == target:
			continue
		var diff := from - _angle(candidate, center) if clockwise else _angle(candidate, center) - from
		var turn := fposmod(diff, TAU)
		if turn < best_turn:
			best = candidate
			best_turn = turn
	if best != null:
		_set_target(best)


## Solta o alvo que morreu, sumiu ou ficou longe.
func refresh(center: Vector3) -> void:
	if target == null and not _had_target:
		return
	if not is_instance_valid(target) or not _lockable(target) or _flat(target, center).length() > LOSE_M:
		release()


func release() -> void:
	_set_target(null)


## Direção do alvo no chão, ou `fallback` se não há alvo ou ele está colado.
func facing(center: Vector3, fallback: Vector3) -> Vector3:
	if target == null:
		return fallback
	var to := _flat(target, center)
	return to.normalized() if to.length() > 0.1 else fallback


## Um alvo apagado da memória vira `null`; isto lembra que havia um.
var _had_target := false


func _set_target(value: Node3D) -> void:
	target = value
	_had_target = value != null
	changed.emit(value)


func _in_reach(center: Vector3, targets: Array[Node3D]) -> Array[Node3D]:
	return targets.filter(func(t: Node3D) -> bool: return _lockable(t) and _flat(t, center).length() <= REACH_M)


static func _lockable(node: Node3D) -> bool:
	return node.is_inside_tree() and (not node.has_method("can_be_locked") or node.call("can_be_locked"))


static func _flat(node: Node3D, center: Vector3) -> Vector3:
	var to := node.global_position - center
	to.y = 0.0
	return to


static func _angle(node: Node3D, center: Vector3) -> float:
	var to := _flat(node, center)
	return atan2(to.x, to.z)
