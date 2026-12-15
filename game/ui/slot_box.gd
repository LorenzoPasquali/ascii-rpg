class_name SlotBox
extends Label
## Um espaço de uso rápido: a tecla (ou botão do controle) em cima, o item no meio, quantos embaixo.

const EMPTY_ALPHA := 0.4
const SLOT_ACTIONS: Array[StringName] = [&"use_slot_1", &"use_slot_2"]

@export var key := "C"

var _belt: Belt
var _slot := 0


func _ready() -> void:
	var controls := get_node_or_null("/root/Controls")
	if controls != null:
		controls.input_mode_changed.connect(_on_controls_updated)
		controls.bindings_changed.connect(_on_controls_updated)


func _on_controls_updated(_unused: Variant = null) -> void:
	if _belt != null:
		_write()


func watch(belt: Belt, slot: int) -> void:
	if _belt != null and _belt.changed.is_connected(_write):
		_belt.changed.disconnect(_write)
	_belt = belt
	_slot = slot
	belt.changed.connect(_write)
	_write()


func _display_key() -> String:
	var controls := get_node_or_null("/root/Controls")
	if controls != null and _slot >= 0 and _slot < SLOT_ACTIONS.size():
		return controls.short_action_label(SLOT_ACTIONS[_slot], key)
	return key


func _write() -> void:
	var item := _belt.item(_slot)
	var count := _belt.count(_slot)
	var badge := _display_key()
	var top := "╭─%s─╮" % badge if badge.length() == 1 else "╭%s╮" % badge.substr(0, 3).rpad(3, "─")
	text = "%s\n│ %s │\n╰─%d─╯" % [top, item.glyph if item != null else " ", count]
	modulate.a = 1.0 if count > 0 else EMPTY_ALPHA
