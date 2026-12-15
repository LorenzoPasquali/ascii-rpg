extends Node3D
## Laboratório do visual ASCII: vitrine dos efeitos, para conferir que nada
## quebrou. Liga/desliga o ASCII, a grama, a chuva e a masmorra.

const CELL_LIMITS := Vector2(4, 24)
const LEFT_NAMES: Array[String] = ["garra", "escudo", "espada"]
## A tecla N passa por estas turmas, nesta ordem.
const ENEMY_TURNS: Array[Array] = [[], ["lost_1"], ["lost_2"], ["lost_3"], ["lost_1", "lost_2", "lost_3"]]
const ENEMY_NAMES: Array[String] = ["nenhum", "arrastado", "ligeiro", "pesado", "os três"]
## Nome desta área no arquivo do progresso.
const AREA := &"lab"
## Primeiro se vê o gesto de ajoelhar; depois a tela escurece.
const SEE_KNEEL_S := 0.5
## Moeda da tecla M, só para testar.
const TEST_MONEY := 500
const BOOSTED := Color(1.5, 1.6, 1.3)
## Longe do descanso: eles renascem com o jogador ainda ajoelhado lá.
const ENEMY_POSTS: Array[Vector3] = [Vector3(-3.0, 0, -1.0), Vector3(-4.5, 0, 0.0), Vector3(-4.0, 0, -2.5)]

@export var style: AsciiStyle
@export var content: Node3D
@export var camera: GameCamera
@export var legend: Label
@export var stamina_bar: TextBar
@export var health_bar: TextBar
@export var fade: Fade
@export var lock_ring: LockRing
@export var prompt: PromptLabel
@export var money: MoneyLabel
@export var slots: Array[SlotBox] = []
## Só aparece quando o navegador não guarda nada.
@export var notice: Label
@export var level_panel: LevelPanel
@export var dropped: DroppedMoney
@export var letters: MoneyLetters
@export var player: Player
@export var enemies: EnemyGroup
@export var rain: Rain
@export_group("Modo masmorra")
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export_group("")
@export var ascii: AsciiObjectTechnique

## Onde o progresso mora. Os testes trocam antes de abrir a cena.
var save_path := "user://progress.json"

var _ascii_on := false
var _grass_level := 1
var _rain_on := true
var _dungeon_on := false
var _enemy_turn := 0
var _ambient_energy := 1.0
var _scenery_px := Vector2.ZERO
var _character_px := Vector2.ZERO
var _scenery_base := Vector2.ZERO
var _file: SaveFile
## Há o que gravar; grava uma vez por quadro, no máximo.
var _unsaved := false
var _start := Vector3.ZERO
## Onde ele está descansando.
var _resting_at: RestPoint


func _ready() -> void:
	_scenery_base = style.scenery_cell_px
	_ambient_energy = world_environment.environment.ambient_light_energy
	rain.set_enabled(_rain_on)
	get_tree().call_group("lab_grass", "set_level", _grass_level)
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
	enemies.killed.connect(_on_enemy_killed)
	player.interactor.changed.connect(prompt.show_target)
	prompt.show_target(null)
	dropped.taken.connect(_on_money_taken)
	for point: RestPoint in get_tree().get_nodes_in_group("rest_point"):
		point.rested.connect(_on_rested)
	level_panel.leveled.connect(_on_leveled)
	level_panel.closed.connect(player.leave_menu)
	player.health.changed.connect(func(_current: float, _maximum: float) -> void: _unsaved = true)
	player.abilities.changed_ability.connect(func(_ability: StringName) -> void: _unsaved = true)
	_start = player.global_position
	_file = SaveFile.new(save_path)
	var saved := _file.read()
	_begin(saved if _file.found else _new_game())
	_update_legend()


## Aba escondida ou janela fechando: pode ser a última chance de gravar.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] \
			and _file != null:
		_save()


func _process(_delta: float) -> void:
	if _unsaved:
		_save()
	# Com a poção, a barra de stamina brilha.
	stamina_bar.modulate = BOOSTED if player.stamina.is_boosted() else Color.WHITE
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
	elif event.is_action_pressed("lab_erase_progress"):
		_erase_progress()
	elif event.is_action_pressed("lab_money"):
		player.progress.earn(TEST_MONEY)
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


