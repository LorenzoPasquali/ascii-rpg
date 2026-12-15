class_name Hit
extends RefCounted
## Um golpe que chegou em alguém.

var damage: float
## No plano do chão, de quem bate para quem apanha.
var direction: Vector3
var heavy: bool
var source: Node3D
## Quanto os dois congelam no acerto.
var freeze_s := 0.05


func _init(p_damage: float, p_direction: Vector3, p_heavy: bool, p_source: Node3D) -> void:
	damage = p_damage
	direction = p_direction
	heavy = p_heavy
	source = p_source
