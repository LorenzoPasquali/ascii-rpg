class_name World
extends Node3D
## O jogo aberto: personagem, câmera, interface e progresso ficam sempre aqui,
## e só a área em volta é trocada. Cuida do ciclo souls (morte, descanso,
## moeda) e de lembrar o que já foi aberto, pego e entregue.

const AREAS := {
	&"prologue": "res://world/areas/prologue.tscn",
	&"hub": "res://world/areas/hub.tscn",
	&"main_1": "res://world/areas/main_1.tscn",
	&"main_1_boss": "res://world/areas/main_1_boss.tscn",
	&"swamp": "res://world/areas/swamp.tscn",
	&"ruins": "res://world/areas/ruins.tscn",
	&"catacombs": "res://world/areas/catacombs.tscn",
	&"lab": "res://lab/lab_area.tscn",
}
## Primeiro se vê o gesto de ajoelhar; depois a tela escurece.
const SEE_KNEEL_S := 0.5
const BOOSTED := Color(1.5, 1.6, 1.3)
## Quanto as letras do altar demoram a chegar ao corpo.
const OFFER_S := 0.95
## Letras que voam na entrega, contadas como se fossem moeda.
const OFFER_LETTERS := 160
## Demônio -> o que o altar dele devolve.
const ARM_DEMON := &"boss_0"
const KNEE_DEMON := &"boss_1"
const SWAMP_DEMON := &"boss_swamp"
const RUINS_DEMON := &"boss_optional_3"
## Até onde se vê no escuro com os olhos.
const EYES_VIEW_M := 20.0
## Dentro da névoa do chefe do Pântano.
const BLIND_VIEW_M := 3.0
## A luz do personagem passa um pouco da vista.
const LANTERN_EXTRA_M := 2.0
## Tempo para apertar de novo a tecla que apaga tudo.
const SURE_S := 3.0
## Quanto a câmera se afasta na luta contra um chefe.
const FIGHT_ZOOM := 0.8
const FIGHT_ZOOM_S := 1.2
const LAB := "res://lab/lab.tscn"

@export var first_area := &"prologue"
@export var style: AsciiStyle
## Tudo o que vira letras: o personagem e a área.
@export var content: Node3D
## Onde a área entra.
@export var stage: Node3D
@export var camera: GameCamera
@export var stamina_bar: TextBar
@export var health_bar: TextBar
@export var fade: Fade
@export var lock_ring: LockRing
@export var prompt: PromptLabel
@export var money: MoneyLabel
@export var slots: Array[SlotBox] = []
## Só aparece quando há algo a avisar.
@export var notice: Label
@export var level_panel: LevelPanel
@export var inventory: InventoryPanel
## Esquerda e direita, nesta ordem.
@export var hands: Array[HandBox] = []
@export var gain: GainNotice
@export var boss_bar: BossBar
@export var threat_marks: ThreatMarks
@export var dropped: DroppedMoney
@export var letters: MoneyLetters
@export var player: Player
@export var rain: Rain
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var ascii: AsciiObjectTechnique

## Onde o progresso mora. Os testes trocam antes de abrir a cena.
var save_path := "user://progress.json"
## Nome -> cena. Os testes acrescentam as deles.
var areas := AREAS.duplicate()
var area: GameArea

var _ascii_on := false
var _scenery_px := Vector2.ZERO
var _character_px := Vector2.ZERO
var _scenery_base := Vector2.ZERO
var _file: SaveFile
## Há o que gravar; grava uma vez por quadro, no máximo.
var _unsaved := false
## Onde ele está descansando.
var _resting_at: RestPoint
var _moving := false
## Sorteia o que cai dos inimigos.
var _drops := RandomNumberGenerator.new()
## O que a névoa das letras recebeu neste quadro: centro e alcance.
var view_now := Vector4.ZERO
var _zoom_before := 0.0
var _zoom_tween: Tween
## Área -> postos de quem morreu desde o último descanso.
var _fallen := {}
var _sure_wait := 0.0
## O que está mal montado na área aberta; só aparece rodando pelo editor.
var _problems := PackedStringArray()

## A página pode abrir direto no laboratório (`…/?lab`), uma vez só.
static var _address_read := false


