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
