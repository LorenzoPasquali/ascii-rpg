extends GutTest

var ramp: Resource


func before_all():
	ramp = load("res://ascii/glyphs/glyph_ramp.tres")


func test_is_a_glyph_ramp():
	assert_true(ramp is GlyphRamp)


func test_starts_with_empty_space():
	assert_eq(ramp.glyphs[0], " ")
	assert_eq(ramp.coverage[0], 0.0)


func test_sorted_from_sparse_to_dense():
	for i in range(1, ramp.coverage.size()):
		assert_true(ramp.coverage[i] >= ramp.coverage[i - 1], "glifo %d fora de ordem" % i)


func test_has_the_reference_glyphs():
	for ch in "@#WM&$Q.,-~'/\\()=":
		assert_true(ramp.index_of(ch) >= 0, "falta o glifo " + ch)
	assert_eq(ramp.index_of("Z"), -1)


func test_atlas_size_matches_cells():
	assert_eq(ramp.glyphs.length(), ramp.coverage.size())
	assert_eq(ramp.atlas.get_width(), ramp.glyph_count() * ramp.cell_px.x)
	assert_eq(ramp.atlas.get_height(), ramp.cell_px.y)


func test_has_enough_letters_to_mix():
	assert_gt(ramp.glyph_count(), 54)
	for ch in "pqdbxzcsuvnaeowmk08QDBNH":
		assert_true(ramp.index_of(ch) >= 0, "falta o glifo " + ch)


func test_project_default_matches_the_ramp():
	# O valor do projeto vale até a cena escrever o dela.
	var text := FileAccess.get_file_as_string("res://project.godot")
	var at := text.find("ascii_glyph_count={")
	assert_string_contains(text.substr(at, 60), "%.1f" % ramp.glyph_count())
