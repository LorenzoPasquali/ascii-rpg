class_name WeaponData
extends Resource
## O que uma mão segura: uma arma, com golpes, ou um escudo, que bloqueia.

## Peça que aparece na mão; vazio para a garra, que já é o braço.
@export var part: PackedScene
@export var light: Array[AttackData] = []
@export var heavy: AttackData
## Os golpes foram feitos para a mão esquerda; sem isto, para a direita.
@export var left_handed := false

## Rastro do golpe: para onde a arma aponta na mão e de onde a onde, em metros.
@export var trail_axis := Vector3.BACK
@export var trail_from_m := 0.6
@export var trail_to_m := 1.28

## Quanto a câmera treme quando o golpe pesado sai (o montante).
@export var heavy_shake := 0.0

@export_group("Escudo")
@export var blocks := false
@export var block_arc_deg := 140.0
@export var block_cost_per_damage := 1.2

var _mirror: WeaponData


## A mesma arma para esta mão: na outra, a lâmina sai do outro lado.
func for_hand(hand: Fighter.Hand) -> WeaponData:
	if blocks or left_handed == (hand == Fighter.Hand.LEFT):
		return self
	if _mirror == null:
		_mirror = duplicate()
		_mirror.left_handed = not left_handed
		_mirror.light = [] as Array[AttackData]
		for attack in light:
			_mirror.light.append(_flipped(attack))
		_mirror.heavy = _flipped(heavy)
	return _mirror


static func _flipped(attack: AttackData) -> AttackData:
	var copy: AttackData = attack.duplicate()
	copy.from_right = not attack.from_right
	return copy
