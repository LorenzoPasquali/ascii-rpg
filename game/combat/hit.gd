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
## Joga quem apanha até esta distância; 0 só cambaleia.
var launch_m := 0.0
## Parte do dano que passa pelo escudo (o fogo).
var pierces := 0.0
## O fogo queima sem travar quem apanha: dá para correr para fora dele.
var staggers := true
## Escudo levantado na hora devolve o golpe. Chefe, fogo e rabo, não.
var parryable := true


func _init(p_damage: float, p_direction: Vector3, p_heavy: bool, p_source: Node3D) -> void:
	damage = p_damage
	direction = p_direction
	heavy = p_heavy
	source = p_source
