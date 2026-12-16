class_name GearData
extends Resource
## Um equipamento: o que se lê na tela e o que ele põe na mão.

@export var id: StringName
@export var title := ""
## Até duas linhas curtas.
@export_multiline var text := ""
## Letra que o representa na tela.
@export var glyph := "?"
## Onde se veste: `head`, `chest`, `hands`, `legs`, ou `hand` para armas e escudos.
@export var slot := &"hand"
@export var weight := 0.0
## Porcentagem tirada do dano (só armaduras).
@export var defense := 0.0
## Como aparece vestida (só armaduras): "encaixe/nó" do boneco -> malha nova.
## Ex.: "chest/Torso". O que não está aqui fica como era.
@export var looks: Dictionary[String, Mesh] = {}
@export var weapon: WeaponData
## Só serve na mão esquerda.
@export var left_only := false
