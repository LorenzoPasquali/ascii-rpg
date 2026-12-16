extends GPUParticles3D
## A onda da badalada, em letras.

const GLYPHS := "Oo°."
const RAMP := preload("res://ascii/glyphs/glyph_ramp.tres")


func _ready() -> void:
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(maxi(RAMP.index_of(ch), 0)))
	(material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)
