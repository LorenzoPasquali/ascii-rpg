class_name AsciiTechnique
extends Node
## Base das técnicas ASCII. Uma técnica "veste" o conteúdo da cena quando é
## ligada e desfaz tudo quando é desligada.


func activate(_content: Node3D, _camera: Camera3D, _style: AsciiStyle) -> void:
	pass


## Desfaz tudo o que `activate` fez.
func deactivate() -> void:
	pass


## Novo tamanho das células, já em pixels reais da tela.
func update_cells(_scenery_px: Vector2, _character_px: Vector2) -> void:
	pass
