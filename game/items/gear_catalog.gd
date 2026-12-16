class_name GearCatalog
extends RefCounted
## Tudo o que pode ser equipado no jogo.

const DIR := "res://items/gear/"
const IDS: Array[StringName] = [&"rusty_sword", &"sword", &"shield", &"claw"]
## Com o que se começa, e o que volta para a mão quando o arquivo vem torto.
const FIRST_RIGHT := &"rusty_sword"
const FIRST_LEFT := &"claw"


## `null` se não existe.
static func find(id: StringName) -> GearData:
	return load(DIR + String(id) + ".tres") if id in IDS else null


static func fits(id: StringName, hand: Fighter.Hand) -> bool:
	var gear := find(id)
	return gear != null and (hand == Fighter.Hand.LEFT or not gear.left_only)
