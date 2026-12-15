class_name LockRing
extends MultiMeshInstance3D
## Anel de letras no chão, em volta do alvo travado. Gira devagar.

const COUNT := 22
const GLYPHS := "-=~="
const RADIUS_M := 0.72
const HEIGHT_M := 0.06
const SPIN := 0.5
## Ao travar, o anel fecha sobre o alvo.
const CLOSE_PER_S := 14.0

@export var ramp: GlyphRamp

var target: Node3D:
	set(value):
		target = value
		visible = value != null
		_open = 1.0

var _open := 0.0
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = COUNT
	for i in COUNT:
		multimesh.set_instance_custom_data(i, Color(float(ramp.index_of(GLYPHS[i % GLYPHS.length()])), 0.0, 0.0, 1.0))
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(target):
		target = null
		return
	_time += delta
	_open *= exp(-CLOSE_PER_S * delta)
	global_position = target.get_global_transform_interpolated().origin
	var radius := RADIUS_M * (1.0 + _open * 0.9)
	for i in COUNT:
		var angle := TAU * i / COUNT + _time * SPIN
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(angle) * radius, HEIGHT_M, sin(angle) * radius)))
