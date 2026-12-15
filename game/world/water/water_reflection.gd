class_name WaterReflection
extends Node3D
## Desenha a cena espelhada numa imagem pequena, que a água usa de reflexo.

const RESOLUTION_DIVISOR := 4
## Sólidos (1) + coisas que só o reflexo vê (3), como a lua.
const REFLECTED_LAYERS := 0b101
const MOON_DISTANCE_M := 60.0

## Aparece sempre no mesmo ponto do reflexo, como se estivesse no infinito.
@export var moon: Node3D
## Direção da lua vista pela câmera do reflexo (x = direita, y = cima).
@export var moon_offset := Vector2(0.24, 0.1)

var _viewport: SubViewport
var _camera: Camera3D


## Câmera espelhada no plano da água. A imagem sai de cabeça para baixo
## (um espelho de verdade não é uma rotação): o shader desvira.
static func mirror_transform(camera_xform: Transform3D, plane_y: float) -> Transform3D:
	var b := camera_xform.basis
	var flip := Vector3(1, -1, 1)
	var origin := camera_xform.origin
	origin.y = 2.0 * plane_y - origin.y
	return Transform3D(Basis(b.x * flip, -(b.y * flip), b.z * flip), origin)


func _ready() -> void:
	process_priority = 20  # depois da câmera principal
	_viewport = SubViewport.new()
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.cull_mask = REFLECTED_LAYERS
	# Como a câmera principal, ela anda no quadro de desenho.
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_viewport.add_child(_camera)
	_camera.current = true
	get_window().size_changed.connect(_refresh_size)
	_refresh_size()


func get_texture() -> ViewportTexture:
	return _viewport.get_texture()


func _process(_delta: float) -> void:
	var main := get_viewport().get_camera_3d()
	if main == null:
		return
	_camera.global_transform = mirror_transform(main.global_transform, global_position.y)
	_camera.fov = main.fov
	_camera.near = main.near
	_camera.far = main.far
	if moon != null:
		var b := _camera.global_basis
		var direction := -b.z + b.x * moon_offset.x + b.y * moon_offset.y
		moon.global_position = _camera.global_position + direction.normalized() * MOON_DISTANCE_M


## Só desenha o reflexo quando a água aparece na tela.
func set_active(on: bool) -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _refresh_size() -> void:
	_viewport.size = (get_window().size / RESOLUTION_DIVISOR).maxi(2)
