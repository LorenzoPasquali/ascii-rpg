extends GutTest


func test_zoom_is_clamped():
	var cam: LabCamera = autofree(LabCamera.new())
	cam.zoom = 10.0
	assert_eq(cam.zoom, 2.0)
	cam.zoom = 0.1
	assert_eq(cam.zoom, 0.75)


func test_zoom_changed_only_fires_on_real_change():
	var cam: LabCamera = autofree(LabCamera.new())
	watch_signals(cam)
	cam.zoom = 1.5
	cam.zoom = 1.5
	assert_signal_emit_count(cam, "zoom_changed", 1)


func test_snap_moves_in_whole_cells_on_screen_plane():
	var snapped := LabCamera.snap_to_grid(Vector3(0.34, 0.26, 7.7), Basis.IDENTITY, Vector2(0.1, 0.1))
	assert_almost_eq(snapped, Vector3(0.3, 0.3, 7.7), Vector3.ONE * 0.0001)
