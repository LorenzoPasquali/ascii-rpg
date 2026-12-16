extends GutTest
# A malha de caminhos, calculada das colisões.

var place: Node3D


func before_each():
	place = add_child_autofree(Node3D.new())
	_box(Vector3(0, -0.5, 0), Vector3(30, 1, 30))


func _box(at: Vector3, size: Vector3, tilt := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	body.rotation.x = tilt
	place.add_child(body)
	return body


func _next(from: Vector3, to: Vector3) -> Vector3:
	return AreaPaths.next_step(place.get_world_3d().navigation_map, from, to)


func _walk(from: Vector3, to: Vector3) -> Vector3:
	for i in 200:
		from = from.move_toward(_next(from, to), 0.4)
	return from


func test_goes_around_a_long_wall():
	_box(Vector3(0, 1.5, 0), Vector3(16, 3, 1))
	AreaPaths.build(place)
	# A Godot monta o mapa noutra linha de trabalho: espera tempo, e não quadros.
	await wait_seconds(0.3)
	var step := _next(Vector3(0, 0, 4), Vector3(0, 0, -4))
	assert_gt(absf(step.x), 7.0)
	assert_lt(_walk(Vector3(0, 0, 4), Vector3(0, 0, -4)).distance_to(Vector3(0, 0, -4)), 0.6)


func test_climbs_a_ramp():
	_box(Vector3(0, 1.5, -9), Vector3(8, 3, 8))
	_box(Vector3(0, 1.38, -3.1), Vector3(4, 0.3, 5.2), atan2(3.0, 4.0))
	AreaPaths.build(place)
	await wait_seconds(0.3)
	assert_almost_eq(_walk(Vector3(6, 0, 6), Vector3(0, 3, -9)).y, 3.0, 0.4)


func test_gives_up_when_there_is_no_way():
	for side: Array in [[Vector3(0, 1.5, -3), Vector3(7, 3, 1)], [Vector3(0, 1.5, 3), Vector3(7, 3, 1)], [Vector3(-3, 1.5, 0), Vector3(1, 3, 7)], [Vector3(3, 1.5, 0), Vector3(1, 3, 7)]]:
		_box(side[0], side[1])
	AreaPaths.build(place)
	await wait_seconds(0.3)
	assert_eq(_next(Vector3(0, 0, 8), Vector3.ZERO), Vector3(0, 0, 8))


func test_an_opened_gate_becomes_a_way():
	_box(Vector3(-8.5, 1.5, 0), Vector3(15, 3, 1))
	_box(Vector3(8.5, 1.5, 0), Vector3(15, 3, 1))
	var gate := _box(Vector3(0, 1.5, 0), Vector3(2, 3, 1))
	AreaPaths.build(place)
	await wait_seconds(0.3)
	assert_eq(_next(Vector3(0, 0, 4), Vector3(0, 0, -4)), Vector3(0, 0, 4))
	place.remove_child(gate)
	gate.free()
	AreaPaths.build(place)
	await wait_seconds(0.3)
	assert_lt(_next(Vector3(0, 0, 4), Vector3(0, 0, -4)).z, 2.0)
