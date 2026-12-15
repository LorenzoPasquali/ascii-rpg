extends Node3D
## Laboratório do visual ASCII: vitrine dos efeitos, para conferir que nada
## quebrou. Liga/desliga o ASCII, a grama, a chuva e a masmorra.

const CELL_LIMITS := Vector2(4, 24)
const LEFT_NAMES: Array[String] = ["garra", "escudo", "espada"]
## A tecla N passa por estas turmas, nesta ordem.
const ENEMY_TURNS: Array[Array] = [[], ["lost_1"], ["lost_2"], ["lost_3"], ["lost_1", "lost_2", "lost_3"]]
const ENEMY_NAMES: Array[String] = ["nenhum", "arrastado", "ligeiro", "pesado", "os três"]
const ENEMY_POSTS: Array[Vector3] = [Vector3(0.4, 0, -4.6), Vector3(-2.6, 0, -3.6), Vector3(5.6, 0, -1.6)]

@export var style: AsciiStyle
@export var content: Node3D
@export var camera: GameCamera
@export var legend: Label
@export var stamina_bar: TextBar
@export var health_bar: TextBar
@export var fade: Fade
@export var lock_ring: LockRing
@export var player: Player
@export var enemies: EnemyGroup
@export var rain: Rain
@export_group("Modo masmorra")
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export_group("")
@export var ascii: AsciiObjectTechnique

var _ascii_on := false
var _grass_level := 2
var _rain_on := false
var _dungeon_on := false
var _enemy_turn := 0
var _ambient_energy := 1.0
var _scenery_px := Vector2.ZERO
var _character_px := Vector2.ZERO
var _scenery_base := Vector2.ZERO


func _ready() -> void:
	_scenery_base = style.scenery_cell_px
	_ambient_energy = world_environment.environment.ambient_light_energy
	rain.set_enabled(_rain_on)
	SolidCollision.build(content)
	RenderingServer.global_shader_parameter_set("ascii_glyph_atlas", style.glyph_ramp.atlas)
	RenderingServer.global_shader_parameter_set("ascii_glyph_count", float(style.glyph_ramp.glyph_count()))
	RenderingServer.global_shader_parameter_set("ascii_background", style.background)
	stamina_bar.watch(player.stamina)
	stamina_bar.add_theme_color_override("font_color", style.stamina)
	health_bar.watch(player.health)
	player.impact.connect(camera.shake)
	player.lock.changed.connect(_on_lock_changed)
	player.died.connect(_on_player_died)
	player.stepped_in_water.connect(func(at: Vector3): get_tree().call_group("lab_water", "add_ripple", at))
	camera.zoom_changed.connect(func(_zoom): _refresh_cells())
	_refresh_cells()
	set_ascii(true)
	# Partes trocadas com o jogo rodando também precisam virar letras.
	player.rig.part_changed.connect(ascii.convert)
	enemies.spawned.connect(ascii.convert)
	# No jogo o pulo é recuperado depois; aqui já vem ligado para testar.
	player.abilities.jump = true
	_update_legend()


func _process(_delta: float) -> void:
	# A escala muda quando a pessoa dá zoom no navegador ou troca de monitor.
	var screen_scale := _screen_scale()
	if not is_equal_approx(get_window().content_scale_factor, screen_scale):
		_refresh_cells()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("lab_raw"):
		set_ascii(not _ascii_on)
	elif event.is_action_pressed("lab_grass_density"):
		_grass_level = (_grass_level + 1) % GrassField.DENSITY_PER_M2.size()
		get_tree().call_group("lab_grass", "set_level", _grass_level)
		_set_dungeon(_dungeon_on)
	elif event.is_action_pressed("lab_rain"):
		_rain_on = not _rain_on
		rain.set_enabled(_rain_on)
	elif event.is_action_pressed("lab_dungeon"):
		_set_dungeon(not _dungeon_on)
	elif event.is_action_pressed("lab_second_hand"):
		player.abilities.second_hand = not player.abilities.second_hand
	elif event.is_action_pressed("lab_left_hand"):
		# Sem a segunda mão não há o que trocar: a primeira vez só a liga.
		if player.abilities.second_hand:
			player.cycle_left_weapon()
		player.abilities.second_hand = true
	elif event.is_action_pressed("lab_enemies"):
		_set_enemies((_enemy_turn + 1) % ENEMY_TURNS.size())
	elif event.is_action_pressed("lab_jump"):
		player.abilities.jump = not player.abilities.jump
	elif event.is_action_pressed("lab_zoom_in"):
		camera.zoom *= GameCamera.ZOOM_STEP
	elif event.is_action_pressed("lab_zoom_out"):
		camera.zoom /= GameCamera.ZOOM_STEP
	elif event.is_action_pressed("lab_cell_smaller"):
		_resize_cells(-1.0)
	elif event.is_action_pressed("lab_cell_bigger"):
		_resize_cells(1.0)
	else:
		return
	_update_legend()


