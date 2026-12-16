extends GutTest


func test_blade_count_per_level():
	assert_eq(GrassField.blade_count(100.0, 0), 0)
	assert_eq(GrassField.blade_count(100.0, 2), 6000)
	assert_eq(GrassField.blade_count(100.0, 3), 15000)


func test_level_is_clamped():
	assert_eq(GrassField.blade_count(100.0, 9), 15000)
	assert_eq(GrassField.blade_count(100.0, -1), 0)


func test_set_level_rebuilds_instances():
	var field: GrassField = autofree(GrassField.new())
	field.size_m = Vector2(10, 10)
	field.set_level(1)
	assert_eq(field.multimesh.instance_count, 2000)
	field.set_level(0)
	assert_eq(field.multimesh.instance_count, 0)


func test_no_blades_inside_clearings():
	var field: GrassField = autofree(GrassField.new())
	field.size_m = Vector2(10, 10)
	field.clearings = PackedVector3Array([Vector3(0, 0, 3)])  # x, z, raio
	for p in field.blade_positions(2):
		assert_gt(Vector2(p.x, p.z).length(), 3.0)


func test_flowers_avoid_clearings():
	var field: GrassField = autofree(GrassField.new())
	field.size_m = Vector2(10, 10)
	field.clearings = PackedVector3Array([Vector3(0, 0, 3)])
	var flowers := field.flower_positions()
	assert_between(flowers.size(), 60, 120)
	for p in flowers:
		assert_gt(Vector2(p.x, p.z).length(), 3.0)


func test_grass_gives_way_to_paving():
	var place: Node3D = add_child_autofree(Node3D.new())
	place.add_child(load("res://world/kit/paving.tscn").instantiate())
	var field := GrassField.new()
	field.size_m = Vector2(8, 8)
	place.add_child(field)
	var inside := 0
	var outside := 0
	for p in field.blade_positions(2):
		if absf(p.x) < 1.9 and absf(p.z) < 1.9:
			inside += 1
		else:
			outside += 1
	assert_gt(outside, 1500)
	assert_lt(inside, 120)


func test_no_flowers_without_grass():
	var field: GrassField = autofree(GrassField.new())
	field.size_m = Vector2(10, 10)
	field.level = 0
	assert_eq(field.flower_positions().size(), 0)


func test_scene_draws_flowers_with_letters():
	var field: GrassField = add_child_autofree(load("res://world/grass/grass_field.tscn").instantiate())
	var plants := field.flower_letters(200)
	assert_gte(field.flowers.multimesh.instance_count, field.flower_positions().size())
	var allowed := [float(field.ramp.index_of("*")), float(field.ramp.index_of("o"))]
	for plant in plants:
		for letter: Color in plant:
			assert_has(allowed, letter.r)
	field.set_level(0)
	assert_false(field.flowers.visible)
