extends SceneTree
## Gera o atlas de glifos, a rampa e o respingo da chuva a partir da fonte.
## Precisa de janela (sem --headless, que não desenha nada):
##   "$(cat tools/godot-path.local)" --path game -s res://dev/build_glyph_atlas.gd
## Depois rode tools/test.sh, que importa as imagens novas.

const FONT_PATH := "res://ascii/fonts/JetBrainsMono-Bold.ttf"
const OUT_DIR := "res://ascii/glyphs/"
const CANDIDATES := " .,'`-_~^:;=+*!/\\|()<>[]?ircvxzsunaeowmkpqdbhy0358Q&$#%WMNDBHRG@"
const CELL := Vector2i(32, 48)
const FONT_SIZE := 47
## Linha de base dentro da célula: centraliza as letras maiúsculas.
const BASELINE := 41.0


## Escreve um texto com uma letra por célula.
class GlyphStrip extends Control:
	var font: Font
	var text := ""
	var cell := Vector2.ZERO
	var font_px := 0
	var baseline := 0.0

	func _draw() -> void:
		for i in text.length():
			var w := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
			var pos := Vector2(i * cell.x + (cell.x - w) * 0.5, baseline)
			draw_string(font, pos, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)


func _initialize() -> void:
	_build()


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var strip := await _render(CANDIDATES, CELL, FONT_SIZE, BASELINE)
	var entries: Array[Dictionary] = []
	for i in CANDIDATES.length():
		var img := strip.get_region(Rect2i(Vector2i(i * CELL.x, 0), CELL))
		entries.append({"ch": CANDIDATES[i], "img": img, "cov": _coverage(img)})
	entries.sort_custom(func(a, b): return a.cov < b.cov)

	var atlas := Image.create(CELL.x * entries.size(), CELL.y, false, Image.FORMAT_RGBA8)
	var glyphs := ""
	var coverage := PackedFloat32Array()
	for i in entries.size():
		atlas.blit_rect(entries[i].img, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
		glyphs += entries[i].ch
		coverage.append(entries[i].cov)
	atlas.save_png(OUT_DIR + "glyph_atlas.png")
	_save_ramp(glyphs, coverage)

	var splash := await _render("(o)", Vector2i(26, 64), 44, 46.0)
	splash.save_png(OUT_DIR + "splash.png")
	print("Rampa gerada: ", glyphs)
	quit()


func _render(text: String, cell: Vector2i, font_px: int, baseline: float) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(cell.x * text.length(), cell.y)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var strip := GlyphStrip.new()
	strip.font = load(FONT_PATH)
	strip.text = text
	strip.cell = cell
	strip.font_px = font_px
	strip.baseline = baseline
	viewport.add_child(strip)
	root.add_child(viewport)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := viewport.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	viewport.queue_free()
	# Branco em todo lugar: só o alfa carrega o desenho.
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
	return img


func _coverage(img: Image) -> float:
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			sum += img.get_pixel(x, y).a
	return sum / float(img.get_width() * img.get_height())


## Escreve o .tres como texto: o PNG recém-criado ainda não foi importado,
## então não dá para carregá-lo aqui e usar o ResourceSaver.
func _save_ramp(glyphs: String, coverage: PackedFloat32Array) -> void:
	var f := FileAccess.open(OUT_DIR + "glyph_ramp.tres", FileAccess.WRITE)
	f.store_string("""[gd_resource type="Resource" script_class="GlyphRamp" load_steps=3 format=3]

[ext_resource type="Script" path="res://ascii/glyph_ramp.gd" id="1"]
[ext_resource type="Texture2D" path="res://ascii/glyphs/glyph_atlas.png" id="2"]

[resource]
script = ExtResource("1")
glyphs = %s
coverage = %s
cell_px = %s
atlas = ExtResource("2")
""" % [var_to_str(glyphs), var_to_str(coverage), var_to_str(CELL)])
	f.close()
