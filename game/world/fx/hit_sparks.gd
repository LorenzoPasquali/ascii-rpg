class_name HitSparks
extends Node3D
## Faíscas do acerto: letras cor de osso que saltam na direção do golpe.
## Reveza alguns emissores, para dois alvos no mesmo golpe terem cada um o seu.

const GLYPHS := "*+'."
const EMITTERS := 4

@export var ramp: GlyphRamp
@export var model: GPUParticles3D

var _emitters: Array[GPUParticles3D] = []
var _next := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(model.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)
	_emitters.append(model)
	for i in EMITTERS - 1:
		var copy: GPUParticles3D = model.duplicate()
		add_child(copy)
		_emitters.append(copy)


func burst(at: Vector3, direction: Vector3, heavy: bool) -> void:
	var emitter := _emitters[_next]
	_next = (_next + 1) % _emitters.size()
	emitter.global_transform = Transform3D(Basis.looking_at(-direction, Vector3.UP), at)
	emitter.amount_ratio = 1.0 if heavy else 0.55
	emitter.reset_physics_interpolation()
	emitter.restart()


func bursting() -> bool:
	return _emitters.any(func(e: GPUParticles3D) -> bool: return e.emitting)
