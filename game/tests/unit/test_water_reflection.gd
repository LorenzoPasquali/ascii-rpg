extends GutTest


func test_mirror_flips_height_and_keeps_rotation_valid():
	var cam := Transform3D.IDENTITY.translated(Vector3(0, 10, 5)).looking_at(Vector3.ZERO)
	var m := WaterReflection.mirror_transform(cam, 0.0)
	assert_almost_eq(m.origin, Vector3(0, -10, 5), Vector3.ONE * 0.001)
	var f := -cam.basis.z
	assert_almost_eq(-m.basis.z, Vector3(f.x, -f.y, f.z), Vector3.ONE * 0.001)
	assert_almost_eq(m.basis.determinant(), 1.0, 0.001)


func test_mirror_uses_the_water_height():
	var cam := Transform3D.IDENTITY.translated(Vector3(0, 10, 5))
	assert_almost_eq(WaterReflection.mirror_transform(cam, 2.0).origin, Vector3(0, -6, 5), Vector3.ONE * 0.001)
