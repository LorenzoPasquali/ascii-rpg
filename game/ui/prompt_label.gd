class_name PromptLabel
extends Label
## Aviso do que o botão de interagir faz agora: "[E] descansar" ou "[A] descansar".

var _target: Node3D


func _ready() -> void:
	var controls := get_node_or_null("/root/Controls")
	if controls != null:
		controls.input_mode_changed.connect(_on_controls_updated)
		controls.bindings_changed.connect(_on_controls_updated)


func _on_controls_updated(_unused: Variant = null) -> void:
	_refresh()


func show_target(target: Node3D) -> void:
	_target = target
	_refresh()


func _refresh() -> void:
	visible = is_instance_valid(_target)
	if visible and _target.has_method("locked") and _target.locked():
		text = _target.prompt()
	elif visible:
		var controls := get_node_or_null("/root/Controls")
		var key: String = controls.action_label(&"interact", "E") if controls != null else "E"
		text = "[%s] %s" % [key, _target.prompt()]
