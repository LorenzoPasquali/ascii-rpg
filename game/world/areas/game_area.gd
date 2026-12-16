class_name GameArea
extends Node3D
## Raiz de toda área do jogo. Acha sozinha as peças que estão dentro dela
## (entradas, saídas, descansos, inimigos, portões, altares, baús) e as apresenta ao
## `World`. Para montar uma área basta arrastar peças: nada se liga à mão.

signal enemy_spawned(enemy: Enemy)
signal enemy_killed(enemy: Enemy)
signal item_dropped(found: GroundItem)

## Nome da área no arquivo do progresso. Não pode mudar depois de o jogo sair.
@export var id: StringName
@export_group("Clima")
@export var rain := true
## Força do luar: 0 apaga a lua.
@export_range(0.0, 2.0) var moonlight := 1.0
@export_range(0.0, 4.0) var ambient := 2.0
@export_range(0, 3) var grass_level := 1
## Sem luar nem luz ambiente: só a luz em volta do personagem, e névoa além
## de `view_m` metros (os olhos do Pântano levam a vista mais longe).
@export var dark := false
@export_range(3.0, 40.0) var view_m := 8.0
@export_group("")
## Quem chega aqui já volta para cá se morrer, mesmo sem ter descansado.
@export var haven := false

var groups: Array[EnemyGroup] = []

var _progress: Progress


## Prepara as peças para este progresso. `fallen`: postos de quem já morreu
## desde o último descanso.
func begin(progress: Progress, fallen: Array[StringName] = []) -> void:
	for node in pieces():
		if node is Gate or node is Altar or node is DemonPiece or node is Chest:
			node.begin(progress)
		elif node is GroundItem:
			node.begin(progress, null)
	# Depois de todas: a arena esconde o pedaço que a peça mostrou.
	_progress = progress
	for arena in arenas():
		arena.begin(progress)
	_gather_enemies()
	for group in groups:
		group.spawned.connect(enemy_spawned.emit)
		group.killed.connect(enemy_killed.emit)
		group.reset(fallen)


func reset_enemies() -> void:
	for group in groups:
		group.reset()
	for arena in arenas():
		arena.reset()
	# O que caiu de inimigo e ninguém pegou some; presente fica.
	for node in find_children("*", "Node3D", true, false):
		if node is GroundItem and node.id == &"" and not node.is_queued_for_deletion():
			node.queue_free()


## Larga um item no chão desta área. Sem `id`, some no próximo descanso.
func drop(at: Vector3, gear: StringName, item: StringName, id: StringName) -> GroundItem:
	var made: GroundItem = preload("res://world/kit/ground_item.tscn").instantiate()
	made.gear = gear
	made.item = item
	made.id = id
	add_child(made)
	made.global_position = at
	made.begin(_progress, null)
	item_dropped.emit(made)
	return made


## O que cai de quem morreu no posto `post`: o presente dele, uma vez, ou às
## vezes um utilizável. `null`: nada.
func drop_from(post: StringName, at: Vector3, rng: RandomNumberGenerator, data: EnemyData = null) -> GroundItem:
	var spot := get_node_or_null(NodePath(post)) as EnemySpot
	if spot != null and spot.gift != &"" and not _progress.is_opened(spot.gift_id) and not _gift_lying(spot.gift_id):
		return drop(at, spot.gift, &"", spot.gift_id)
	if data != null and not data.drops.is_empty() and rng.randf() < data.drop_chance:
		return drop(at, &"", data.drops[rng.randi() % data.drops.size()], &"")
	return null


func _gift_lying(gift_id: StringName) -> bool:
	for node in find_children("*", "Node3D", true, false):
		if node is GroundItem and node.id == gift_id and not node.is_queued_for_deletion():
			return true
	return false


func arenas() -> Array[BossArena]:
	var found: Array[BossArena] = []
	found.assign(find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is BossArena))
	return found


## As peças com lógica, em qualquer profundidade.
func pieces() -> Array[Node]:
	return find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
		return node is Entrance or node is AreaExit or node is RestPoint or node is EnemySpot \
				or node is Gate or node is Altar or node is DemonPiece or node is Chest or node is BossArena or node is GroundItem)


## A entrada ou o descanso com este nome; sem ele, a primeira entrada.
func place_named(wanted: StringName) -> Vector3:
	var first: Variant = null
	for node in pieces():
		if node is RestPoint and node.id == wanted:
			return node.seat()
		if node is Entrance:
			if node.id == wanted:
				return node.global_position
			if first == null:
				first = node.global_position
	return first if first != null else global_position


func rest_point(wanted: StringName) -> RestPoint:
	for node in pieces():
		if node is RestPoint and node.id == wanted:
			return node
	return null


## O que está errado na montagem, em português, com o nome da peça.
func problems(known_areas: Array = []) -> PackedStringArray:
	var found := PackedStringArray()
	var owner_of := {}
	var entrances := 0
	for node in pieces():
		var id_of: Variant = node.get(&"id")
		if node is Entrance:
			entrances += 1
		if node is GroundItem:
			if node.gear != &"" and GearCatalog.find(node.gear) == null or node.item != &"" and ItemCatalog.find(node.item) == null:
				found.append("%s é algo que não existe." % node.name)
		if node is Entrance or node is RestPoint or node is Gate or node is Chest or node is GroundItem:
			if id_of == &"":
				found.append("%s está sem id." % node.name)
			elif owner_of.has(id_of):
				found.append("%s e %s têm o mesmo id (%s)." % [owner_of[id_of], node.name, id_of])
			owner_of[id_of] = node.name
		if node is AreaExit:
			if node.target_area == &"":
				found.append("%s não diz para qual área leva." % node.name)
			elif not known_areas.is_empty() and node.target_area not in known_areas:
				found.append("%s leva a uma área que não existe (%s)." % [node.name, node.target_area])
		if node is BossArena:
			if node.boss_scene == null:
				found.append("%s está sem chefe." % node.name)
			if node.piece == null:
				found.append("%s não diz qual pedaço o chefe deixa." % node.name)
			elif node.piece.demon != node.demon:
				found.append("%s e %s são de demônios diferentes." % [node.name, node.piece.name])
			if node.door == null or node.door.opens != Gate.Opens.ARENA:
				found.append("%s precisa de uma grade do tipo \"Da arena\"." % node.name)
		if (node is Altar or node is DemonPiece or node is BossArena) and node.demon == &"":
			found.append("%s não diz de qual demônio é." % node.name)
		if node is Chest:
			if node.gear != &"" and GearCatalog.find(node.gear) == null:
				found.append("%s guarda algo que não existe (%s)." % [node.name, node.gear])
			elif node.prize() == "":
				found.append("%s está vazio." % node.name)
	if entrances == 0:
		found.append("Esta área não tem nenhuma entrada.")
	return found


## Um bando por nome de grupo: quem está no mesmo bando divide a vez de bater.
func _gather_enemies() -> void:
	for group: Node in find_children("*", "Node3D", true, false):
		if group is EnemyGroup:
			groups.append(group)
	var bands := {}
	for node in pieces():
		if node is EnemySpot:
			var band: StringName = node.group if node.group != &"" else StringName(str(get_path_to(node)))
			if not bands.has(band):
				bands[band] = [] as Array[EnemySpot]
			bands[band].append(node)
	for band: StringName in bands:
		var group := EnemyGroup.new()
		add_child(group)
		for spot: EnemySpot in bands[band]:
			group.add_spot(spot, StringName(str(get_path_to(spot))))
		groups.append(group)
