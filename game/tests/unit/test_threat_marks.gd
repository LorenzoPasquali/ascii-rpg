extends GutTest
# O aviso dos ouvidos: golpe que vem de onde ele não vê.

const AHEAD := Vector3(0, 0, 3)
const BEHIND := Vector3(0, 0, -3)


func _pick(places: Array, on_screen: Array) -> PackedInt32Array:
	return ThreatMarks.pick(Vector3.ZERO, Vector3.BACK, PackedVector3Array(places), on_screen)


func test_only_threats_out_of_sight_are_marked():
	assert_eq(_pick([AHEAD], [true]), PackedInt32Array([]), "à frente e na tela, ele já vê")
	assert_eq(_pick([BEHIND], [true]), PackedInt32Array([0]), "pelas costas")
	assert_eq(_pick([AHEAD], [false]), PackedInt32Array([0]), "fora da tela")
	assert_eq(_pick([BEHIND * 4.0], [true]), PackedInt32Array([]), "longe demais")


func test_at_most_three_marks_nearest_first():
	var places := [BEHIND * 2.0, BEHIND, BEHIND * 1.5, BEHIND * 1.2, BEHIND * 2.5]
	assert_eq(_pick(places, [true, true, true, true, true]), PackedInt32Array([1, 3, 2]))


func test_the_mark_points_to_where_it_comes_from():
	# Câmera de sempre: olha de +X+Z para o centro.
	var basis := Basis.from_euler(Vector3(deg_to_rad(-40), deg_to_rad(45), 0))
	var up := ThreatMarks.screen_direction(basis, Vector3(-1, 0, -1))
	assert_almost_eq(up.x, 0.0, 0.01)
	assert_lt(up.y, -0.99, "quem está mais longe da câmera aparece em cima")


func test_no_ears_no_marks():
	var player: Player = load("res://player/player.tscn").instantiate()
	add_child_autofree(player)
	var marks: ThreatMarks = load("res://ui/threat_marks.tscn").instantiate()
	add_child_autofree(marks)
	marks.watch(player)
	assert_false(marks.listening())
	player.abilities.ears = true
	assert_true(marks.listening())


func test_the_parry_window_grows_with_ears():
	var player: Player = load("res://player/player.tscn").instantiate()
	add_child_autofree(player)
	assert_eq(player.fighter.parry_s, Fighter.PARRY_S)
	player.abilities.ears = true
	assert_eq(player.fighter.parry_s, Fighter.PARRY_EARS_S)
	assert_almost_eq(Fighter.PARRY_EARS_S, 0.25, 0.001)
