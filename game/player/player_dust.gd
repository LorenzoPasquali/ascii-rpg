class_name PlayerDust
extends Node3D
## Poeira que o personagem levanta: um sopro ao pousar e ao esquivar, e um
## rastro leve correndo. Na água não há poeira: lá são os anéis.

## Da mais cheia à mais rala; sem `*` nem `o`, que são das flores.
const GLYPHS := "%=~-"

@export var ramp: GlyphRamp
@export var puff_emitter: GPUParticles3D
@export var trail: GPUParticles3D


func _ready() -> void:
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	for emitter: GPUParticles3D in [puff_emitter, trail]:
		(emitter.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func puff() -> void:
	puff_emitter.restart()


func puffing() -> bool:
	return puff_emitter.emitting


func set_running(on: bool) -> void:
	if trail.emitting != on:
		trail.emitting = on
