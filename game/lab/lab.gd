extends Node3D
## Laboratório do visual ASCII: troca de técnica e liga/desliga efeitos.

const CELL_LIMITS := Vector2(4, 24)

@export var style: AsciiStyle
@export var content: Node3D
@export var camera: LabCamera
@export var legend: Label
@export var walker: LabWalker
@export var rain: Rain
@export_group("Modo masmorra")
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
## Luz presa ao boneco, só na masmorra.
@export var lantern: OmniLight3D
@export_group("")
## Técnicas na ordem das teclas 1, 2 e 3 (a tecla 0 é o 3D puro).
@export var techniques: Array[AsciiTechnique] = []

## Técnica ligada ao abrir.
@export var initial_technique := 2

var _technique: AsciiTechnique = null
var _technique_index := 0
var _grass_level := 2
var _rain_on := false
var _dungeon_on := false
var _ambient_energy := 1.0
var _scenery_px := Vector2.ZERO
var _character_px := Vector2.ZERO
var _scenery_base := Vector2.ZERO


func _ready() -> void:
	_scenery_base = style.scenery_cell_px
	_ambient_energy = world_environment.environment.ambient_light_energy
	rain.set_enabled(_rain_on)
	RenderingServer.global_shader_parameter_set("ascii_glyph_atlas", style.glyph_ramp.atlas)
	RenderingServer.global_shader_parameter_set("ascii_glyph_count", float(style.glyph_ramp.glyph_count()))
	RenderingServer.global_shader_parameter_set("ascii_background", style.background)
	walker.stepped_in_water.connect(func(at: Vector3): get_tree().call_group("lab_water", "add_ripple", at))
	camera.zoom_changed.connect(func(_zoom): _refresh_cells())
	_refresh_cells()
	select_technique(initial_technique)


func _process(_delta: float) -> void:
	# A escala muda quando a pessoa dá zoom no navegador ou troca de monitor.
	var screen_scale := _screen_scale()
	if not is_equal_approx(get_window().content_scale_factor, screen_scale):
		_refresh_cells()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("lab_raw"):
		select_technique(0)
	elif event.is_action_pressed("lab_technique_a"):
		select_technique(1)
	elif event.is_action_pressed("lab_technique_b"):
		select_technique(2)
	elif event.is_action_pressed("lab_technique_c"):
		select_technique(3)
	elif event.is_action_pressed("lab_snap"):
		camera.snap_to_cells = not camera.snap_to_cells
	elif event.is_action_pressed("lab_grass_density"):
		_grass_level = (_grass_level + 1) % GrassField.DENSITY_PER_M2.size()
		get_tree().call_group("lab_grass", "set_level", _grass_level)
		_set_dungeon(_dungeon_on)
	elif event.is_action_pressed("lab_rain"):
		_rain_on = not _rain_on
		rain.set_enabled(_rain_on)
	elif event.is_action_pressed("lab_dungeon"):
		_set_dungeon(not _dungeon_on)
	elif event.is_action_pressed("lab_cell_smaller"):
		_resize_cells(-1.0)
	elif event.is_action_pressed("lab_cell_bigger"):
		_resize_cells(1.0)
	else:
		return
	_update_legend()


## 0 = 3D puro; 1, 2, 3 = técnicas. Ignora números sem técnica.
func select_technique(index: int) -> void:
	if index < 0 or index > techniques.size():
		return
	if _technique != null:
		_technique.deactivate()
	_technique_index = index
	_technique = null if index == 0 else techniques[index - 1]
	if _technique != null:
		_technique.activate(content, camera, style)
		_technique.update_cells(_scenery_px, _character_px)
	_update_legend()


## Masmorra: sem luar nem luz ambiente, só um círculo de luz no boneco.
func _set_dungeon(on: bool) -> void:
	_dungeon_on = on
	moon.visible = not on
	lantern.visible = on
	world_environment.environment.ambient_light_energy = 0.0 if on else _ambient_energy
	get_tree().call_group("lab_sparkles", "set_visible", not on and _grass_level > 0)


func _resize_cells(delta_px: float) -> void:
	var width := clampf(_scenery_base.x + delta_px, CELL_LIMITS.x, CELL_LIMITS.y)
	_scenery_base = style.scenery_cell_px * (width / style.scenery_cell_px.x)
	_refresh_cells()


func _screen_scale() -> float:
	return maxf(DisplayServer.screen_get_scale(), 0.5)


func _refresh_cells() -> void:
	var screen_scale := _screen_scale()
	# Textos acompanham a escala; a imagem 3D continua em pixels reais.
	get_window().content_scale_factor = screen_scale
	var proportion := _scenery_base.x / style.scenery_cell_px.x
	_scenery_px = AsciiStyle.cell_px_for(_scenery_base, screen_scale, camera.zoom)
	_character_px = AsciiStyle.cell_px_for(style.character_cell_px * proportion, screen_scale, camera.zoom)
	camera.cell_px = _scenery_px
	get_tree().call_group("lab_water", "set_cell_px", _scenery_px)
	if _technique != null:
		_technique.update_cells(_scenery_px, _character_px)
	_update_legend()


func _on_off(value: bool) -> String:
	return "sim" if value else "não"


func _update_legend() -> void:
	var names: PackedStringArray = ["3D puro", "(a) pós-processamento", "(b) material por objeto", "(c) híbrido"]
	legend.text = "\n".join([
		"[0-2] técnica: %s" % names[_technique_index],
		"[G] grama: nível %d" % _grass_level,
		"[R] chuva: %s   [L] masmorra: %s" % [_on_off(_rain_on), _on_off(_dungeon_on)],
		"[K] encaixar câmera: %s" % _on_off(camera.snap_to_cells),
		"[ [ ] ou - = ] célula: %dx%d  personagem: %dx%d" % [_scenery_px.x, _scenery_px.y, _character_px.x, _character_px.y],
		"[roda do mouse] zoom: %.2f" % camera.zoom,
	])
