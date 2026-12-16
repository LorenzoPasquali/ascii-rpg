class_name ItemCatalog
extends RefCounted
## Todos os utilizáveis do jogo, e quanto ele tem de cada um.

const DIR := "res://items/types/"
const IDS: Array[StringName] = [&"heal_flask", &"stamina_potion", &"strength_potion"]
## Com o que se começa nos espaços C e V.
const FIRST_BELT: Array[StringName] = [&"heal_flask", &"stamina_potion"]
## O que se acha não passa disto; o frasco, das doses dele.
const MAX_FOUND := 99


static func find(id: StringName) -> ItemData:
	return load(DIR + String(id) + ".tres") if id in IDS else null


static func cap(item: ItemData) -> int:
	return item.start_count if item.refills_at_rest else MAX_FOUND


## Quem não está no arquivo tem a quantidade inicial.
static func count_of(progress: Progress, id: StringName) -> int:
	var item := find(id)
	if item == null:
		return 0
	return clampi(progress.counts.get(id, item.start_count), 0, cap(item))


## Acrescenta o que achou. Devolve quanto ficou.
static func add(progress: Progress, id: StringName, amount: int) -> int:
	var item := find(id)
	if item == null:
		return 0
	progress.counts[id] = clampi(count_of(progress, id) + amount, 0, cap(item))
	progress.changed.emit()
	return progress.counts[id]
