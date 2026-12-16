class_name FireBreath
extends Node3D
## O sopro de fogo: um jato que sai da boca e varre de um lado ao outro. O que
## se vê é o que queima: parede e coluna cortam os dois.

const TICK_S := 0.25
const WORLD_MASK := 0b0001
const PLAYER_MASK := 0b0010
## O fogo passa pelo escudo pela metade.
const PIERCES := 0.5
## Meia largura do jato: na boca e a cada metro.
const NARROW_M := 0.4
const WIDER := 0.17
const CHEST_M := 0.95
const LIFE_S := 0.5
const LIGHT := 5.0

## Letras das chamas, da mais cheia à mais rala.
const GLYPHS := "&*+."

@export var ramp: GlyphRamp
@export var jet: GPUParticles3D
@export var sparks: GPUParticles3D
@export var scorch: GPUParticles3D
@export var light: OmniLight3D

var burning := false
## Até onde vai agora, a partir da boca.
var length_m := 0.0

var _owner: Node3D
var _attack: AttackData
var _wait := 0.0
var _from := Vector3.ZERO
var _way := Vector3.BACK
var _time := 0.0


func _ready() -> void:
	top_level = true
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(sparks.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)
	stop()


## No aviso, a garganta acende: `amount` de 0 a 1.
func charge(mouth: Transform3D, amount: float) -> void:
	global_position = mouth.origin
	light.visible = amount > 0.02
	light.light_energy = LIGHT * 0.45 * amount * amount


func start(attack: AttackData, source: Node3D) -> void:
	_attack = attack
	_owner = source
	burning = true
	_wait = 0.0
	jet.emitting = true
	sparks.emitting = true
	scorch.emitting = true


func stop() -> void:
	burning = false
	jet.emitting = false
	sparks.emitting = false
	scorch.emitting = false
	light.visible = false


## `way`: para onde o jato vai, no plano do chão. Devolve quem queimou.
func burn(mouth: Transform3D, way: Vector3, delta: float) -> Array[Hurtbox]:
	var burned: Array[Hurtbox] = []
	if not burning:
		return burned
	_time += delta
	_from = mouth.origin
	_way = Vector3(way.x, 0, way.z).normalized()
	length_m = _clear(_floor_point(_from), _attack.reach_m - _flat(_from - _owner.global_position).dot(_way))
	_draw()
	_wait -= delta
	while _wait <= 0.0:
		_wait += TICK_S
		for box in _reached():
			var hit := Hit.new(_attack.damage, _way, false, _owner)
			hit.freeze_s = 0.0
			hit.pierces = PIERCES
			hit.staggers = false
			hit.parryable = false
			box.strike(hit)
			burned.append(box)
	return burned


## Este ponto está dentro do jato, sem parede no meio?
func covers(point: Vector3, extra := 0.0) -> bool:
	if not burning:
		return false
	var to := _flat(point - _from)
	var along := to.dot(_way)
	if along < 0.0 or along > length_m + extra:
		return false
	if (to - _way * along).length() > NARROW_M + WIDER * along + extra:
		return false
	var start_at := _floor_point(_from)
	var query := PhysicsRayQueryParameters3D.create(start_at, Vector3(point.x, start_at.y, point.z), WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _reached() -> Array[Hurtbox]:
	var found: Array[Hurtbox] = []
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = length_m + 1.0
	query.shape = ball
	query.transform.origin = _floor_point(_from)
	query.collision_mask = PLAYER_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		var box := result.collider as Hurtbox
		if box != null and covers(box.global_position, box.radius_m * 0.5):
			found.append(box)
	return found


## Quanto o jato anda até a primeira parede.
func _clear(from: Vector3, wanted: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + _way * wanted, WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return maxf(_flat(hit.position - from).length() if not hit.is_empty() else wanted, 0.3)


## À altura do peito de quem apanha.
func _floor_point(at: Vector3) -> Vector3:
	return Vector3(at.x, _owner.global_position.y + CHEST_M, at.z)


func _draw() -> void:
	var end := _floor_point(_from) + _way * length_m + Vector3.DOWN * (CHEST_M - 0.35)
	global_transform = Transform3D(Basis.looking_at(end - _from), _from)
	var far := _from.distance_to(end)
	var process := jet.process_material as ParticleProcessMaterial
	process.initial_velocity_min = far / LIFE_S * 0.75
	process.initial_velocity_max = far / LIFE_S
	process.spread = rad_to_deg(atan(WIDER)) + 2.0
	light.position = Vector3(0, 0.6, -far * 0.55)
	light.visible = true
	light.light_energy = LIGHT * (1.0 + 0.18 * sin(_time * 31.0) + 0.1 * sin(_time * 53.0))
	scorch.global_transform = Transform3D(Basis(Vector3.UP, atan2(_way.x, _way.z)), Vector3(_from.x, _owner.global_position.y + 0.12, _from.z) + _way * length_m * 0.72)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
