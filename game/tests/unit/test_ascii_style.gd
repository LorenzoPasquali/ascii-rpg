extends GutTest


func test_cell_at_1080p_no_zoom():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.0, 1.0), Vector2(8, 12))


func test_cell_scales_with_hidpi():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 2.0, 1.0), Vector2(16, 24))
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.5, 1.0), Vector2(12, 18))


func test_cell_grows_with_zoom():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.0, 2.0), Vector2(16, 24))


func test_cell_never_below_two_pixels():
	assert_eq(AsciiStyle.cell_px_for(Vector2(1, 1), 1.0, 0.75), Vector2(2, 2))
