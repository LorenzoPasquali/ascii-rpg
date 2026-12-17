class_name PowerCatalog
extends RefCounted
## Os poderes do jogo, na ordem em que as partes voltam.

const DIR := "res://combat/powers/"
const IDS: Array[StringName] = [&"grab", &"leap"]
## As magias da voz.
const SPELLS: Array[StringName] = [&"shout", &"lament", &"hush"]


static func find(id: StringName) -> PowerData:
	return load(DIR + String(id) + ".tres") if id in IDS or id in SPELLS else null


## Os que as partes já entregues trazem.
static func unlocked(altars: Array[StringName]) -> Array[StringName]:
	return _open(IDS, altars)


static func spells(altars: Array[StringName]) -> Array[StringName]:
	return _open(SPELLS, altars)


static func _open(ids: Array[StringName], altars: Array[StringName]) -> Array[StringName]:
	var made: Array[StringName] = []
	for id in ids:
		if find(id).part in altars:
			made.append(id)
	return made
