class_name GameCamera
extends Camera3D
## Câmera alta na diagonal que segue um alvo. O jogador não a controla; o
## `zoom` fica para o laboratório e para momentos especiais.

signal zoom_changed(zoom: float)

const PITCH_DEG := 40.0
const PITCH_MIN_DEG := 22.0
const PITCH_MAX_DEG := 65.0
const YAW_DEG := 45.0
const ORBIT_YAW_DEG_PER_S := 135.0
const ORBIT_PITCH_DEG_PER_S := 85.0
const DISTANCE_M := 12.0
const FOV_DEG := 40.0
const ZOOM_MIN := 0.75
const ZOOM_MAX := 2.0
const ZOOM_STEP := 1.1
const LAYERS_SEEN := 0b011
## Quanto maior, mais colada no alvo.
const FOLLOW_PER_S := 10.0
const FOCUS_SHARE := 0.3
const FOCUS_MAX_M := 3.0
const SHAKE_M := 0.22
const SHAKE_FADE_PER_S := 2.6

## Se tiver `camera_point()`, é esse o ponto seguido.
@export var target: Node3D

## Maior = mais perto.
var zoom := 1.0:
	set(value):
		var clamped := clampf(value, ZOOM_MIN, ZOOM_MAX)
		if is_equal_approx(clamped, zoom):
			return
		zoom = clamped
		RenderingServer.global_shader_parameter_set(&"ascii_focus_m", DISTANCE_M / zoom)
		zoom_changed.emit(zoom)

## Alvo travado: a câmera se desloca um pouco para ele.
var focus: Node3D
## Sem alvo travado, o que também precisa caber na tela (o chefe da luta).
var company: Node3D
## 0 desliga o tremor (para a opção do menu).
var shake_scale := 1.0
## Deslocamento do tremor neste quadro. Quem lê a mira desconta isto.
var shake_offset := Vector3.ZERO
## Ângulos atuais da órbita (começam no padrão e giram pelo analógico direito).
var yaw_deg := YAW_DEG
var pitch_deg := PITCH_DEG
## Desliga a rotação pelo analógico direito quando necessário.
var orbit_locked := false

var _point := Vector3.ZERO
var _trauma := 0.0
var _shake_time := 0.0


## Aproxima `from` de `to` no mesmo ritmo em qualquer taxa de quadros.
static func follow(from: Vector3, to: Vector3, delta: float) -> Vector3:
	return from.lerp(to, 1.0 - exp(-FOLLOW_PER_S * delta))


func _ready() -> void:
	RenderingServer.global_shader_parameter_set(&"ascii_focus_m", DISTANCE_M / zoom)
	fov = FOV_DEG
	near = 0.5
	far = 120.0
	# Sólidos + efeitos. A camada 3 é só da câmera do reflexo da água, e é
	# por ela que o material ASCII sabe que está num reflexo.
	cull_mask = LAYERS_SEEN
	rotation_degrees = Vector3(-pitch_deg, yaw_deg, 0.0)
	# Anda no quadro de desenho, então a interpolação da física não vale aqui.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Depois do alvo, para não ficar um quadro atrasada.
	process_priority = 10
	snap_to_target()


func _process(delta: float) -> void:
	if target == null:
		return
	_step_orbit(delta)
	_point = follow(_point, _target_point(), delta)
	_step_shake(delta)
	_place()


## Gira e inclina a câmera ao redor do personagem (usado pelo analógico direito).
func orbit(look: Vector2, delta: float, sensitivity := 1.0, invert_y := false) -> void:
	if look.length_squared() <= 0.0001:
		return
	yaw_deg = wrapf(yaw_deg - look.x * ORBIT_YAW_DEG_PER_S * sensitivity * delta, -180.0, 180.0)
	var pitch_dir := -1.0 if invert_y else 1.0
	pitch_deg = clampf(pitch_deg + look.y * pitch_dir * ORBIT_PITCH_DEG_PER_S * sensitivity * delta,
			PITCH_MIN_DEG, PITCH_MAX_DEG)
	rotation_degrees = Vector3(-pitch_deg, yaw_deg, 0.0)


## Volta a câmera ao ângulo diagonal padrão.
func reset_orbit() -> void:
	yaw_deg = YAW_DEG
	pitch_deg = PITCH_DEG
	rotation_degrees = Vector3(-pitch_deg, yaw_deg, 0.0)


func _step_orbit(delta: float) -> void:
	if orbit_locked or is_instance_valid(focus):
		return
	var controls := get_node_or_null("/root/Controls")
	if controls == null or controls.is_open():
		return
	orbit(controls.camera_look(), delta, controls.camera_sensitivity(), controls.invert_camera_y())


## Pula direto para o alvo, sem deslizar (começo, troca de área).
func snap_to_target() -> void:
	if target == null:
		return
	_point = _target_point()
	_trauma = 0.0
	shake_offset = Vector3.ZERO
	_place()


## Tremor de impacto, de 0 a 1. Golpes seguidos somam até 1.
func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _step_shake(delta: float) -> void:
	_trauma = maxf(_trauma - SHAKE_FADE_PER_S * delta, 0.0)
	_shake_time += delta
	var strength := _trauma * _trauma * SHAKE_M * shake_scale
	shake_offset = (global_basis.x * sin(_shake_time * 61.0) + global_basis.y * sin(_shake_time * 47.0 + 1.0)) * strength


func _place() -> void:
	global_position = _point + Vector3.UP + global_basis.z * (DISTANCE_M / zoom) + shake_offset


func _target_point() -> Vector3:
	var at := target.get_global_transform_interpolated().origin
	if target.has_method("camera_point"):
		at = target.call("camera_point")
	var other := focus if is_instance_valid(focus) else company
	if is_instance_valid(other):
		var to := other.global_position - at
		to.y = 0.0
		at += (to * FOCUS_SHARE).limit_length(FOCUS_MAX_M)
	return at
