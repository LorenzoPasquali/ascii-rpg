extends World
## Laboratório: o mesmo jogo numa área de vitrine, com teclas para ligar e
## desligar efeitos. Guarda o progresso dele em outro arquivo.

const CELL_LIMITS := Vector2(4, 24)
## A tecla K passa por estes, na mão esquerda.
const LEFT_TURNS: Array[StringName] = [&"claw", &"shield", &"rusty_sword"]
## A tecla N passa por estas turmas, nesta ordem.
const ENEMY_TURNS: Array[Array] = [[], ["lost_1"], ["lost_2"], ["lost_3"], ["lost_1", "lost_2", "lost_3"]]
const ENEMY_NAMES: Array[String] = ["nenhum", "arrastado", "ligeiro", "pesado", "os três"]
## Moeda da tecla M, só para testar.
const TEST_MONEY := 500
## Longe do descanso: eles renascem com o jogador ainda ajoelhado lá.
const ENEMY_POSTS: Array[Vector3] = [Vector3(-3.0, 0, -1.0), Vector3(-4.5, 0, 0.0), Vector3(-4.0, 0, -2.5)]

@export var legend: Label

## O único bando do laboratório.
var enemies: EnemyGroup:
	get:
		return area.groups[0] if area != null and not area.groups.is_empty() else null

var _grass_level := 1
var _rain_on := true
var _dungeon_on := false
var _enemy_turn := 0


func _init() -> void:
	save_path = "user://lab_progress.json"


func _ready() -> void:
	super()
	_update_legend()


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
			var next := LEFT_TURNS.find(player.progress.in_left) + 1
			player.wear(Fighter.Hand.LEFT, LEFT_TURNS[next % LEFT_TURNS.size()])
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
	elif event.is_action_pressed("open_lab"):
		_open_other_scene("res://world/world.tscn")
	elif event.is_action_pressed("lab_cell_smaller"):
		_resize_cells(-1.0)
	elif event.is_action_pressed("lab_cell_bigger"):
		_resize_cells(1.0)
	else:
		return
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
	world_environment.environment.ambient_light_energy = 0.0 if on else area.ambient
	get_tree().call_group("lab_flowers", "set_visible", not on and _grass_level > 0)


func set_ascii(on: bool) -> void:
	super(on)
	_update_legend()


## Aqui as teclas H e J mandam, e não os altares.
func _give_back() -> void:
	pass


## Aqui ele já tem tudo, para testar.
func _begin(progress: Progress) -> void:
	for id in GearCatalog.IDS:
		if progress.gain(id) and id == &"sword":
			progress.equip(Fighter.Hand.RIGHT, id)
	super(progress)


func _new_game() -> Progress:
	var progress := Progress.new()
	# No jogo o pulo é recuperado depois; aqui já vem ligado para testar.
	progress.jump = true
	return progress


## A área nova nasce como está no arquivo: refaz o que as teclas mudaram.
func _open_area(wanted: StringName) -> void:
	super(wanted)
	rain.set_enabled(_rain_on)
	get_tree().call_group("lab_grass", "set_level", _grass_level)
	if _enemy_turn > 0:
		_set_enemies(_enemy_turn)
	_set_dungeon(_dungeon_on)
	_update_legend()


func _resize_cells(delta_px: float) -> void:
	var width := clampf(_scenery_base.x + delta_px, CELL_LIMITS.x, CELL_LIMITS.y)
	_scenery_base = style.scenery_cell_px * (width / style.scenery_cell_px.x)
	_refresh_cells()


func _refresh_cells() -> void:
	super()
	_update_legend()


func _on_off(value: bool) -> String:
	return "sim" if value else "não"


func _update_legend() -> void:
	if legend == null or enemies == null:
		return
	legend.text = "\n".join([
		"[0] letras: %s" % _on_off(_ascii_on),
		"[G] grama: nível %d" % _grass_level,
		"[R] chuva: %s   [L] masmorra: %s" % [_on_off(_rain_on), _on_off(_dungeon_on)],
		"[H] segunda mão: %s   [J] pulo: %s" % [_on_off(player.abilities.second_hand), _on_off(player.abilities.jump)],
		"[K] mão esquerda: %s" % (GearCatalog.find(player.progress.in_left).title if player.abilities.second_hand else "nada"),
		"[N] inimigos: %s" % ENEMY_NAMES[_enemy_turn],
		"[clique] golpe de cada mão   [Q] travar   [Tab] trocar alvo",
		"[C] frasco   [V] poção   [E] usar   [M] +%d   [P] apagar progresso" % TEST_MONEY,
		"[ [ ] ou - = ] célula: %dx%d  personagem: %dx%d" % [_scenery_px.x, _scenery_px.y, _character_px.x, _character_px.y],
		"[roda do mouse] zoom: %.2f   [Esc] inventário   [F2] controles" % camera.zoom,
		"[F4] voltar ao jogo",
	])
