extends GutTest
# Peças do Pântano.

const PIECES := ["res://world/swamp/swamp_tree.tscn", "res://world/swamp/reeds.tscn",
	"res://world/swamp/boardwalk.tscn", "res://world/swamp/hut.tscn"]


func test_every_piece_has_letters():
	for path in PIECES:
		var piece: Node3D = autofree(load(path).instantiate())
		var meshes := piece.find_children("*", "MeshInstance3D", true, false)
		assert_gt(meshes.size(), 0, path)
		for mesh: MeshInstance3D in meshes:
			assert_not_null(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR], path)


func test_solid_pieces_have_collision():
	for path in ["res://world/swamp/swamp_tree.tscn", "res://world/swamp/boardwalk.tscn", "res://world/swamp/hut.tscn"]:
		var piece: Node3D = autofree(load(path).instantiate())
		assert_gt(piece.find_children("*", "CollisionShape3D", true, false).size(), 0, path)


func test_mud_ground_is_darker():
	var mud := Ground.new()
	mud.mud = true
	add_child_autofree(mud)
	assert_eq(mud.get_child(0).material_override, preload("res://materials/mud.tres"))


func _player_in(world: Node3D) -> Player:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	var player: Player = load("res://player/player.tscn").instantiate()
	world.add_child(player)
	return player


func test_shallow_water_slows_to_75():
	var world: Node3D = add_child_autofree(Node3D.new())
	var water: SwampWater = load("res://world/swamp/swamp_water.tscn").instantiate()
	water.size_m = Vector2(30, 30)
	world.add_child(water)
	var player := _player_in(world)
	await wait_physics_frames(10)
	Input.action_press("move_right")
	await wait_physics_frames(40)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("move_right")
	assert_almost_eq(speed, player.tuning.walk_mps * PlayerMotor.WADE, 0.15)


func test_boardwalk_is_walkable():
	var world: Node3D = add_child_autofree(Node3D.new())
	var walk: Node3D = load("res://world/swamp/boardwalk.tscn").instantiate()
	walk.position.y = 0.3
	world.add_child(walk)
	var player := _player_in(world)
	player.position = Vector3(0, 1.0, 0)
	await wait_physics_frames(40)
	assert_almost_eq(player.global_position.y, 0.3, 0.08)
