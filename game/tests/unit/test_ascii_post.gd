extends GutTest


func test_grid_at_1080p():
	assert_eq(AsciiPostTechnique.cell_grid_size(Vector2i(1920, 1080), Vector2(8, 12)), Vector2i(240, 90))


func test_grid_rounds_up_partial_cells():
	assert_eq(AsciiPostTechnique.cell_grid_size(Vector2i(1366, 768), Vector2(8, 12)), Vector2i(171, 64))


func test_deactivate_restores_camera_mask():
	var content: Node3D = add_child_autofree(Node3D.new())
	var camera: Camera3D = add_child_autofree(Camera3D.new())
	var technique: AsciiPostTechnique = add_child_autofree(AsciiPostTechnique.new())
	var style: AsciiStyle = load("res://ascii/ascii_style.tres")
	var mask := camera.cull_mask
	technique.activate(content, camera, style)
	assert_ne(camera.cull_mask, mask)
	technique.deactivate()
	assert_eq(camera.cull_mask, mask)
	assert_eq(technique.get_child_count(), 0)
