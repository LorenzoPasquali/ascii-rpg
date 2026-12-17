extends GutTest
# As áreas de verdade: montadas sem erro e possíveis de atravessar a pé.

const NAMES: Array[StringName] = [&"prologue", &"hub", &"main_1", &"main_1_boss", &"swamp", &"ruins", &"catacombs"]
const PATH := "user://test_save.json"

func after_each():
	SaveFile.new(PATH).erase()


func _area(area_name: StringName, progress := Progress.new()) -> GameArea:
	var area: GameArea = load(World.AREAS[area_name]).instantiate()
	add_child_autofree(area)
	SolidCollision.build(area)
	area.begin(progress)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	return area


func _reaches(area: GameArea, from: Vector3, to: Vector3) -> bool:
	var map := area.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	return not path.is_empty() and path[0].distance_to(from) < 1.2 and path[-1].distance_to(to) < 1.2


func _find(area: GameArea, node_name: String) -> Node3D:
	return area.find_child(node_name, true, false)


func _gate(area: GameArea, id: StringName) -> Gate:
	for node in area.pieces():
		if node is Gate and node.id == id:
			return node
	return null


func test_every_area_has_no_problems():
	for area_name in NAMES:
		var area: GameArea = autofree(load(World.AREAS[area_name]).instantiate())
		assert_eq(area.id, area_name)
		assert_eq(Array(area.problems(World.AREAS.keys())), [], area_name)


func test_every_exit_arrives_at_an_entrance():
	var entrances := {}
	for area_name in NAMES:
		var area: GameArea = autofree(load(World.AREAS[area_name]).instantiate())
		entrances[area_name] = area.pieces().filter(func(n: Node) -> bool: return n is Entrance).map(func(n: Node) -> StringName: return n.id)
	for area_name in NAMES:
		var area: GameArea = autofree(load(World.AREAS[area_name]).instantiate())
		for node in area.pieces():
			if node is AreaExit:
				assert_has(entrances[node.target_area], node.target_entrance, "%s/%s" % [area_name, node.name])


func test_enemy_groups_have_at_most_three():
	for area_name in NAMES:
		var bands := {}
		var area: GameArea = autofree(load(World.AREAS[area_name]).instantiate())
		for node in area.pieces():
			if node is EnemySpot and node.group != &"":
				bands[node.group] = bands.get(node.group, 0) + 1
		for band: StringName in bands:
			assert_lte(bands[band], 3, band)


func test_the_prologue_can_be_crossed():
	var progress := Progress.new()
	var area := await _area(&"prologue", progress)
	var start := area.place_named(&"start")
	var piece: DemonPiece = area.pieces().filter(func(n: Node) -> bool: return n is DemonPiece)[0]
	assert_true(_reaches(area, start, piece.global_position))
	assert_eq(area.groups.size(), 3)
	var leave: AreaExit = area.pieces().filter(func(n: Node) -> bool: return n is AreaExit)[0]
	assert_false(_reaches(area, start, leave.global_position), "fechado antes do pedaço")
	progress.take_piece(&"boss_0")
	_gate(area, &"prologue_end").refresh()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, start, leave.global_position))


func test_the_hub_is_quiet_and_open():
	var area := await _area(&"hub")
	assert_true(area.haven)
	assert_eq(area.groups.size(), 0)
	var start := area.place_named(&"from_prologue")
	var altars := 0
	for node in area.pieces():
		if node is Altar:
			altars += 1
			assert_true(_reaches(area, start, node.global_position + node.global_basis.z * 1.3), node.name)
		elif node is Entrance:
			assert_true(_reaches(area, start, node.global_position), node.name)
	assert_eq(altars, 6)
	assert_true(_reaches(area, start, area.rest_point(&"hub_rest").seat()))
	assert_true(_reaches(area, start, _find(area, "ToMain1").global_position))
	assert_false(_reaches(area, start, _find(area, "ToShortcut").global_position))


func test_main_1_can_be_crossed_without_jumping():
	var area := await _area(&"main_1")
	var start := area.place_named(&"start")
	assert_true(_reaches(area, start, area.rest_point(&"main_1_rest").seat()))
	assert_true(_reaches(area, start, _gate(area, &"main_1_boss").global_position + Vector3(0, 0, 1.2)))
	assert_true(_reaches(area, start, area.place_named(&"shortcut")))
	assert_false(_reaches(area, start, _find(area, "ToHubShortcut").global_position))
	var enemies := 0
	for group in area.groups:
		enemies += group.count()
	assert_between(enemies, 9, 12)
	var chests := 0
	for node in area.pieces():
		if node is Chest:
			chests += 1
			assert_true(_reaches(area, start, node.global_position + node.global_basis.z * 1.1), node.name)
	assert_eq(chests, 4)
	for node in area.pieces():
		if node is EnemySpot:
			assert_true(_reaches(area, start, node.global_position), node.name)
			assert_gt(node.global_position.distance_to(start), 8.0, node.name)
			for step: Vector3 in node.route():
				assert_true(_reaches(area, start, node.global_position + step), "ronda de %s" % node.name)


