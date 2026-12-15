extends GutTest
## As pontas do cachecol ficam por fora do manto, parado ou no vento.


func _chain() -> ClothChain:
	var chain := ClothChain.new()
	chain.bones = 5
	chain.length_m = 1.14
	chain.add_child(MeshInstance3D.new())
	add_child_autofree(chain)
	return chain


func test_drape_never_goes_under_the_other_cloth():
	var cloak := _chain()
	var tails := _chain()
	for i in 240:
		# Vento que muda de repente, como arrancar e frear.
		cloak.blow(Vector2(1.2 if i % 80 < 40 else 0.02, 0.4), 1.0, 1.0 / 60.0)
		tails.drape(cloak, 0.1, 1.0, 1.0 / 60.0)
		for bone in 5:
			assert_gte(tails.angle_at(bone).x, cloak.angle_at(bone).x - 0.0001)


## Em cada altura, o ponto mais fundo das pontas está atrás do manto ali.
func test_tails_are_modelled_outside_the_cloak():
	var cloak := _back_profile("cloak")
	var tails_mesh: ArrayMesh = load("res://player/rig/parts/meshes/scarf_tails.res")
	var inside := 0
	for p: Vector3 in tails_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var key := _key(p)
		if p.y < 0.0 and cloak.has(key) and p.z > cloak[key]:
			inside += 1
	assert_eq(inside, 0)


func test_tails_share_the_cloak_bones():
	var chest: Node3D = load("res://player/rig/parts/chest_base.tscn").instantiate()
	add_child_autofree(chest)
	var cloak: ClothChain = chest.get_node("Cloak")
	var tails: ClothChain = chest.get_node("ScarfTails")
	assert_eq([tails.bones, tails.length_m, tails.position], [cloak.bones, cloak.length_m, cloak.position])


func _key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / 0.02), roundi(p.y / 0.02))


func _back_profile(name: String) -> Dictionary:
	var mesh: ArrayMesh = load("res://player/rig/parts/meshes/%s.res" % name)
	var deepest := {}
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		deepest[_key(p)] = minf(deepest.get(_key(p), 0.0), p.z)
	return deepest
