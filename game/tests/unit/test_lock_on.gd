extends GutTest

var lock: LockOn
var targets: Array[Node3D]


func before_each():
	lock = LockOn.new()
	targets = []


func _add(at: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	node.global_position = at
	targets.append(node)
	return node


func after_each():
	for node in targets:
		if is_instance_valid(node):
			node.free()


func test_picks_the_one_he_is_looking_at():
	_add(Vector3(3, 0, 0))
	var front := _add(Vector3(0, 0, 6))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	assert_eq(lock.target, front)


func test_toggling_again_releases():
	_add(Vector3(0, 0, 3))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	assert_null(lock.target)


func test_ignores_targets_out_of_reach():
	_add(Vector3(0, 0, 15))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	assert_null(lock.target)


func test_without_targets_nothing_happens():
	watch_signals(lock)
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	lock.next(Vector3.ZERO, targets)
	lock.refresh(Vector3.ZERO)
	assert_signal_not_emitted(lock, "changed")


func test_next_goes_around_and_returns():
	var a := _add(Vector3(0, 0, 3))
	_add(Vector3(3, 0, 0))
	_add(Vector3(-3, 0, 0))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	var seen := [lock.target]
	for i in 2:
		lock.next(Vector3.ZERO, targets)
		assert_false(lock.target in seen)
		seen.append(lock.target)
	lock.next(Vector3.ZERO, targets)
	assert_eq(lock.target, a)


func test_a_freed_target_is_released():
	var a := _add(Vector3(0, 0, 3))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	watch_signals(lock)
	a.free()
	lock.refresh(Vector3.ZERO)
	assert_signal_emit_count(lock, "changed", 1)
	assert_null(lock.target)


func test_a_fallen_target_is_released():
	var dummy: TrainingDummy = load("res://world/training/dummy.tscn").instantiate()
	add_child(dummy)
	targets.append(dummy)
	dummy.global_position = Vector3(0, 0, 3)
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	assert_eq(lock.target, dummy)
	dummy.hurtbox.strike(Hit.new(500.0, Vector3.BACK, false, null))
	lock.refresh(Vector3.ZERO)
	assert_null(lock.target)


func test_distance_releases_it():
	var a := _add(Vector3(0, 0, 3))
	lock.toggle(Vector3.ZERO, Vector3.BACK, targets)
	a.global_position.z = 17.0
	lock.refresh(Vector3.ZERO)
	assert_eq(lock.target, a)
	a.global_position.z = 18.5
	lock.refresh(Vector3.ZERO)
	assert_null(lock.target)
