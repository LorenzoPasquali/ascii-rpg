class_name VoiceBurst
extends GPUParticles3D
## O grito à vista: letras que saem em leque. Só enfeite; quem bate é quem gritou.

const RAMP := preload("res://ascii/glyphs/glyph_ramp.tres")


static func open(source: Node3D, facing: Vector3, reach_m: float, arc_deg: float, high_m := 1.3) -> void:
	var made: VoiceBurst = load("res://world/magic/voice_burst.tscn").instantiate()
	source.get_parent().add_child(made)
	made.global_position = source.global_position + Vector3.UP * high_m + facing * 0.4
	made.rotation.y = atan2(facing.x, facing.z)
	var process := made.process_material as ParticleProcessMaterial
	process.spread = arc_deg * 0.5
	process.initial_velocity_min = reach_m / made.lifetime * 0.85
	process.initial_velocity_max = reach_m / made.lifetime
	made.restart()
	made.finished.connect(made.queue_free)


static func write_glyphs(emitter: GPUParticles3D, glyphs: String) -> void:
	var indices := PackedFloat32Array()
	for ch in glyphs:
		indices.append(float(maxi(RAMP.index_of(ch), 0)))
	(emitter.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func _ready() -> void:
	write_glyphs(self, "AOo.")
