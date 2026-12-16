extends GutTest

const SCENERY := Vector2(8, 12)
const CHARACTER := Vector2(6, 9)


func _mesh_with_color(c: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = autofree(MeshInstance3D.new())
	mesh.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mesh.material_override = mat
	return mesh


func test_converts_plain_material_keeping_color():
	var mesh := _mesh_with_color(Color(0.5, 0.4, 0.3))
	assert_eq(AsciiMaterializer.apply(mesh, SCENERY, CHARACTER), 1)
	var mat: ShaderMaterial = mesh.material_override
	assert_eq(mat.shader, AsciiMaterializer.SHADER)
	assert_eq(mat.get_shader_parameter("albedo"), Color(0.5, 0.4, 0.3))
	assert_eq(mat.get_shader_parameter("cell_px"), SCENERY)


func test_copies_texture_and_its_scale():
	var mesh := _mesh_with_color(Color.WHITE)
	var texture := PlaceholderTexture2D.new()
	mesh.material_override.albedo_texture = texture
	mesh.material_override.uv1_scale = Vector3(3, 4, 1)
	AsciiMaterializer.apply(mesh, SCENERY, CHARACTER)
	assert_eq(mesh.material_override.get_shader_parameter("albedo_texture"), texture)
	assert_eq(mesh.material_override.get_shader_parameter("uv_scale"), Vector2(3, 4))


func test_copies_emission():
	var mesh := _mesh_with_color(Color.BLACK)
	mesh.material_override.emission_enabled = true
	mesh.material_override.emission = Color(1, 0.5, 0)
	AsciiMaterializer.apply(mesh, SCENERY, CHARACTER)
	assert_eq(mesh.material_override.get_shader_parameter("emission"), Color(1, 0.5, 0))


func test_character_children_get_small_cells():
	var hero: Node3D = autofree(Node3D.new())
	hero.add_to_group("ascii_character")
	var body := _mesh_with_color(Color.GRAY)
	hero.add_child(body)
	AsciiMaterializer.apply(hero, SCENERY, CHARACTER)
	assert_eq(body.material_override.get_shader_parameter("cell_px"), CHARACTER)


func test_skip_group_is_left_alone():
	var water := _mesh_with_color(Color.BLUE)
	water.add_to_group("ascii_skip")
	var original = water.material_override
	assert_eq(AsciiMaterializer.apply(water, SCENERY, CHARACTER), 0)
	assert_eq(water.material_override, original)


func test_surface_materials_are_converted_too():
	var mesh: MeshInstance3D = autofree(MeshInstance3D.new())
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.GREEN
	box.material = mat
	mesh.mesh = box
	assert_eq(AsciiMaterializer.apply(mesh, SCENERY, CHARACTER), 1)
	assert_true(mesh.get_surface_override_material(0) is ShaderMaterial)
	assert_eq(box.material, mat)  # o recurso da malha não é alterado
	AsciiMaterializer.revert(mesh)
	assert_null(mesh.get_surface_override_material(0))


func test_mesh_without_material_becomes_ascii_too():
	var mesh: MeshInstance3D = autofree(MeshInstance3D.new())
	mesh.mesh = BoxMesh.new()
	assert_eq(AsciiMaterializer.apply(mesh, SCENERY, CHARACTER), 1)


func test_apply_twice_changes_nothing():
	var mesh := _mesh_with_color(Color.RED)
	var original = mesh.material_override
	AsciiMaterializer.apply(mesh, SCENERY, CHARACTER)
	assert_eq(AsciiMaterializer.apply(mesh, SCENERY, CHARACTER), 0)
	AsciiMaterializer.revert(mesh)
	assert_eq(mesh.material_override, original)


func test_set_cells_updates_converted_materials():
	var mesh := _mesh_with_color(Color.RED)
	AsciiMaterializer.apply(mesh, SCENERY, CHARACTER)
	AsciiMaterializer.set_cells(mesh, Vector2(16, 24), Vector2(12, 18))
	assert_eq(mesh.material_override.get_shader_parameter("cell_px"), Vector2(16, 24))


func test_revert_restores_original():
	var mesh := _mesh_with_color(Color.RED)
	var original = mesh.material_override
	AsciiMaterializer.apply(mesh, SCENERY, CHARACTER)
	AsciiMaterializer.revert(mesh)
	assert_eq(mesh.material_override, original)


func test_vertex_color_is_kept():
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	var painted := StandardMaterial3D.new()
	painted.vertex_color_use_as_albedo = true
	piece.material_override = painted
	autofree(piece)
	AsciiMaterializer.apply(piece, Vector2(8, 12), Vector2(6, 9))
	assert_eq(piece.material_override.get_shader_parameter("use_vertex_color"), true)


func test_only_characters_get_the_solid_look():
	var root: Node3D = autofree(Node3D.new())
	var material := StandardMaterial3D.new()
	for in_group in [true, false]:
		var piece := MeshInstance3D.new()
		piece.mesh = BoxMesh.new()
		piece.material_override = material
		if in_group:
			piece.add_to_group("ascii_character")
		root.add_child(piece)
	AsciiMaterializer.apply(root, Vector2(8, 12), Vector2(8, 12))
	assert_eq(root.get_child(0).material_override.get_shader_parameter("character"), 1.0)
	assert_eq(root.get_child(1).material_override.get_shader_parameter("character"), 0.0)


func test_only_tall_scenery_opens_to_show_the_player():
	var tall := _mesh_with_color(Color.GRAY)
	tall.mesh.size = Vector3(1, 3, 1)
	var low := _mesh_with_color(Color.GRAY)
	low.mesh.size = Vector3(30, 0.5, 30)
	var hero := _mesh_with_color(Color.GRAY)
	hero.mesh.size = Vector3(1, 3, 1)
	hero.add_to_group("ascii_character")
	var upstairs := _mesh_with_color(Color.GRAY)
	upstairs.mesh.size = Vector3(4, 0.1, 4)
	upstairs.add_to_group("ascii_peek")
	for piece: MeshInstance3D in [tall, low, hero, upstairs]:
		AsciiMaterializer.apply(piece, SCENERY, CHARACTER)
	assert_eq(tall.material_override.shader, AsciiMaterializer.SHADER_PEEK)
	assert_eq(upstairs.material_override.shader, AsciiMaterializer.SHADER_PEEK)
	assert_eq(low.material_override.shader, AsciiMaterializer.SHADER)
	assert_eq(hero.material_override.shader, AsciiMaterializer.SHADER)
