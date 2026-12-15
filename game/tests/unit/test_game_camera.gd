extends GutTest


func test_zoom_is_clamped():
	var cam: GameCamera = autofree(GameCamera.new())
	cam.zoom = 10.0
	assert_eq(cam.zoom, 2.0)
	cam.zoom = 0.1
	assert_eq(cam.zoom, 0.75)


func test_zoom_changed_only_fires_on_real_change():
	var cam: GameCamera = autofree(GameCamera.new())
	watch_signals(cam)
	cam.zoom = 1.5
	cam.zoom = 1.5
	assert_signal_emit_count(cam, "zoom_changed", 1)


func test_follow_is_the_same_at_any_frame_rate():
	var slow := GameCamera.follow(Vector3.ZERO, Vector3.RIGHT, 0.1)
	var fast := Vector3.ZERO
	for i in 10:
		fast = GameCamera.follow(fast, Vector3.RIGHT, 0.01)
	assert_almost_eq(slow.x, fast.x, 0.001)
