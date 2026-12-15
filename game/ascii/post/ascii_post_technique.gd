class_name AsciiPostTechnique
extends AsciiTechnique
## Técnica (a): desenha os sólidos numa imagem minúscula (um pixel por
## célula) e troca cada pixel por um glifo.
##
## Limites conhecidos: um tamanho de célula só para tudo, e os efeitos da
## camada `fx` (grama, água, chuva) não sabem que sólido está na frente.

const SHADER := preload("res://ascii/post/ascii_post.gdshader")
const LAYER_SOLIDS := 1
const LAYER_FX := 2

var _main_camera: Camera3D
var _main_mask := 0
var _viewport: SubViewport
var _mini_camera: Camera3D
var _screen: MeshInstance3D
var _material: ShaderMaterial
var _cell_px := Vector2(8, 12)


## Quantas células cabem na janela, contando as cortadas na borda.
static func cell_grid_size(window_px: Vector2i, cell_px: Vector2) -> Vector2i:
	return Vector2i((Vector2(window_px) / cell_px).ceil())


func _ready() -> void:
	# Depois da câmera principal, para copiar a posição já atualizada.
	process_priority = 20


func activate(_content: Node3D, camera: Camera3D, style: AsciiStyle) -> void:
	_main_camera = camera
	_main_mask = camera.cull_mask
	camera.cull_mask = LAYER_FX

	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_mini_camera = Camera3D.new()
	_mini_camera.cull_mask = LAYER_SOLIDS
	_viewport.add_child(_mini_camera)
	_mini_camera.current = true

	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("scene_cells", _viewport.get_texture())
	_material.set_shader_parameter("background", style.background)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_screen = MeshInstance3D.new()
	_screen.mesh = quad
	_screen.material_override = _material
	_screen.layers = LAYER_FX
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O shader ignora a posição do nó: a malha nunca pode ser descartada.
	_screen.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	add_child(_screen)

	get_window().size_changed.connect(_refresh_grid)
	_refresh_grid()


func deactivate() -> void:
	if _main_camera == null:
		return
	get_window().size_changed.disconnect(_refresh_grid)
	_main_camera.cull_mask = _main_mask
	_main_camera = null
	for node: Node in [_viewport, _screen]:
		remove_child(node)
		node.queue_free()


func update_cells(scenery_px: Vector2, _character_px: Vector2) -> void:
	_cell_px = scenery_px
	_refresh_grid()


func _process(_delta: float) -> void:
	if _main_camera == null:
		return
	_mini_camera.global_transform = _main_camera.global_transform
	_frame_mini_camera()


func _refresh_grid() -> void:
	if _main_camera == null:
		return
	var grid := cell_grid_size(get_window().size, _cell_px)
	# A câmera só sabe desenhar pixels quadrados e a célula é mais alta que
	# larga: a miniatura tem um pixel por célula na largura e um pouco mais
	# de um na altura.
	_viewport.size = Vector2i(grid.x, ceili(grid.y * _cell_px.y / _cell_px.x))
	_material.set_shader_parameter("cell_px", _cell_px)
	_material.set_shader_parameter("covered_px", Vector2(_viewport.size) * _cell_px.x)


## A miniatura cobre a janela mais a sobra das células cortadas à direita e
## embaixo; a lente é deslocada para as duas imagens coincidirem.
func _frame_mini_camera() -> void:
	var window_px := Vector2(get_window().size)
	var covered_px := Vector2(_viewport.size) * _cell_px.x
	var near := _main_camera.near
	var meters_per_px := 2.0 * near * tan(deg_to_rad(_main_camera.fov) * 0.5) / window_px.y
	var extra := (covered_px - window_px) * 0.5 * meters_per_px
	_mini_camera.set_frustum(covered_px.y * meters_per_px, Vector2(extra.x, -extra.y), near, _main_camera.far)
