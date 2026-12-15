extends GutTest


func test_format_text_rounds_fps_and_shows_ms():
	assert_eq(FpsCounter.format_text(59.6, 16.78), "60 FPS  16.8 ms")


func test_format_text_low_fps():
	assert_eq(FpsCounter.format_text(9.4, 106.0), "9 FPS  106.0 ms")


func test_format_info():
	assert_eq(FpsCounter.format_info("gl_compatibility", "4.6.2"), "gl_compatibility  Godot 4.6.2")