## Desligado, mostra o 3D puro.
func set_ascii(on: bool) -> void:
	if on == _ascii_on:
		return
	_ascii_on = on
	# As letras não usam a sombra da Godot, e desenhar o mapa dela é caro.
	moon.shadow_enabled = not on
	if on:
		ascii.activate(content, style)
		ascii.update_cells(_scenery_px, _character_px)
	else:
		ascii.deactivate()
	_update_legend()


func _set_enemies(turn: int) -> void:
	_enemy_turn = turn
	var scenes: Array[PackedScene] = []
	for type: String in ENEMY_TURNS[turn]:
		scenes.append(load("res://enemies/types/%s.tscn" % type))
	# Na luta de verdade os bonecos de treino saem do caminho.
	for dummy: Node3D in get_tree().get_nodes_in_group("lab_dummies"):
		dummy.visible = scenes.is_empty()
		dummy.process_mode = PROCESS_MODE_INHERIT if scenes.is_empty() else PROCESS_MODE_DISABLED
	enemies.set_members(scenes, PackedVector3Array(ENEMY_POSTS))


## Masmorra: sem luar nem luz ambiente, só um círculo de luz no boneco.
func _set_dungeon(on: bool) -> void:
	_dungeon_on = on
	moon.visible = not on
	player.lantern.visible = on
	world_environment.environment.ambient_light_energy = 0.0 if on else _ambient_energy
	get_tree().call_group("lab_flowers", "set_visible", not on and _grass_level > 0)


func _on_lock_changed(target: Node3D) -> void:
	camera.focus = target
	lock_ring.target = target


## Cai, a tela escurece, e ele volta ao começo com tudo cheio.
func _on_player_died() -> void:
	await get_tree().create_timer(Fighter.DEATH_S).timeout
	fade.cross(func() -> void:
		player.revive()
		enemies.reset()
		camera.snap_to_target())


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
	get_tree().call_group("lab_water", "set_cell_px", _scenery_px)
	ascii.update_cells(_scenery_px, _character_px)
	_update_legend()


func _on_off(value: bool) -> String:
	return "sim" if value else "não"


func _update_legend() -> void:
	legend.text = "\n".join([
		"[0] letras: %s" % _on_off(_ascii_on),
		"[G] grama: nível %d" % _grass_level,
		"[R] chuva: %s   [L] masmorra: %s" % [_on_off(_rain_on), _on_off(_dungeon_on)],
		"[H] segunda mão: %s   [J] pulo: %s" % [_on_off(player.abilities.second_hand), _on_off(player.abilities.jump)],
		"[K] mão esquerda: %s" % (LEFT_NAMES[player.left_choice] if player.abilities.second_hand else "nada"),
		"[N] inimigos: %s" % ENEMY_NAMES[_enemy_turn],
		"[clique] golpe de cada mão   [Q] travar   [Tab] trocar alvo",
		"[ [ ] ou - = ] célula: %dx%d  personagem: %dx%d" % [_scenery_px.x, _scenery_px.y, _character_px.x, _character_px.y],
		"[roda do mouse] zoom: %.2f" % camera.zoom,
	])
