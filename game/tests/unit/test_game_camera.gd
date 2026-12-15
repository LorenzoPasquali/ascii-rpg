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


func _watching() -> GameCamera:
	var target: Node3D = add_child_autofree(Node3D.new())
	var cam := GameCamera.new()
	cam.target = target
	add_child_autofree(cam)
	return cam


func test_shake_fades_to_zero():
	var cam := _watching()
	cam.shake(0.6)
	cam._process(0.016)
	assert_gt(cam.shake_offset.length(), 0.0)
	for i in 60:
		cam._process(0.016)
	assert_eq(cam.shake_offset, Vector3.ZERO)


func test_shake_can_be_turned_off():
	var cam := _watching()
	cam.shake_scale = 0.0
	cam.shake(1.0)
	cam._process(0.016)
	assert_eq(cam.shake_offset, Vector3.ZERO)


func test_the_camera_moves_toward_the_locked_target():
	var cam := _watching()
	var before := cam.global_position
	var enemy: Node3D = add_child_autofree(Node3D.new())
	enemy.global_position = Vector3(6, 0, 0)
	cam.focus = enemy
	cam.snap_to_target()
	assert_almost_eq(cam.global_position.x - before.x, 1.8, 0.01)
