extends GutTest

const RIG := "res://player/rig/player_rig.tscn"
const PARTS := "res://player/rig/parts/"


func test_every_slot_accepts_and_releases_a_part():
	var rig: PlayerRig = add_child_autofree(load(RIG).instantiate())
	watch_signals(rig)
	for slot in PlayerRig.SLOTS:
		rig.set_part(slot, load(PARTS + "blade_test.tscn"))
		assert_not_null(rig.get_part(slot), slot)
		rig.set_part(slot, null)
		assert_null(rig.get_part(slot), slot)
	assert_signal_emit_count(rig, "part_changed", PlayerRig.SLOTS.size())


func test_every_part_is_a_modeled_character_piece():
	var files := Array(DirAccess.get_files_at(PARTS)).filter(func(f): return f.ends_with(".tscn"))
	assert_gt(files.size(), 7)
	for file in files:
		var part: Node3D = autofree(load(PARTS + file).instantiate())
		assert_true(part.is_in_group("ascii_character"), file)
		var meshes := part.find_children("*", "MeshInstance3D", true, false)
		assert_gt(meshes.size(), 0, file)
		for piece: MeshInstance3D in meshes:
			var arrays := piece.mesh.surface_get_arrays(0)
			assert_not_null(arrays[Mesh.ARRAY_NORMAL], file)
			assert_not_null(arrays[Mesh.ARRAY_COLOR], file)


func _player_in_armor(ids: Array) -> Player:
	var player: Player = load("res://player/player.tscn").instantiate()
	add_child_autofree(player)
	player.abilities.second_hand = true
	for id: StringName in ids:
		player.progress.gain(id)
		player.equipment.wear(id)
	return player


func _mesh_at(player: Player, slot: StringName, path: NodePath) -> Mesh:
	return (player.rig.get_part(slot).get_node(path) as MeshInstance3D).mesh


func test_wearing_changes_the_part():
	var player := _player_in_armor([])
	var before := _mesh_at(player, &"chest", ^"Torso")
	player.progress.gain(&"plate_chest")
	player.equipment.wear(&"plate_chest")
	assert_ne(_mesh_at(player, &"chest", ^"Torso"), before)
	player.equipment.take_off(&"chest")
	assert_eq(_mesh_at(player, &"chest", ^"Torso"), before, "sem peça, volta o de sempre")


func test_the_marks_stay_visible():
	var player := _player_in_armor([&"plate_helm", &"plate_chest", &"plate_hands", &"plate_legs"])
	assert_eq(_mesh_at(player, &"leg_right", ^"Shin").resource_path, "res://player/rig/parts/meshes/shin_prosthetic.res")
	assert_eq(_mesh_at(player, &"arm_left", ^"Forearm").resource_path, "res://player/rig/parts/meshes/forearm_demon.res")
	assert_eq(_mesh_at(player, &"arm_left", ^"Arm").resource_path, "res://player/rig/parts/meshes/arm_demon.res")


func test_armor_survives_swapping_the_arm():
	var player := _player_in_armor([&"mail_hands"])
	var mail := _mesh_at(player, &"arm_right", ^"Forearm")
	player.abilities.second_hand = false
	player.abilities.second_hand = true
	assert_eq(_mesh_at(player, &"arm_right", ^"Forearm"), mail)


func test_every_piece_has_its_looks():
	for id in GearCatalog.IDS:
		var gear := GearCatalog.find(id)
		if gear.slot in [&"hand"] or id in GearCatalog.FIRST_WORN.values():
			continue
		assert_false(gear.looks.is_empty(), id)
		for key: String in gear.looks:
			assert_true(key.get_slice("/", 0) in PlayerRig.SLOTS, key)


func _triangles(player: Player) -> int:
	var total := 0
	for part: MeshInstance3D in player.rig.find_children("*", "MeshInstance3D", true, false):
		if part.mesh is ArrayMesh and part.visible:
			total += part.mesh.surface_get_array_index_len(0) / 3
	return total


func test_armor_is_light_enough():
	var base := _triangles(_player_in_armor([]))
	var plate := _triangles(_player_in_armor([&"plate_helm", &"plate_chest", &"plate_hands", &"plate_legs"]))
	var mail := _triangles(_player_in_armor([&"mail_head", &"mail_chest", &"mail_hands", &"mail_legs"]))
	assert_lt(plate, base * 1.15)
	assert_lt(mail, base * 1.15)
