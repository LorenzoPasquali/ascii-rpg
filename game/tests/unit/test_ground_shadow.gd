extends GutTest


func test_shadow_shrinks_with_height():
	assert_almost_eq(GroundShadow.radius_for(0.0), 0.5, 0.001)
	assert_almost_eq(GroundShadow.radius_for(2.0), 0.3, 0.001)
	assert_almost_eq(GroundShadow.radius_for(9.0), 0.3, 0.001)


func test_ring_only_in_the_air():
	assert_eq(GroundShadow.ring_for(0.0), 0.0)
	assert_eq(GroundShadow.ring_for(0.05), 0.0)
	assert_eq(GroundShadow.ring_for(0.4), 1.0)


func test_no_mark_over_a_bottomless_pit():
	var shadow: GroundShadow = add_child_autofree(GroundShadow.new())
	await wait_physics_frames(2)
	assert_eq(shadow.mark().w, 0.0)
