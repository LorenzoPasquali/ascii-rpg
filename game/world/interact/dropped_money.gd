class_name DroppedMoney
extends Node3D
## A moeda que ficou no chão quando o jogador morreu: um monte de letras
## claras que sobem devagar, com uma luz fria, para ser achado de longe.

signal taken

const GLYPHS := "&8*."

@export var ramp: GlyphRamp
@export var emitters: Array[GPUParticles3D] = []

var _amount := 0


func _ready() -> void:
	add_to_group(Interactor.GROUP)
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	for emitter in emitters:
		(emitter.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)
	_show()


## Com zero, some o que estava no chão.
func place(amount: int, at: Vector3) -> void:
	_amount = amount
	global_position = at
	reset_physics_interpolation()
	_show()


func prompt() -> String:
	return "recuperar"


func can_interact() -> bool:
	return _amount > 0


func interact(_player: Player) -> void:
	if _amount <= 0:
		return
	_amount = 0
	_show()
	taken.emit()


func _show() -> void:
	visible = _amount > 0
	for emitter in emitters:
		emitter.emitting = visible
		if visible:
			emitter.restart()