func test_the_shortcut_joins_the_hub():
	var progress := Progress.new()
	var area := await _area(&"main_1", progress)
	_gate(area, &"main_1_shortcut").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, area.place_named(&"shortcut"), _find(area, "ToHubShortcut").global_position))
	area.get_parent().remove_child(area)
	area.free()
	var hub := await _area(&"hub", progress)
	assert_true(_gate(hub, &"main_1_shortcut").is_open)
	assert_true(_reaches(hub, hub.place_named(&"from_prologue"), _find(hub, "ToShortcut").global_position))


func test_the_piece_goes_to_the_altar_and_returns_the_arm():
	SaveFile.new(PATH).erase()
	var world: World = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	add_child_autofree(world)
	await wait_physics_frames(3)
	assert_eq(world.area.id, &"prologue")
	assert_false(world.player.abilities.second_hand)
	world.area.arenas()[0].boss.slain.emit(world.area.arenas()[0].boss)
	for node in world.area.pieces():
		if node is DemonPiece:
			node.appear()
			node.interact(world.player)
	world.go_to(&"hub", &"from_prologue")
	await wait_seconds(Fade.FADE_S * 2.0 + Fade.DARK_S + 0.2)
	assert_eq(world.area.id, &"hub")
	assert_eq(world.player.progress.rest_area, &"hub", "quem chega ao HUB já volta para cá")
	for node in world.area.pieces():
		if node is Altar:
			node.interact(world.player)
	assert_true(world.player.in_menu)
	await wait_seconds(World.OFFER_S + 0.2)
	assert_true(world.player.abilities.second_hand)
	assert_false(world.player.in_menu)
	var saved := SaveFile.new(PATH).read()
	assert_eq(saved.altars, [&"boss_0"] as Array[StringName])


func test_the_village_gate_leads_to_the_dragon():
	var area := await _area(&"main_1")
	var start := area.place_named(&"start")
	var gate := _gate(area, &"main_1_boss")
	var beyond := _find(area, "ToBoss").global_position
	assert_false(_reaches(area, start, beyond), "fechado até ele abrir")
	gate.open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, start, beyond))


func test_the_arena_is_wide_enough():
	var area := await _area(&"main_1_boss")
	var arena := area.arenas()[0]
	assert_true(_reaches(area, area.place_named(&"start"), arena.global_position))
	var space := area.get_world_3d().direct_space_state
	for i in 24:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 24.0)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 0) + way * 4.5, Vector3(0, 1, 0) + way * 12.0, 1)
		assert_true(space.intersect_ray(ray).is_empty(), "livre a %d°" % (i * 15))
	assert_false(arena.holds(arena.door.global_position + Vector3(0, 0, -1.5)), "a porta não fecha em cima de ninguém")


func test_the_way_back_opens_after_the_win():
	var progress := Progress.new()
	var area := await _area(&"main_1_boss", progress)
	var arena := area.arenas()[0]
	arena.door.shut()
	arena._on_slain(arena.boss)
	assert_true(arena.door.is_open)
	assert_false(_gate(area, &"main_1_boss_end").is_open)
	progress.take_piece(&"boss_1")
	_gate(area, &"main_1_boss_end").refresh()
	assert_true(_gate(area, &"main_1_boss_end").is_open)


func test_the_broken_bridge_needs_the_jump():
	var progress := Progress.new()
	progress.take_piece(&"boss_1")
	var area := await _area(&"main_1_boss", progress)
	var edge := Vector3(0, 0, -21.5)
	var start := area.place_named(&"start")
	assert_true(_reaches(area, start, edge))
	assert_false(_reaches(area, start, _find(area, "ChestFar").global_position + Vector3(0, 0, 1.5)))
	assert_true(_reaches(area, Vector3(-6, -3, -24.5), edge), "quem cai consegue voltar")
	# O vão cabe num pulo correndo, com folga.
	var tuning := PlayerTuning.new()
	var flight := 2.0 * sqrt(2.0 * tuning.jump_m / tuning.gravity) * tuning.run_mps
	assert_lt(3.0, flight - 0.8)


