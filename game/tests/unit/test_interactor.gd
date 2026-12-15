extends GutTest


class Thing extends Node3D:
	var open := true
	var uses := 0
	func prompt() -> String: return "usar"
	func can_interact() -> bool: return open
	func interact(_player: Player) -> void: uses += 1


var interactor: Interactor


func before_each():
	interactor = Interactor.new()


func _thing(at: Vector3) -> Thing:
	var thing := Thing.new()
	add_child_autofree(thing)
	thing.position = at
	return thing


func _look(things: Array) -> void:
	var options: Array[Node3D] = []
	options.assign(things)
	interactor.refresh(Vector3.ZERO, options)


func test_picks_the_nearest_in_reach():
	var far := _thing(Vector3(1.5, 0, 0))
	var near := _thing(Vector3(0, 0, 1))
	_look([far, near])
	assert_eq(interactor.target, near)
	near.open = false
	_look([far, near])
	assert_eq(interactor.target, far)


func test_nothing_in_reach_shows_nothing():
	_look([_thing(Vector3(2, 0, 0))])
	assert_null(interactor.target)


func test_changed_only_when_it_changes():
	watch_signals(interactor)
	var thing := _thing(Vector3(1, 0, 0))
	_look([thing])
	_look([thing])
	assert_signal_emit_count(interactor, "changed", 1)
	_look([])
	assert_signal_emit_count(interactor, "changed", 2)


func test_a_removed_option_is_forgotten():
	var thing := Thing.new()
	add_child(thing)
	_look([thing])
	thing.free()
	watch_signals(interactor)
	_look([])
	assert_null(interactor.target)
	assert_signal_emit_count(interactor, "changed", 1)
