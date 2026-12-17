class_name PowerData
extends Resource
## Um poder de parte demoníaca: um golpe a mais, pago em fôlego.

@export var id: StringName
## Nome na tela.
@export var title := ""
@export_multiline var text := ""
## Letra que o representa na tela.
@export var glyph := "?"
## Demônio cuja parte, entregue no altar, traz este poder.
@export var part: StringName
@export var stamina_cost := 40.0
@export var windup_s := 0.4
@export var active_s := 0.3
@export var recover_s := 0.8
@export var damage := 40.0
## Magia: vem com a voz, sai por outro botão e cresce com ela.
@export var spell := false
## Quanto o dano cresce por ponto do atributo acima de 10: 0.05 é 5%.
@export var strength_scale := 0.05
@export var scales_with := &"strength"
@export var reach_m := 2.5
@export var arc_deg := 60.0
## Quanto ele anda (o salto).
@export var travel_m := 0.0
## Raio do esmagamento em volta, na queda; zero, não esmaga.
@export var radius_m := 0.0
## Quanto joga longe os inimigos comuns.
@export var launch_m := 0.0
## Pose em `AttackPoses.POWER_POSES`.
@export var pose: StringName


func damage_for(attributes: Dictionary) -> float:
	return damage * (1.0 + strength_scale * LevelRules.effective(attributes.get(scales_with, LevelRules.START)))
