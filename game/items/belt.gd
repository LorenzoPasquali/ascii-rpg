class_name Belt
extends RefCounted
## Os espaços de uso rápido (C e V) e quanto resta de cada item. As
## quantidades moram no `Progress`, para serem gravadas junto.

signal changed

var items: Array[ItemData] = []

var _progress: Progress


## `p_items` é o que vai nos espaços de quem ainda não escolheu (`ItemCatalog.FIRST_BELT`).
func _init(progress: Progress, p_items: Array[ItemData]) -> void:
	_progress = progress
	if progress.belt.is_empty():
		for what in p_items:
			progress.belt.append(what.id)
	_read()


func item(slot: int) -> ItemData:
	return items[slot] if slot >= 0 and slot < items.size() else null


func count(slot: int) -> int:
	var what := item(slot)
	return ItemCatalog.count_of(_progress, what.id) if what != null else 0


func spend(slot: int) -> bool:
	var left := count(slot)
	if left <= 0:
		return false
	_progress.counts[item(slot).id] = left - 1
	changed.emit()
	return true


## Guarda o que achou, esteja ou não num espaço.
func add(id: StringName, amount: int) -> void:
	ItemCatalog.add(_progress, id, amount)
	changed.emit()


## Põe um utilizável num espaço. Se estava no outro, os dois trocam.
func assign(slot: int, id: StringName) -> bool:
	if slot < 0 or slot >= _progress.belt.size() or ItemCatalog.find(id) == null:
		return false
	var other := _progress.belt.find(id)
	if other >= 0:
		_progress.belt[other] = _progress.belt[slot]
	_progress.belt[slot] = id
	_read()
	_progress.changed.emit()
	changed.emit()
	return true


func refill() -> void:
	for id in ItemCatalog.IDS:
		var what := ItemCatalog.find(id)
		if what.refills_at_rest:
			_progress.counts[what.id] = what.start_count
	changed.emit()


func _read() -> void:
	items.clear()
	for id in _progress.belt:
		items.append(ItemCatalog.find(id))
