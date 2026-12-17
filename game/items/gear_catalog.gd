class_name GearCatalog
extends RefCounted
## Tudo o que pode ser equipado no jogo.

const DIR := "res://items/gear/"
const IDS: Array[StringName] = [&"rusty_sword", &"sword", &"shield", &"claw", &"spear", &"greatsword", &"scythe",
	&"hood", &"jerkin", &"gloves", &"trousers",
	&"mail_head", &"mail_chest", &"mail_hands", &"mail_legs",
	&"plate_helm", &"plate_chest", &"plate_hands", &"plate_legs"]
## A roupa com que ele começa, por espaço do corpo.
const FIRST_WORN := {&"head": &"hood", &"chest": &"jerkin", &"hands": &"gloves", &"legs": &"trousers"}
## Com o que se começa, e o que volta para a mão quando o arquivo vem torto.
const FIRST_RIGHT := &"rusty_sword"
const FIRST_LEFT := &"claw"


## `null` se não existe.
static func find(id: StringName) -> GearData:
	return load(DIR + String(id) + ".tres") if id in IDS else null


static func fits(id: StringName, hand: Fighter.Hand) -> bool:
	var gear := find(id)
	return gear != null and gear.slot == &"hand" and (hand == Fighter.Hand.LEFT or not gear.left_only)


## Vai neste espaço do corpo.
static func fits_body(id: StringName, slot: StringName) -> bool:
	var gear := find(id)
	return gear != null and gear.slot == slot and slot != &"hand"
