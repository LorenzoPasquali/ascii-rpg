class_name GearData
extends Resource
## Um equipamento: o que se lê na tela e o que ele põe na mão.

@export var id: StringName
@export var title := ""
## Até duas linhas curtas.
@export_multiline var text := ""
## Letra que o representa na tela.
@export var glyph := "?"
@export var weapon: WeaponData
## Só serve na mão esquerda.
@export var left_only := false
