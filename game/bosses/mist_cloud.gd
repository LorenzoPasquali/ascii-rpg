class_name MistCloud
extends Node3D
## Nuvem escura do chefe do Pântano: quem está dentro enxerga pouco e perde
## um pouco de vida, sem cambalear.

const RADIUS_M := 4.0
const LIFE_S := 4.0
const TICK_S := 0.25
const BLIND_S := 0.6

@export var smoke: GPUParticles3D

var _damage_per_s := 5.0
var _source: Node3D
var _time := 0.0
var _wait := 0.0


const GLYPHS := "@%:."
const RAMP := preload("res://ascii/glyphs/glyph_ramp.tres")


func _glyphs() -> void:
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(RAMP.index_of(ch)))
	(smoke.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func _ready() -> void:
	_glyphs()


func start(damage_per_s: float, source: Node3D) -> void:
	_damage_per_s = damage_per_s
	_source = source
	smoke.emitting = true


func covers(point: Vector3) -> bool:
	var to := point - global_position
	return Vector2(to.x, to.z).length() <= RADIUS_M and absf(to.y) < 2.5


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= LIFE_S:
		smoke.emitting = false
		if _time >= LIFE_S + smoke.lifetime:
			queue_free()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += TICK_S
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not covers(player.global_position):
		return
	player.blind(BLIND_S)
	var hit := Hit.new(_damage_per_s * TICK_S, Vector3.FORWARD, false, _source)
	hit.staggers = false
	hit.parryable = false
	hit.freeze_s = 0.0
	player.hurtbox.strike(hit)
