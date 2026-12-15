class_name PlayerRig
extends Node3D
## Boneco em partes trocáveis: juntas que giram e encaixes que recebem cada
## parte. A frente é +Z e a esquerda do personagem é +X.

signal part_changed(part: Node3D)

const SLOTS: Array[StringName] = [
	&"head", &"chest", &"arm_left", &"arm_right",
	&"hand_left", &"hand_right", &"leg_left", &"leg_right", &"waist",
]
const JOINT_OF := {
	&"head": ^"Body/Torso/Head", &"chest": ^"Body/Torso",
	&"arm_left": ^"Body/Torso/ArmLeft", &"arm_right": ^"Body/Torso/ArmRight",
	&"hand_left": ^"Body/Torso/ArmLeft/Elbow/HandLeft", &"hand_right": ^"Body/Torso/ArmRight/Elbow/HandRight",
	&"leg_left": ^"Body/Hips/LegLeft", &"leg_right": ^"Body/Hips/LegRight",
	## Onde a arma espera enquanto a mão segura outra coisa.
	&"waist": ^"Body/Hips/Waist",
}

## Encaixe -> cena da parte.
@export var starting_parts: Dictionary[StringName, PackedScene] = {}

var _parts: Dictionary[StringName, Node3D] = {}


func _ready() -> void:
	for slot in starting_parts:
		set_part(slot, starting_parts[slot])


## Troca a parte do encaixe; `null` esvazia.
func set_part(slot: StringName, scene: PackedScene) -> void:
	var old := get_part(slot)
	if old != null:
		old.get_parent().remove_child(old)
		old.queue_free()
		_parts.erase(slot)
	if scene == null:
		return
	var part: Node3D = scene.instantiate()
	joint(slot).add_child(part)
	_parts[slot] = part
	part_changed.emit(part)


func get_part(slot: StringName) -> Node3D:
	return _parts.get(slot)


func joint(slot: StringName) -> Node3D:
	return get_node(JOINT_OF[slot])
