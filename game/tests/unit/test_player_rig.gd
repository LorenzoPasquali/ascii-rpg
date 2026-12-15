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
