class_name LabCamera
extends Camera3D
## Câmera alta na diagonal que segue um alvo. O zoom pela roda do mouse
## existe só no laboratório.

signal zoom_changed(zoom: float)

const PITCH_DEG := 55.0
const YAW_DEG := 45.0
const DISTANCE_M := 14.0
const FOV_DEG := 40.0
const ZOOM_MIN := 0.75
const ZOOM_MAX := 2.0
const ZOOM_STEP := 1.1
const LAYERS_SEEN := 0b011

@export var target: Node3D

## Maior = mais perto.
var zoom := 1.0:
	set(value):
		var clamped := clampf(value, ZOOM_MIN, ZOOM_MAX)
		if is_equal_approx(clamped, zoom):
			return
		zoom = clamped
		zoom_changed.emit(zoom)

## Experimento: a câmera anda em passos de uma célula, para os glifos não
## "nadarem" sobre os objetos.
var snap_to_cells := false
## Célula atual em pixels reais (quem atualiza é o laboratório).
var cell_px := Vector2(8, 12)


## Arredonda a posição no plano da tela; a profundidade não muda.
static func snap_to_grid(pos: Vector3, view_basis: Basis, step: Vector2) -> Vector3:
	var local := pos * view_basis  # produto pela transposta = componentes na câmera
	local.x = snappedf(local.x, step.x)
	local.y = snappedf(local.y, step.y)
	return view_basis * local


func _ready() -> void:
	fov = FOV_DEG
	near = 0.5
	far = 120.0
	# Sólidos + efeitos. A camada 3 é só da câmera do reflexo da água, e é
	# por ela que o material ASCII sabe que está num reflexo.
	cull_mask = LAYERS_SEEN
	rotation_degrees = Vector3(-PITCH_DEG, YAW_DEG, 0.0)
	# Depois do boneco, para não ficar um quadro atrasada.
	process_priority = 10


func _process(_delta: float) -> void:
	if target == null:
		return
	var distance := DISTANCE_M / zoom
	var pos := target.global_position + Vector3.UP + global_basis.z * distance
	if snap_to_cells:
		var screen_h := float(get_viewport().get_visible_rect().size.y) * get_window().content_scale_factor
		var meters_per_px := 2.0 * distance * tan(deg_to_rad(fov) * 0.5) / screen_h
		pos = snap_to_grid(pos, global_basis, cell_px * meters_per_px)
	global_position = pos


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("lab_zoom_in"):
		zoom *= ZOOM_STEP
	elif event.is_action_pressed("lab_zoom_out"):
		zoom /= ZOOM_STEP
