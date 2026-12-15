class_name BladeTrail
extends MultiMeshInstance3D
## Rastro do golpe: traços `- / | \` deixados no ar pela arma, que seguem o
## rumo do corte na tela e somem num instante.

const COUNT := 360
const LIFE_S := 0.2
const STROKES := "-/|\\"
const ROWS := 5
const STEPS := 8

@export var ramp: GlyphRamp

var _next := 0
var _now := 0.0
var _sampling := false
var _last := Transform3D.IDENTITY
var _strokes := PackedFloat32Array()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for ch in STROKES:
		_strokes.append(float(ramp.index_of(ch)))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = COUNT
	for i in COUNT:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(0.0, -1.0, 0.01, 0.0))


func _process(delta: float) -> void:
	_now += delta
	(material_override as ShaderMaterial).set_shader_parameter("now", _now)


## Chamada a cada quadro do golpe, com a junta da mão.
func sample(hand: Transform3D, weapon: WeaponData) -> void:
	if _sampling:
		for step in STEPS:
			var from := _last.interpolate_with(hand, float(step) / STEPS)
			var to := _last.interpolate_with(hand, float(step + 1) / STEPS)
			for row in ROWS:
				# Mais letras na ponta, onde o corte é mais rápido.
				var along := sqrt((row + randf()) / ROWS)
				var tip := weapon.trail_axis * lerpf(weapon.trail_from_m, weapon.trail_to_m, along)
				_put(to * tip, (to * tip) - (from * tip), along)
	_last = hand
	_sampling = true


func stop() -> void:
	_sampling = false


func is_sampling() -> bool:
	return _sampling


func _put(at: Vector3, way: Vector3, along: float) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis.IDENTITY, at))
	multimesh.set_instance_custom_data(_next, Color(_stroke(way), _now, LIFE_S * lerpf(0.6, 1.0, along), lerpf(0.65, 1.0, along)))
	_next = (_next + 1) % COUNT


## O traço que melhor segue `way` na tela.
func _stroke(way: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return _strokes[0]
	var flat := camera.global_basis.inverse() * way
	return _strokes[posmod(roundi(atan2(flat.y, flat.x) / (PI / 4.0)), 4)]
