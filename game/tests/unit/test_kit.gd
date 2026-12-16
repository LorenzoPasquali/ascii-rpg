extends GutTest
# Peças do kit de mapas: encaixe, colisão, grades, altares e postos.

const DIR := "res://world/kit/"
const SOLID := [
	"wall_tall", "parapet", "stairs", "house_wall_plain", "house_wall_door", "house_wall_window",
	"house_wall_ruined", "gate", "bridge", "fence", "well", "cart", "barrel", "crates", "brazier",
	"cloister", "altar", "maiden", "chest",
]
const SOFT := ["paving", "rafters", "demon_piece"]
## Largura em metros de quem precisa encostar no vizinho sem fresta.
const WIDTHS := {
	"paving": 4.0, "wall_tall": 4.0, "parapet": 2.0, "stairs": 4.0, "house_wall_plain": 4.0,
	"house_wall_door": 4.0, "house_wall_window": 4.0, "cloister": 4.0, "fence": 2.0,
}

var progress: Progress
var player: Player


func before_each():
	progress = Progress.new()


func after_each():
	Input.action_release("move_forward")


func _piece(piece_name: String) -> Node3D:
	return add_child_autofree(load(DIR + piece_name + ".tscn").instantiate())


func _floor_and_player(at: Vector3) -> void:
	var ground := Ground.new()
	ground.size_m = Vector2(30, 30)
	add_child_autofree(ground)
	player = load("res://player/player.tscn").instantiate()
	player.position = at
	add_child_autofree(player)


func test_every_piece_is_painted_and_light():
	for piece_name: String in SOLID + SOFT:
		var triangles := 0
		for mesh: MeshInstance3D in _piece(piece_name).find_children("*", "MeshInstance3D", true, false):
			assert_not_null(mesh.mesh, piece_name)
			triangles += mesh.mesh.get_faces().size() / 3
		assert_between(triangles, 1, 14000, piece_name)


func test_solid_pieces_stop_and_soft_ones_do_not():
	for piece_name: String in SOLID + SOFT:
		var shapes := _piece(piece_name).find_children("*", "CollisionShape3D", true, false).size()
		assert_eq(shapes > 0, piece_name in SOLID, piece_name)


func test_pieces_fit_the_grid():
	for piece_name: String in WIDTHS:
		var mesh: MeshInstance3D = _piece(piece_name).get_node("Mesh")
		assert_almost_eq(mesh.mesh.get_aabb().size.x, WIDTHS[piece_name], 0.25, piece_name)


func test_stairs_are_climbed_walking():
	_floor_and_player(Vector3(0, 0, 4))
	_piece("stairs")
	var upper := Ground.new()
	upper.size_m = Vector2(8, 6)
	upper.depth_m = 3.0
	upper.position = Vector3(0, 3, -5)
	add_child_autofree(upper)
	await wait_physics_frames(3)
	# Sem câmera, "para a frente" é -Z.
	Input.action_press("move_forward")
	await wait_seconds(3.0)
	assert_almost_eq(player.global_position.y, 3.0, 0.1)


func _gate(opens: int, demon := &"") -> Gate:
	var gate: Gate = load(DIR + "gate.tscn").instantiate()
	gate.id = &"g"
	gate.opens = opens
	gate.demon = demon
	add_child_autofree(gate)
	gate.begin(progress)
	return gate


func test_the_gate_opens_only_from_inside():
	_floor_and_player(Vector3(0, 0, -1.5))
	var gate := _gate(Gate.Opens.FROM_INSIDE)
	await wait_physics_frames(2)
	assert_true(gate.locked())
	gate.interact(player)
	assert_false(gate.is_open)
	player.global_position = Vector3(0, 0, 1.5)
	assert_false(gate.locked())
	gate.interact(player)
	assert_true(gate.is_open)
	assert_true(progress.is_opened(&"g"))


func test_an_open_gate_stays_open():
	progress.open(&"g")
	var gate := _gate(Gate.Opens.FROM_INSIDE)
	assert_true(gate.is_open)
	assert_null(gate.get_node_or_null("Body"))
	assert_gt(gate.bars.position.y, 2.0)


func test_a_piece_opens_its_gate():
	var gate := _gate(Gate.Opens.WITH_PIECE, &"boss_0")
	gate.refresh()
	assert_false(gate.is_open)
	progress.take_piece(&"boss_0")
	gate.refresh()
	assert_true(gate.is_open)


func test_a_gate_with_nothing_behind_never_opens():
	_floor_and_player(Vector3(0, 0, 1.5))
	var gate := _gate(Gate.Opens.NEVER)
	gate.interact(player)
	assert_false(gate.is_open)


func _altar() -> Altar:
	var altar: Altar = load(DIR + "altar.tscn").instantiate()
	altar.demon = &"boss_0"
	add_child_autofree(altar)
	altar.begin(progress)
	return altar


func test_the_altar_without_a_piece_only_shows_itself():
	var altar := _altar()
	assert_false(altar.can_interact())
	altar.interact(null)
	assert_false(altar.lit)
	assert_false(altar.gift.visible)


func test_the_altar_keeps_the_piece():
	progress.take_piece(&"boss_0")
	var altar := _altar()
	assert_true(altar.can_interact())
	altar.interact(null)
	assert_true(altar.lit and altar.gift.visible and altar.fire.visible)
	assert_false(altar.can_interact())
	assert_true(_altar().lit, "continua aceso ao voltar")


func test_a_taken_piece_does_not_come_back():
	var piece: DemonPiece = _piece("demon_piece")
	piece.demon = &"boss_0"
	piece.begin(progress)
	assert_true(piece.can_interact())
	piece.interact(null)
	piece.interact(null)
	assert_eq(progress.pieces, [&"boss_0"] as Array[StringName])
	var again: DemonPiece = _piece("demon_piece")
	again.demon = &"boss_0"
	again.begin(progress)
	assert_false(again.visible)


func test_spots_give_their_enemy_and_round():
	var spot: EnemySpot = _piece("enemy_spot")
	spot.position = Vector3(5, 0, 5)
	spot.type = 2
	var point := Marker3D.new()
	point.position = Vector3(3, 0, 0)
	spot.add_child(point)
	var route := spot.route()
	assert_eq(route.size(), 2)
	assert_lt(route[1].distance_to(Vector3(3, 0, 0)), 0.01)
	var enemy: Enemy = autofree(spot.scene().instantiate())
	assert_true(enemy.scene_file_path.ends_with("lost_3.tscn"))


func test_the_ground_becomes_letters_and_shows_who_is_below():
	var ground := Ground.new()
	ground.depth_m = 3.0
	add_child_autofree(ground)
	AsciiMaterializer.apply(ground, Vector2(8, 12), Vector2(5, 8))
	var mesh: MeshInstance3D = ground.find_children("*", "MeshInstance3D", true, false)[0]
	assert_eq((mesh.material_override as ShaderMaterial).shader, AsciiMaterializer.SHADER_PEEK)
