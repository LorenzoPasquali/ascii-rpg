class_name GroundStrike
extends Node3D
## Golpe que sai do chão: ondas no lugar durante o aviso, depois um braço de
## lama que sobe e bate em quem ficou em cima. Some sozinho.

signal finished

const RADIUS_M := 1.3
const UP_S := 0.18
const STAY_S := 0.7
const DOWN_S := 0.5
const CHEST_M := 0.95
const PLAYER_MASK := 0b0010

@export var ripples: GPUParticles3D
@export var arm: Node3D

var _attack: AttackData
var _source: Node3D
var _warn_s := 0.0
var _time := 0.0
var _struck := false


const GLYPHS := "~-~."
const RAMP := preload("res://ascii/glyphs/glyph_ramp.tres")


func _glyphs() -> void:
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(RAMP.index_of(ch)))
	(ripples.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func _ready() -> void:
	_glyphs()
	arm.position.y = -2.4
	arm.visible = false


func start(attack: AttackData, source: Node3D, warn_s: float) -> void:
	_attack = attack
	_source = source
	_warn_s = warn_s
	ripples.emitting = true


func _physics_process(delta: float) -> void:
	_time += delta
	var after := _time - _warn_s
	if after < 0.0:
		return
	ripples.emitting = false
	arm.visible = true
	if not _struck:
		_struck = true
		_hit()
	if after < UP_S:
		arm.position.y = lerpf(-2.4, 0.0, smoothstep(0.0, 1.0, after / UP_S))
	elif after > UP_S + STAY_S:
		arm.position.y = lerpf(0.0, -2.4, smoothstep(0.0, 1.0, (after - UP_S - STAY_S) / DOWN_S))
	if after > UP_S + STAY_S + DOWN_S:
		finished.emit()
		queue_free()


## Quem está em cima apanha, uma vez.
func covers(point: Vector3) -> bool:
	var to := point - global_position
	return Vector2(to.x, to.z).length() <= RADIUS_M and absf(to.y) < 1.5


func _hit() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = RADIUS_M + 0.6
	query.shape = ball
	query.transform.origin = global_position + Vector3.UP * CHEST_M
	query.collision_mask = PLAYER_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		var box := result.collider as Hurtbox
		if box != null and covers(box.global_position):
			var hit := Hit.new(_attack.damage, Vector3.UP.cross(Vector3.RIGHT).normalized(), true, _source)
			hit.parryable = false
			hit.freeze_s = _attack.freeze_s
			box.strike(hit)
