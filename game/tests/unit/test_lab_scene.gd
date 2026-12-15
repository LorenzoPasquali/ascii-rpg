extends GutTest
# O laboratório inteiro abre e monta: pega cena ou recurso quebrado.


func test_lab_opens_with_everything_connected():
	var scene: PackedScene = load("res://lab/lab.tscn")
	assert_not_null(scene)
	if scene == null:
		return
	var lab: Node = add_child_autofree(scene.instantiate())
	await wait_physics_frames(5)
	for wire in ["style", "content", "camera", "legend", "stamina_bar", "player", "rain", "moon", "world_environment", "ascii"]:
		assert_not_null(lab.get(wire), wire)
	assert_false(lab.moon.shadow_enabled, "as letras não usam o mapa de sombra")
	assert_true(lab.player.is_on_floor())
	assert_gt(lab.content.find_children("SolidBodies", "", true, false)[0].get_child_count(), 5)
