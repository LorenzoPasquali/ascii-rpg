class_name ItemData
extends Resource
## Um utilizável, em números.

@export var id: StringName
## Nome na tela.
@export var title := ""
## Até duas linhas curtas.
@export_multiline var text := ""
## Letra que o representa na tela.
@export var glyph := "?"
@export var start_count := 1
## Volta à quantidade inicial ao descansar e ao morrer.
@export var refills_at_rest := false

@export_group("Uso")
@export var use_s := 1.0
## Instante do efeito. Quem apanha antes não perde a dose.
@export var effect_at_s := 0.6

@export_group("Efeito")
@export var heal := 0.0
## Por quanto a recuperação de stamina é multiplicada; zero, não mexe.
@export var stamina_boost := 0.0
## Quanto o dano cresce: 0.25 é 25%. Dura `boost_s`.
@export var damage_boost := 0.0
@export var boost_s := 0.0