func _ready() -> void:
	if _wants_lab():
		get_tree().change_scene_to_file.call_deferred(LAB)
		return
	_scenery_base = style.scenery_cell_px
	# Cópia própria: cada área muda a luz, e isso não pode ir para o arquivo.
	world_environment.environment = world_environment.environment.duplicate()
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
	player.interactor.changed.connect(prompt.show_target)
	prompt.show_target(null)
	dropped.taken.connect(_on_money_taken)
	level_panel.leveled.connect(_on_leveled)
	level_panel.closed.connect(player.leave_menu)
	inventory.closed.connect(player.leave_menu)
	inventory.controls_asked.connect(func() -> void: get_node("/root/Controls").open_panel())
	player.health.changed.connect(func(_current: float, _maximum: float) -> void: _unsaved = true)
	player.abilities.changed_ability.connect(func(_ability: StringName) -> void: _unsaved = true)
	_file = SaveFile.new(save_path)
	var saved := _file.read()
	_begin(saved if _file.found else _new_game())


## Aba escondida ou janela fechando: pode ser a última chance de gravar.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] \
			and _file != null:
		_save()


static func _wants_lab() -> bool:
	if _address_read or not OS.has_feature("web"):
		return false
	_address_read = true
	return bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('lab')"))


func _process(delta: float) -> void:
	_update_view()
	if _file == null:
		return
	if _unsaved:
		_save()
	# Com a poção, a barra de stamina brilha.
	stamina_bar.modulate = BOOSTED if player.stamina.is_boosted() else Color.WHITE
	if _sure_wait > 0.0:
		_sure_wait -= delta
		if _sure_wait <= 0.0:
			_refresh_notice()
	# A escala muda quando a pessoa dá zoom no navegador ou troca de monitor.
	var screen_scale := _screen_scale()
	if not is_equal_approx(get_window().content_scale_factor, screen_scale):
		_refresh_cells()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_game"):
		if _sure_wait > 0.0:
			_sure_wait = 0.0
			_erase_progress()
		else:
			_sure_wait = SURE_S
			_refresh_notice()
	elif event.is_action_pressed("menu"):
		if open_inventory():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("open_lab"):
		_open_other_scene(LAB)
	elif event.is_action_pressed("lab_zoom_in"):
		camera.zoom *= GameCamera.ZOOM_STEP
	elif event.is_action_pressed("lab_zoom_out"):
		camera.zoom /= GameCamera.ZOOM_STEP


## Falso se ele está morto, descansando, mudando de área ou noutra tela.
func open_inventory() -> bool:
	var controls := get_node_or_null("/root/Controls")
	if controls != null and controls.is_open():
		return false
	if _moving or player.in_menu or player.is_resting() or player.fighter.state == Fighter.State.DEAD:
		return false
	player.in_menu = true
	inventory.open(player)
	return true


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


## Escurece, troca a área e clareia. Falso, sem fazer nada, se já está trocando
## ou se a tela está ocupada com outra coisa.
func go_to(wanted: StringName, entrance: StringName) -> bool:
	if _moving or player.fighter.state == Fighter.State.DEAD:
		return false
	if not fade.cross(_arrive.bind(wanted, entrance)):
		return false
	_moving = true
	inventory.close()
	player.in_menu = true
	return true


func _arrive(wanted: StringName, entrance: StringName) -> void:
	_moving = false
	_open_area(wanted)
	var progress := player.progress
	progress.area = area.id
	progress.place = entrance
	if area.haven:
		for node in area.pieces():
			if node is RestPoint:
				progress.rest_id = node.id
				progress.rest_area = area.id
				node.lit = true
				break
	if player.fighter.state != Fighter.State.DEAD:
		player.in_menu = false
	_stand_at(entrance)
	_save()


## Troca a área em volta do personagem. Nome desconhecido: o começo do jogo.
func _open_area(wanted: StringName) -> void:
	if not areas.has(wanted):
		wanted = first_area
	boss_bar.clear()
	_end_fight(true)
	if area != null:
		player.lock.release()
		stage.remove_child(area)
		area.queue_free()
	area = (load(areas[wanted]) as PackedScene).instantiate()
	stage.add_child(area)
	SolidCollision.build(area)
	area.enemy_spawned.connect(ascii.convert)
	area.enemy_killed.connect(_on_enemy_killed)
	if not player.shook.is_connected(camera.shake):
		player.shook.connect(camera.shake)
	var fallen: Array[StringName] = []
	fallen.assign(_fallen.get(area.id, []))
	for arena in area.arenas():
		arena.spawned.connect(_on_boss_spawned)
		arena.started.connect(_on_fight_started)
		arena.ended.connect(_on_fight_ended)
		arena.won.connect(_on_boss_won)
	area.begin(player.progress, fallen)
	for node in area.pieces():
		if node is RestPoint:
			node.lit = node.id == player.progress.rest_id
			node.rested.connect(_on_rested)
		elif node is AreaExit:
			node.used.connect(func(exit: AreaExit) -> void: go_to(exit.target_area, exit.target_entrance))
		elif node is Altar:
			node.offered.connect(_on_offered)
		elif node is DemonPiece:
			node.taken.connect(_on_piece_taken)
		elif node is Gate:
			node.opened.connect(_on_gate_opened)
		elif node is Chest:
			node.looted.connect(_on_looted)
		elif node is GroundItem:
			node.picked.connect(_on_picked)
	area.item_dropped.connect(func(found: GroundItem) -> void: found.picked.connect(_on_picked))
	ascii.convert(area)
	rain.set_enabled(area.rain)
	moon.light_energy = area.moonlight
	moon.visible = not area.dark
	player.lantern.visible = area.dark
	world_environment.environment.ambient_light_energy = 0.0 if area.dark else area.ambient
	get_tree().call_group("lab_grass", "set_level", area.grass_level)
	get_tree().call_group("lab_water", "set_cell_px", _scenery_px)
	_place_dropped()
	AreaPaths.build(area)
	_problems = area.problems(areas.keys())
	for problem in _problems:
		push_warning("Área %s: %s" % [area.id, problem])
	_refresh_notice()


