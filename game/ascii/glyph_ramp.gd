class_name GlyphRamp
extends Resource
## Rampa de glifos: os caracteres do mais ralo (espaço) ao mais denso.
## O brilho de um ponto da cena vira um índice nesta rampa.
## Gerada por `dev/build_glyph_atlas.gd`; não editar à mão.

## Do mais ralo ao mais denso; começa com espaço.
@export var glyphs: String
## Fração de pixels pintados de cada glifo, na mesma ordem.
@export var coverage: PackedFloat32Array
## Tamanho de cada glifo dentro do atlas.
@export var cell_px: Vector2i
## Imagem com todos os glifos numa linha só, na mesma ordem.
@export var atlas: Texture2D


func glyph_count() -> int:
	return glyphs.length()


## Posição do glifo na rampa, ou -1 se ele não existe.
func index_of(ch: String) -> int:
	return glyphs.find(ch)
