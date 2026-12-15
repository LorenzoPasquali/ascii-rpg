class_name AsciiStyle
extends Resource
## Valores de estilo num lugar só: tamanho das células, paleta e rampa.
## "Célula" é o retângulo da tela ocupado por um caractere.

const MIN_CELL_PX := 2.0

@export_group("Células (pixels lógicos a 1080p)")
@export var scenery_cell_px := Vector2(8, 12)
@export var character_cell_px := Vector2(6, 9)

@export_group("Paleta")
@export var background := Color("#05070b")
@export var moon := Color("#8fa3b8")
@export var ambient := Color("#10161c")
## Vermelho-sangue: exclusivo do jogador.
@export var player := Color("#8a0b0b")
## Laranja: só fogo e fontes de luz.
@export var fire := Color("#ff7a1a")
@export var highlight := Color("#e8f0ff")
@export var water := Color("#1c3550")
@export var grass := Color("#434a3a")
## Barra de stamina: verde apagado, longe do vermelho e do laranja.
@export var stamina := Color("#7f9a6b")

@export_group("Glifos")
@export var glyph_ramp: GlyphRamp


## Tamanho real da célula: cresce com a escala da tela (notebook em 150%)
## e com a aproximação da câmera.
static func cell_px_for(base: Vector2, screen_scale: float, zoom: float) -> Vector2:
	return (base * screen_scale * zoom).round().max(Vector2(MIN_CELL_PX, MIN_CELL_PX))
