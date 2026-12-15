class_name Belt
extends RefCounted
## Os espaços de uso rápido (C e V) e quanto resta de cada item. As
## quantidades moram no `Progress`, para serem gravadas junto.

signal changed

var items: Array[ItemData] = []

var _progress: Progress


func _init(progress: Progress, p_items: Array[ItemData]) -> void:
	_progress = progress
	items = p_items


func item(slot: int) -> ItemData:
	return items[slot] if slot >= 0 and slot < items.size() else null


func count(slot: int) -> int:
	var what := item(slot)
	if what == null:
		return 0
	return clampi(_progress.counts.get(what.id, what.start_count), 0, what.start_count)


func spend(slot: int) -> bool:
	var left := count(slot)
	if left <= 0:
		return false
	_progress.counts[item(slot).id] = left - 1
	changed.emit()
	return true


func refill() -> void:
	for what in items:
		if what.refills_at_rest:
			_progress.counts[what.id] = what.start_count
	changed.emit()
