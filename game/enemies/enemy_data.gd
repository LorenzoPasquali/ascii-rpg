class_name EnemyData
extends Resource
## Números de um tipo de inimigo.

@export var life := 60.0
## Golpe leve só o desmonta: volta uma vez, com metade da vida (o esqueleto).
@export var revives := false
## Fica enterrado na lama até chegarem a `rise_m` metros (o afogado).
@export var buried := false
@export var rise_m := 3.0
## Quanto fica abaixo do chão; zero, fica de pé como estátua (o sentinela).
@export var bury_m := 1.8
## Quanto paga ao morrer.
@export var money := 0
@export var walk_mps := 1.2
@export var chase_mps := 2.6
## Só golpe pesado o faz cambalear.
@export var needs_heavy_to_stagger := false
## Velocidade de giro: quem gira devagar pode ser contornado.
@export var turn_deg_per_s := 320.0
## Quanto recua depois de bater.
@export var back_off_m := 0.0

@export_group("O que deixa cair")
## Utilizáveis que às vezes caem dele (ver `ItemCatalog`).
@export var drops: Array[StringName] = []
@export_range(0.0, 1.0) var drop_chance := 0.0

@export_group("Golpes")
@export var attacks: Array[AttackData] = []
## A que distância cada golpe começa, na mesma ordem.
@export var attack_ranges_m: Array[float] = []
@export var wait_min_s := 0.8
@export var wait_max_s := 1.8

@export_group("Sentidos")
@export var sight_m := 9.0
@export var sight_deg := 120.0
@export var forget_s := 4.0
## Longe assim do posto, desiste.
@export var leash_m := 16.0

@export_group("Corpo")
@export var radius_m := 0.32
@export var height_m := 1.6
