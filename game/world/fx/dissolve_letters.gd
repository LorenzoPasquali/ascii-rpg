class_name DissolveLetters
extends Node3D
## O corpo que se desfaz: letras cinzentas que sobem devagar e somem.

const GLYPHS := "#%+."

@export var ramp: GlyphRamp
@export var emitter: GPUParticles3D

var _risen := false


func _ready() -> void:
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(emitter.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


## Só a primeira chamada conta. `middle` é o meio do corpo caído.
func rise(middle: Vector3) -> void:
	if _risen:
		return
	_risen = true
	position = middle + Vector3.UP * 0.15
	emitter.reset_physics_interpolation()
	emitter.restart()


func has_risen() -> bool:
	return _risen
