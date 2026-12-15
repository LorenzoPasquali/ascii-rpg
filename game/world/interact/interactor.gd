class_name Interactor
extends RefCounted
## Escolhe com quem o E fala: o mais próximo ao alcance da mão.
## Quem está no grupo `interactable` tem `prompt()`, `can_interact()` e
## `interact(player)`.

signal changed(target: Node3D)

const GROUP := &"interactable"
const REACH_M := 1.8

var target: Node3D

var _had_target := false


func refresh(center: Vector3, options: Array[Node3D]) -> void:
	var nearest: Node3D = null
	var best := REACH_M
	for option in options:
		var away := option.global_position - center
		# A altura quase não conta, mas outro andar está fora de alcance.
		if absf(away.y) > REACH_M or not option.can_interact():
			continue
		var distance := Vector2(away.x, away.z).length()
		if distance <= best:
			best = distance
			nearest = option
	# O alvo antigo pode já ter sido apagado: aí ele não serve para comparar.
	var had := _had_target
	if had and is_instance_valid(target) and target == nearest:
		return
	if not had and nearest == null:
		return
	target = nearest
	_had_target = nearest != null
	changed.emit(target)
