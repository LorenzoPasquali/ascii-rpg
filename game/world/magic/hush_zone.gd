class_name HushZone
extends Node3D
## O silêncio: um círculo no chão em que o outro lado fica lento. O do
## jogador atrasa inimigos; o do chefe atrasa o jogador e cala os poderes.

const GROUP := &"hush_zone"
const RADIUS_M := 4.0
const LIFE_S := 5.0
const ENEMY_TEMPO := 0.5
const BOSS_TEMPO := 0.8
const PLAYER_PACE := 0.7

@export var letters: GPUParticles3D

## Contra o jogador.
var hostile := false

var _time := 0.0


static func open(source: Node3D, at: Vector3, against_player: bool) -> HushZone:
	var made: HushZone = load("res://world/magic/hush_zone.tscn").instantiate()
	made.hostile = against_player
	source.get_parent().add_child(made)
	made.global_position = at
	return made


## Este corpo está dentro de um silêncio feito contra ele?
static func holds(body: Node3D, is_player: bool) -> bool:
	for zone: HushZone in body.get_tree().get_nodes_in_group(GROUP):
		if zone.hostile == is_player and zone.covers(body.global_position):
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)
	VoiceBurst.write_glyphs(letters, "·.°-")


func covers(at: Vector3) -> bool:
	var to := at - global_position
	return _time < LIFE_S and Vector2(to.x, to.z).length() <= RADIUS_M and absf(to.y) < 2.0


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= LIFE_S:
		letters.emitting = false
	if _time >= LIFE_S + letters.lifetime:
		queue_free()
