class_name WeaponData
extends Resource
## O que uma mão segura: uma arma, com golpes, ou um escudo, que bloqueia.

## Peça que aparece na mão; vazio para a garra, que já é o braço.
@export var part: PackedScene
@export var light: Array[AttackData] = []
@export var heavy: AttackData

## Rastro do golpe: para onde a arma aponta na mão e de onde a onde, em metros.
@export var trail_axis := Vector3.BACK
@export var trail_from_m := 0.6
@export var trail_to_m := 1.28

@export_group("Escudo")
@export var blocks := false
@export var block_arc_deg := 140.0
@export var block_cost_per_damage := 1.2
