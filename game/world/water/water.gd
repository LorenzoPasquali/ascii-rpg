class_name Water
extends Area3D
## Lago: superfície com glifos de ondulação, reflexo e anéis. Quem anda
## dentro dele chama `add_ripple`.

## Glifos de ondulação, na ordem que o shader espera.
const WAVE_GLYPHS := "-~=/\\()"

@export var style: AsciiStyle
@export var surface: MeshInstance3D
@export var reflection: WaterReflection
@export var on_screen: VisibleOnScreenNotifier3D

var _ripples := RippleSources.new()
## Relógio próprio: o TIME do shader recomeça sozinho de tempos em tempos.
var _time := 0.0
var _material: ShaderMaterial


func _ready() -> void:
	_material = surface.material_override
	var indices := PackedFloat32Array()
	for ch in WAVE_GLYPHS:
		indices.append(float(style.glyph_ramp.index_of(ch)))
	_material.set_shader_parameter("wave_glyphs", indices)
	_material.set_shader_parameter("water_color", style.water)
	_material.set_shader_parameter("ripples", _ripples.to_uniform())
	# Sem reflexo (água barrenta), nada a refletir: um quadrado preto.
	if reflection == null:
		var black := Image.create(2, 2, false, Image.FORMAT_RGB8)
		_material.set_shader_parameter("reflection_texture", ImageTexture.create_from_image(black))
		return
	_material.set_shader_parameter("reflection_texture", reflection.get_texture())
	on_screen.screen_entered.connect(reflection.set_active.bind(true))
	on_screen.screen_exited.connect(reflection.set_active.bind(false))
	reflection.set_active(on_screen.is_on_screen())


func _process(delta: float) -> void:
	_time += delta
	_material.set_shader_parameter("ripple_time", _time)


func add_ripple(world_position: Vector3) -> void:
	_ripples.add(Vector2(world_position.x, world_position.z), _time)
	_material.set_shader_parameter("ripples", _ripples.to_uniform())


func set_cell_px(cell_px: Vector2) -> void:
	_material.set_shader_parameter("cell_px", cell_px)
