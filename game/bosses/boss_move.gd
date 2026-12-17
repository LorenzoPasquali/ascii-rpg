class_name BossMove
extends Resource
## Um golpe de chefe: o que faz e quando ele pode escolher.

## SWING abre um leque à frente; SPIN varre a volta inteira; FIRE queima
## enquanto dura.
## GROUND sai do chão onde o jogador estava; MIST solta uma névoa; DIVE
## mergulha e sobe em outro ponto.
## WAVE é uma onda que se abre em volta dele; LAMENT persegue; HUSH cala.
enum Kind { SWING, SPIN, FIRE, GROUND, MIST, DIVE, WAVE, LAMENT, HUSH }

@export var id: StringName
@export var kind := Kind.SWING
@export var attack: AttackData

@export_group("Quando")
@export var range_min_m := 0.0
@export var range_max_m := 3.0
## Largura, à frente dele, em que o jogador precisa estar.
@export var front_deg := 120.0
## Chance em relação aos outros golpes.
@export var weight := 1.0
## 1: desde o começo; 2: só depois do urro.
@export var phase := 1
## Descanso deste golpe depois de usado.
@export var cooldown_s := 0.0
## Golpe que emenda neste na segunda parte da luta.
@export var follow: StringName
