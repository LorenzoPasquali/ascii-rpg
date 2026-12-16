extends GutTest
# As áreas de verdade: montadas sem erro e possíveis de atravessar a pé.

const NAMES: Array[StringName] = [&"prologue", &"hub", &"main_1"]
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
	assert_eq(chests, 3)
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
	for node in world.area.pieces():
		if node is DemonPiece:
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
