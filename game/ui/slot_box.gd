class_name SlotBox
extends Label
## Um espaço de uso rápido: a tecla em cima, o item no meio, quantos embaixo.

const EMPTY_ALPHA := 0.4

@export var key := "C"

var _belt: Belt
var _slot := 0


func watch(belt: Belt, slot: int) -> void:
	if _belt != null and _belt.changed.is_connected(_write):
		_belt.changed.disconnect(_write)
	_belt = belt
	_slot = slot
	belt.changed.connect(_write)
	_write()


func _write() -> void:
	var item := _belt.item(_slot)
	var count := _belt.count(_slot)
	text = "╭─%s─╮\n│ %s │\n╰─%d─╯" % [key, item.glyph if item != null else " ", count]
	modulate.a = 1.0 if count > 0 else EMPTY_ALPHA
