class_name PowerCatalog
extends RefCounted
## Os poderes do jogo, na ordem em que as partes voltam.

const DIR := "res://combat/powers/"
const IDS: Array[StringName] = [&"grab", &"leap"]


static func find(id: StringName) -> PowerData:
	return load(DIR + String(id) + ".tres") if id in IDS else null


## Os que as partes já entregues trazem.
static func unlocked(altars: Array[StringName]) -> Array[StringName]:
	var made: Array[StringName] = []
	for id in IDS:
		if find(id).part in altars:
			made.append(id)
	return made
