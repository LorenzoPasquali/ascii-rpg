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