func test_the_knee_goes_to_the_altar_and_returns_the_jump():
	SaveFile.new(PATH).erase()
	var saved := Progress.new()
	saved.altars = [&"boss_0"]
	saved.pieces = []
	saved.take_piece(&"boss_1")
	SaveFile.new(PATH).write(saved)
	var world: World = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	world.first_area = &"hub"
	add_child_autofree(world)
	await wait_physics_frames(3)
	assert_false(world.player.abilities.jump)
	world.go_to(&"hub", &"from_main_1")
	await wait_seconds(Fade.FADE_S * 2.0 + Fade.DARK_S + 0.2)
	for node in world.area.pieces():
		if node is Altar and node.demon == &"boss_1":
			node.interact(world.player)
	await wait_seconds(World.OFFER_S + 0.2)
	assert_true(world.player.abilities.jump)


func test_nobody_waits_next_to_a_rest_point():
	for area_name in NAMES:
		var area: GameArea = add_child_autofree(load(World.AREAS[area_name]).instantiate())
		for rest in area.pieces():
			if not rest is RestPoint:
				continue
			for spot in area.pieces():
				if spot is EnemySpot:
					var places: PackedVector3Array = spot.route()
					places.append(Vector3.ZERO)
					for step in places:
						assert_gt((spot.global_position + step).distance_to(rest.global_position), 12.0, "%s: %s" % [area_name, spot.name])


func _items(area: GameArea) -> Array:
	return area.pieces().filter(func(n: Node) -> bool: return n is GroundItem)


func test_the_mail_is_in_the_village_and_reachable():
	var area := await _area(&"main_1")
	var start := area.place_named(&"start")
	var found := {}
	for node in _items(area):
		found[node.gear if node.gear != &"" else node.item] = node
	for id in [&"mail_head", &"mail_hands"]:
		assert_true(_reaches(area, start, found[id].global_position), id)
	var chest := _find(area, "ChestMail")
	assert_true(_reaches(area, start, chest.global_position + chest.global_basis.z * 1.1))
	var heavy := _find(area, "EnemySpot7") as EnemySpot
	assert_eq(heavy.gift, &"mail_legs")


func test_the_plates_need_the_jump():
	var area := await _area(&"main_1")
	var start := area.place_named(&"start")
	var tuning := PlayerTuning.new()
	for id in [&"plate_helm", &"plate_hands", &"plate_legs"]:
		var item: GroundItem = _items(area).filter(func(n: GroundItem) -> bool: return n.gear == id)[0]
		assert_false(_reaches(area, start, item.global_position), "%s sem pulo" % id)
		var space := area.get_world_3d().direct_space_state
		var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(item.global_position + Vector3.UP, item.global_position + Vector3.DOWN * 3.0, 1))
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(item.global_position + Vector3(3.5, 1, 0), item.global_position + Vector3(3.5, -3, 0), 1))
		var step: float = below.position.y - ground.position.y
		assert_between(step, 0.5, tuning.jump_m - 0.2, "%s: degrau" % id)
		# O terraço tem 5 m: da beira, a mão não alcança o meio; precisa subir.
		assert_gt(2.5, Interactor.REACH_M, id)


func test_the_special_weapons_are_out_there():
	var village := await _area(&"main_1")
	var spear: GroundItem = _items(village).filter(func(n: GroundItem) -> bool: return n.gear == &"spear")[0]
	assert_true(_reaches(village, village.place_named(&"start"), spear.global_position))
	village.get_parent().remove_child(village)
	village.free()
	var arena := await _area(&"main_1_boss")
	var great: GroundItem = _items(arena).filter(func(n: GroundItem) -> bool: return n.gear == &"greatsword")[0]
	assert_false(_reaches(arena, arena.place_named(&"start"), great.global_position), "do outro lado da ponte")
	assert_lt(great.global_position.distance_to(_find(arena, "ChestFar").global_position), 6.0)


func test_the_hub_gate_leads_to_the_swamp():
	var area := await _area(&"hub")
	var start := area.place_named(&"from_prologue")
	var beyond := _find(area, "ToSwamp").global_position
	assert_false(_reaches(area, start, beyond), "fechado até abrir")
	var gate := _gate(area, &"hub_swamp")
	assert_eq(gate.opens, Gate.Opens.FROM_INSIDE)
	gate.open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, start, beyond))


