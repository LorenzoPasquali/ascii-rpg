class_name PromptLabel
extends Label
## Aviso do que o E faz agora: "[E] descansar".


func show_target(target: Node3D) -> void:
	visible = target != null
	if target != null:
		text = "[E] %s" % target.prompt()