## Cai, a tela escurece, e ele volta ao último descanso com tudo cheio. A
## moeda vai para o chão já, e no arquivo também: fechar a aba não a salva.
func _on_player_died() -> void:
	player.progress.drop(AREA, player.safe_position())
	player.belt.refill()
	dropped.place(player.progress.dropped_money, player.progress.dropped_at)
	_save()
	await get_tree().create_timer(Fighter.DEATH_S).timeout
	_in_the_dark(func() -> void:
		player.revive(_return_place())
		enemies.reset()
		camera.snap_to_target())


func _on_enemy_killed(enemy: Enemy) -> void:
	player.progress.earn(enemy.data.money)
	letters.burst(enemy.global_position + Vector3.UP * 0.9, enemy.data.money)


func _on_money_taken() -> void:
	letters.burst(dropped.global_position + Vector3.UP * 0.3, player.progress.recover())


func _on_rested(point: RestPoint) -> void:
	player.progress.rest_id = point.id
	_resting_at = point
	# Desde já: andar agora o levantaria antes de a tela abrir.
	player.in_menu = true
	_save()
	await get_tree().create_timer(SEE_KNEEL_S).timeout
	_in_the_dark(enemies.reset)
	await get_tree().create_timer(Fade.FADE_S * 2.0 + Fade.DARK_S).timeout
	# Apagar o progresso no meio do caminho já o pôs de pé.
	if player.in_menu and player.is_resting():
		level_panel.open(player)


## Pagou: o corpo muda na hora, e a moeda vai para o fogo.
func _on_leveled(cost: int) -> void:
	player.apply_attributes()
	letters.burst(player.global_position + Vector3.UP, cost, _resting_at.fire)
	_resting_at.fire.flare()


## Se a tela já estava escurecendo por outro motivo, faz na hora: o que tem
## de acontecer acontece sempre.
func _in_the_dark(action: Callable) -> void:
	if not fade.cross(action):
		action.call()


func _new_game() -> Progress:
	var progress := Progress.new()
	# No jogo o pulo é recuperado depois; aqui já vem ligado para testar.
	progress.jump = true
	return progress


func _begin(progress: Progress) -> void:
	player.load_progress(progress)
	progress.changed.connect(func() -> void: _unsaved = true)
	player.belt.changed.connect(func() -> void: _unsaved = true)
	money.watch(progress)
	for i in slots.size():
		slots[i].watch(player.belt, i)
	for point: RestPoint in get_tree().get_nodes_in_group("rest_point"):
		point.lit = point.id == progress.rest_id
	dropped.place(progress.dropped_money if progress.dropped_area == AREA else 0, progress.dropped_at)
	player.place(_return_place())
	camera.snap_to_target()


## O último descanso usado, ou o começo.
func _return_place() -> Vector3:
	for point: RestPoint in get_tree().get_nodes_in_group("rest_point"):
		if point.id == player.progress.rest_id:
			return point.seat()
	return _start


func _erase_progress() -> void:
	level_panel.close()
	fade.cross(func() -> void:
		_file.erase()
		player.fighter.revive()
		player.in_menu = false
		_begin(_new_game())
		enemies.reset()
		_save()
		_update_legend())


func _save() -> void:
	_unsaved = false
	var progress := player.progress
	# Morto, o que vale é como ele vai voltar: inteiro.
	progress.life = player.health.maximum if player.health.is_dead() else player.health.current
	progress.second_hand = player.abilities.second_hand
	progress.jump = player.abilities.jump
	_file.write(progress)
	notice.visible = not _file.is_safe()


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
		"[C] frasco   [V] poção   [E] usar   [M] +%d   [P] apagar progresso" % TEST_MONEY,
		"[ [ ] ou - = ] célula: %dx%d  personagem: %dx%d" % [_scenery_px.x, _scenery_px.y, _character_px.x, _character_px.y],
		"[roda do mouse] zoom: %.2f   [Start / Esc / F2] controles" % camera.zoom,
	])
