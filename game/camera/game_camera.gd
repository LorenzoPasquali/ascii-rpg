class_name GameCamera
extends Camera3D
## Câmera alta na diagonal que segue um alvo. O jogador não a controla; o
## `zoom` fica para o laboratório e para momentos especiais.

signal zoom_changed(zoom: float)

const PITCH_DEG := 55.0
const YAW_DEG := 45.0
const DISTANCE_M := 14.0
const FOV_DEG := 40.0
const ZOOM_MIN := 0.75
const ZOOM_MAX := 2.0
const ZOOM_STEP := 1.1
const LAYERS_SEEN := 0b011
## Quanto maior, mais colada no alvo.
const FOLLOW_PER_S := 10.0

## Se tiver `camera_point()`, é esse o ponto seguido.
@export var target: Node3D

## Maior = mais perto.
var zoom := 1.0:
	set(value):
		var clamped := clampf(value, ZOOM_MIN, ZOOM_MAX)
		if is_equal_approx(clamped, zoom):
			return
		zoom = clamped
		zoom_changed.emit(zoom)

var _point := Vector3.ZERO


## Aproxima `from` de `to` no mesmo ritmo em qualquer taxa de quadros.
static func follow(from: Vector3, to: Vector3, delta: float) -> Vector3:
	return from.lerp(to, 1.0 - exp(-FOLLOW_PER_S * delta))


func _ready() -> void:
	fov = FOV_DEG
	near = 0.5
	far = 120.0
	# Sólidos + efeitos. A camada 3 é só da câmera do reflexo da água, e é
	# por ela que o material ASCII sabe que está num reflexo.
	cull_mask = LAYERS_SEEN
	rotation_degrees = Vector3(-PITCH_DEG, YAW_DEG, 0.0)
	# Anda no quadro de desenho, então a interpolação da física não vale aqui.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Depois do alvo, para não ficar um quadro atrasada.
	process_priority = 10
	snap_to_target()


func _process(delta: float) -> void:
	if target == null:
		return
	_point = follow(_point, _target_point(), delta)
	_place()


## Pula direto para o alvo, sem deslizar (começo, troca de área).
func snap_to_target() -> void:
	if target == null:
		return
	_point = _target_point()
	_place()


func _place() -> void:
	global_position = _point + Vector3.UP + global_basis.z * (DISTANCE_M / zoom)


func _target_point() -> Vector3:
	if target.has_method("camera_point"):
		return target.call("camera_point")
	return target.get_global_transform_interpolated().origin