func _stand_at(place: StringName) -> void:
	player.place(area.place_named(place))
	camera.snap_to_target()


func _place_dropped() -> void:
	var progress := player.progress
	dropped.place(progress.dropped_money if progress.dropped_area == area.id else 0, progress.dropped_at)


func _on_lock_changed(target: Node3D) -> void:
	camera.focus = target
	lock_ring.target = target


## Cai, a tela escurece, e ele volta ao último descanso com tudo cheio. A
## moeda vai para o chão já, e no arquivo também: fechar a aba não a salva.
func _on_player_died() -> void:
	player.progress.drop(area.id, player.safe_position())
	player.belt.refill()
	_place_dropped()
	_save()
	await get_tree().create_timer(Fighter.DEATH_S).timeout
	_in_the_dark(func() -> void:
		var progress := player.progress
		_fallen.clear()
		var back := progress.rest_area if areas.has(progress.rest_area) else first_area
		if area.id != back:
			_open_area(back)
		else:
			area.reset_enemies()
		progress.area = area.id
		progress.place = progress.rest_id
		player.revive(area.place_named(progress.rest_id))
		camera.snap_to_target())


func _on_enemy_killed(enemy: Enemy) -> void:
	if enemy.post != &"":
		_fallen.get_or_add(area.id, []).append(enemy.post)
	player.progress.earn(enemy.data.money)
	area.drop_from(enemy.post, enemy.global_position, _drops, enemy.data)
	letters.burst(enemy.global_position + Vector3.UP * 0.9, enemy.data.money)


func _on_boss_spawned(boss: Boss) -> void:
	boss.shook.connect(camera.shake)
	ascii.convert(boss)


func _on_fight_started(boss: Boss) -> void:
	boss_bar.watch(boss)
	camera.company = boss
	camera.shake(0.4)
	if _zoom_before == 0.0:
		_zoom_before = camera.zoom
	_zoom_to(minf(FIGHT_ZOOM, camera.zoom))


func _on_fight_ended() -> void:
	boss_bar.clear()
	_end_fight(true)


## Vencido: grava já, antes de ele pegar o pedaço. Fechar a aba não desfaz.
func _on_boss_won(boss: Boss) -> void:
	player.progress.earn(boss.data.money)
	_save()
	letters.burst(boss.global_position + Vector3.UP, boss.data.money)
	camera.shake(0.9)
	boss_bar.leave()
	_end_fight(false)


func _end_fight(at_once: bool) -> void:
	camera.company = null
	if _zoom_before == 0.0:
		return
	if at_once:
		if _zoom_tween != null:
			_zoom_tween.kill()
		camera.zoom = _zoom_before
	else:
		_zoom_to(_zoom_before, 1.0)
	_zoom_before = 0.0


func _zoom_to(zoom: float, wait := 0.0) -> void:
	if _zoom_tween != null:
		_zoom_tween.kill()
	_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_interval(wait)
	_zoom_tween.tween_property(camera, "zoom", zoom, FIGHT_ZOOM_S)


func _on_money_taken() -> void:
	letters.burst(dropped.global_position + Vector3.UP * 0.3, player.progress.recover())


func _on_rested(point: RestPoint) -> void:
	var progress := player.progress
	progress.rest_id = point.id
	progress.rest_area = area.id
	progress.place = point.id
	_resting_at = point
	# Desde já: andar agora o levantaria antes de a tela abrir.
	player.in_menu = true
	_save()
	await get_tree().create_timer(SEE_KNEEL_S).timeout
	_in_the_dark(_everyone_back)
	await get_tree().create_timer(Fade.FADE_S * 2.0 + Fade.DARK_S).timeout
	# Apagar o progresso no meio do caminho já o pôs de pé.
	if player.in_menu and player.is_resting():
		level_panel.open(player)


