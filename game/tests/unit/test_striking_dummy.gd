extends GutTest

const DT := 1.0 / 60.0

var dummy: StrikingDummy
var hits: Array[Hit] = []


func before_each():
	dummy = load("res://world/training/striking_dummy.tscn").instantiate()
	dummy.always_on = true
	add_child_autofree(dummy)
	hits = []


func _victim(at: Vector3) -> void:
	var box := Hurtbox.new()
	box.collision_layer = 2
	box.position = at
	box.struck.connect(func(hit: Hit) -> void: hits.append(hit))
	add_child_autofree(box)


func test_the_warning_comes_before_the_blow():
	watch_signals(dummy)
	var warned_at := -1
	while not dummy.spinning:
		await get_tree().physics_frame
		if dummy.warning and warned_at < 0:
			warned_at = Engine.get_physics_frames()
	var warned := Engine.get_physics_frames() - warned_at
	assert_signal_emit_count(dummy, "struck_out", 1)
	assert_almost_eq(warned * DT, StrikingDummy.WARNING_S, 0.06)


func test_it_hits_only_who_is_in_reach_and_once_per_spin():
	_victim(Vector3(0, 1, 1.4))
	await wait_physics_frames(190)
	assert_eq(hits.size(), 1)
	if not hits.is_empty():
		assert_eq(hits[0].damage, 25.0)
		assert_almost_eq(hits[0].direction, Vector3.BACK, Vector3.ONE * 0.01)


func test_it_misses_who_is_far():
	_victim(Vector3(0, 1, 3.0))
	await wait_physics_frames(190)
	assert_eq(hits.size(), 0)