func test_the_swamp_can_be_crossed_to_the_boss():
	var area := await _area(&"swamp")
	var start := area.place_named(&"start")
	assert_true(area.dark)
	assert_true(_reaches(area, start, area.rest_point(&"swamp_rest").seat()))
	assert_true(_reaches(area, start, area.arenas()[0].global_position))
	var enemies := 0
	for group in area.groups:
		enemies += group.count()
	assert_between(enemies, 10, 12)


func test_the_swamp_shortcut_joins_the_start():
	var area := await _area(&"swamp")
	var rest := area.rest_point(&"swamp_rest").seat()
	var start := area.place_named(&"start")
	var before := NavigationServer3D.map_get_path(area.get_world_3d().navigation_map, rest, start, true)
	_gate(area, &"swamp_shortcut").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	var after := NavigationServer3D.map_get_path(area.get_world_3d().navigation_map, rest, start, true)
	assert_lt(_length(after), _length(before) - 10.0, "o atalho encurta")


func _length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func test_the_piece_lies_inside_the_pool():
	var area := await _area(&"swamp")
	var piece: DemonPiece = _find(area, "MudPiece")
	assert_true(_reaches(area, area.place_named(&"start"), piece.global_position + Vector3(0, 0, 1.0)))
	assert_lt(piece.global_position.distance_to(area.arenas()[0].global_position), 1.0)


func test_the_hub_gate_leads_to_the_ruins():
	var area := await _area(&"hub")
	var start := area.place_named(&"from_prologue")
	var beyond := _find(area, "ToRuins").global_position
	assert_false(_reaches(area, start, beyond))
	_gate(area, &"hub_optional_3").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, start, beyond))


func test_the_ruins_can_be_crossed_to_the_boss():
	var area := await _area(&"ruins")
	var start := area.place_named(&"start")
	assert_true(_reaches(area, start, area.rest_point(&"ruins_rest").seat()))
	assert_true(_reaches(area, start, area.arenas()[0].global_position + Vector3(0, 0, 5)))
	assert_true(_reaches(area, start, _find(area, "KnightPiece").global_position))
	for node in area.pieces():
		if node is EnemySpot or node is GroundItem:
			assert_true(_reaches(area, start, node.global_position), node.name)
		elif node is Chest:
			assert_true(_reaches(area, start, node.global_position + node.global_basis.z * 1.1), node.name)


func test_the_ruins_shortcut_joins_the_start():
	var area := await _area(&"ruins")
	var rest := area.rest_point(&"ruins_rest").seat()
	var start := area.place_named(&"start")
	var map := area.get_world_3d().navigation_map
	var before := _length(NavigationServer3D.map_get_path(map, rest, start, true))
	_gate(area, &"ruins_shortcut").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_lt(_length(NavigationServer3D.map_get_path(map, rest, start, true)), before - 10.0)


func test_the_hub_gate_leads_to_the_catacombs():
	var area := await _area(&"hub")
	var start := area.place_named(&"from_prologue")
	var beyond := _find(area, "ToCatacombs").global_position
	assert_false(_reaches(area, start, beyond))
	_gate(area, &"hub_catacombs").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_true(_reaches(area, start, beyond))


func test_the_catacombs_can_be_crossed_to_the_boss():
	var area := await _area(&"catacombs")
	var start := area.place_named(&"start")
	assert_true(area.dark)
	assert_true(_reaches(area, start, _find(area, "ToHub").global_position))
	assert_true(_reaches(area, start, area.rest_point(&"catacombs_rest").seat()))
	assert_true(_reaches(area, start, area.arenas()[0].global_position))
	assert_true(_reaches(area, start, _find(area, "SingerPiece").global_position))
	var enemies := 0
	for group in area.groups:
		enemies += group.count()
	assert_between(enemies, 9, 12)
	for node in area.pieces():
		if node is EnemySpot or node is GroundItem:
			assert_true(_reaches(area, start, node.global_position), node.name)
		elif node is Chest:
			assert_true(_reaches(area, start, node.global_position + node.global_basis.z * 1.1), node.name)


func test_the_catacombs_shortcut_joins_the_start():
	var area := await _area(&"catacombs")
	var rest := area.rest_point(&"catacombs_rest").seat()
	var start := area.place_named(&"start")
	var map := area.get_world_3d().navigation_map
	var before := _length(NavigationServer3D.map_get_path(map, rest, start, true))
	_gate(area, &"catacombs_shortcut").open()
	await wait_physics_frames(2)
	AreaPaths.build(area)
	await wait_seconds(0.4)
	assert_lt(_length(NavigationServer3D.map_get_path(map, rest, start, true)), before - 10.0)
