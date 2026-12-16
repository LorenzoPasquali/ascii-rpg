@tool
class_name Entrance
extends Marker3D
## Onde o personagem aparece ao chegar nesta área. A seta azul (Z) não importa.

## Nome usado pelas saídas das outras áreas.
@export var id: StringName:
	set(value):
		id = value
		update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	return ["Dê um nome a esta entrada no campo Id."] if id == &"" else []