func _everyone_back() -> void:
	_fallen.clear()
	area.reset_enemies()


## Pagou: o corpo muda na hora, e a moeda vai para o fogo.
func _on_leveled(cost: int) -> void:
	player.apply_attributes()
	letters.burst(player.global_position + Vector3.UP, cost, _resting_at.fire)
	_resting_at.fire.flare()


func _on_piece_taken(piece: DemonPiece) -> void:
	letters.burst(piece.global_position + Vector3.UP * 0.4, OFFER_LETTERS)
	camera.shake(0.3)
	for node in area.pieces():
		if node is Gate:
			node.refresh()


## Pegou do chão: grava já e avisa o que foi.
func _on_picked(found: GroundItem) -> void:
	player.belt.changed.emit()
	_save()
	gain.show_gain(found.title())


func _on_looted(chest: Chest) -> void:
	_save()
	letters.burst(chest.global_position + Vector3.UP * 0.5, maxi(chest.money, OFFER_LETTERS / 2))
	gain.show_gain(chest.prize())


func _on_gate_opened(_gate: Gate) -> void:
	camera.shake(0.35)
	AreaPaths.build(area)


## O pedaço já foi entregue e gravado; o resto é o corpo mudando, à vista.
func _on_offered(altar: Altar) -> void:
	player.in_menu = true
	_save()
	letters.burst(altar.fire.global_position + Vector3.UP * 0.4, OFFER_LETTERS)
	await get_tree().create_timer(OFFER_S).timeout
	camera.shake(0.8)
	player.dust.puff()
	_give_back()
	player.in_menu = false


## Até onde se vê aqui; zero onde não há escuro.
func view_m() -> float:
	if player.blind_s > 0.0:
		return BLIND_VIEW_M
	if area == null or not area.dark:
		return 0.0
	return EYES_VIEW_M if player.abilities.eyes else area.view_m


## A névoa das letras anda com o personagem.
func _update_view() -> void:
	var view := view_m()
	var at := player.global_position
	view_now = Vector4(at.x, at.y, at.z, view)
	RenderingServer.global_shader_parameter_set("ascii_view", view_now)
	if view > 0.0:
		player.lantern.omni_range = view + LANTERN_EXTRA_M
	player.lantern.visible = (area != null and area.dark) or player.blind_s > 0.0


## O que os altares acesos devolveram ao corpo.
func _give_back() -> void:
	var altars := player.progress.altars
	player.abilities.second_hand = ARM_DEMON in altars
	player.abilities.jump = KNEE_DEMON in altars
	player.abilities.eyes = SWAMP_DEMON in altars
	player.abilities.ears = RUINS_DEMON in altars


## Se a tela já estava escurecendo por outro motivo, faz na hora: o que tem
## de acontecer acontece sempre.
func _in_the_dark(action: Callable) -> void:
	if not fade.cross(action):
		action.call()


func _new_game() -> Progress:
	return Progress.new()


func _begin(progress: Progress) -> void:
	player.load_progress(progress)
	_give_back()
	progress.changed.connect(func() -> void: _unsaved = true)
	player.belt.changed.connect(func() -> void: _unsaved = true)
	money.watch(progress)
	for i in slots.size():
		slots[i].watch(player.belt, i)
	threat_marks.watch(player)
	hands[0].watch(player, Fighter.Hand.LEFT)
	hands[1].watch(player, Fighter.Hand.RIGHT)
	_fallen.clear()
	_open_area(progress.area)
	progress.area = area.id
	_stand_at(progress.place)


func _erase_progress() -> void:
	level_panel.close()
	inventory.close()
	fade.cross(func() -> void:
		_file.erase()
		player.fighter.revive()
		player.in_menu = false
		_begin(_new_game())
		_save())


func _save() -> void:
	_unsaved = false
	var progress := player.progress
	# Morto, o que vale é como ele vai voltar: inteiro.
	progress.life = player.health.maximum if player.health.is_dead() else player.health.current
	progress.second_hand = player.abilities.second_hand
	progress.jump = player.abilities.jump
	_file.write(progress)
	_refresh_notice()


func _refresh_notice() -> void:
	var text := ""
	if _sure_wait > 0.0:
		text = "F8 de novo apaga o progresso e recomeça do zero"
	elif not _file.is_safe():
		text = "o navegador não está guardando o progresso"
	elif OS.has_feature("editor") and not _problems.is_empty():
		text = "mapa: " + _problems[0]
	notice.text = text
	notice.visible = text != ""


func _open_other_scene(path: String) -> void:
	_save()
	get_tree().change_scene_to_file(path)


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
