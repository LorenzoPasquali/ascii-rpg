class_name AsciiObjectTechnique
extends Node
## Liga e desliga o visual ASCII num pedaço da cena: cada material 3D se
## desenha com glifos. As luzes chegam ao shader pelo nó `AsciiLighting`, que o laboratório mantém sempre ligado
## (a grama e a água também precisam dele).

var _content: Node3D
var _scenery_px := Vector2.ZERO
var _character_px := Vector2.ZERO


func activate(content: Node3D, style: AsciiStyle) -> void:
	_content = content
	_scenery_px = style.scenery_cell_px
	_character_px = style.character_cell_px
	AsciiMaterializer.apply(content, style.scenery_cell_px, style.character_cell_px)


func deactivate() -> void:
	if _content == null:
		return
	AsciiMaterializer.revert(_content)
	_content = null


## Novo tamanho das células, já em pixels reais da tela.
func update_cells(scenery_px: Vector2, character_px: Vector2) -> void:
	_scenery_px = scenery_px
	_character_px = character_px
	if _content != null:
		AsciiMaterializer.set_cells(_content, scenery_px, character_px)


## Veste uma peça que entrou na cena depois de `activate`.
func convert(part: Node3D) -> void:
	if _content != null:
		AsciiMaterializer.apply(part, _scenery_px, _character_px)
