class_name AsciiObjectTechnique
extends Node
## Liga e desliga o visual ASCII num pedaço da cena: cada material 3D se desenha com glifos. As luzes chegam ao
## shader pelo nó `AsciiLighting`, que o laboratório mantém sempre ligado
## (a grama e a água também precisam dele).

var _content: Node3D


func activate(content: Node3D, style: AsciiStyle) -> void:
	_content = content
	AsciiMaterializer.apply(content, style.scenery_cell_px, style.character_cell_px)


func deactivate() -> void:
	if _content == null:
		return
	AsciiMaterializer.revert(_content)
	_content = null


## Novo tamanho das células, já em pixels reais da tela.
func update_cells(scenery_px: Vector2, character_px: Vector2) -> void:
	if _content != null:
		AsciiMaterializer.set_cells(_content, scenery_px, character_px)
