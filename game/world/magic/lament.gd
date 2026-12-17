class_name Lament
extends Node3D
## O lamento: uma voz que voa devagar atrás de alguém. Some na parede, no fim
## do alcance ou no primeiro corpo.

const SPEED_MPS := 9.0
const TURN_DEG_PER_S := 120.0
const RADIUS_M := 0.4
const HIGH_M := 1.1
const WORLD_MASK := 0b0001

@export var trail: GPUParticles3D

var hostile := false
var spent := false

var _source: Node3D
var _target: Node3D
var _way := Vector3.BACK
var _damage := 0.0
var _left_m := 14.0
var _fade_s := 0.0


static func open(source: Node3D, way: Vector3, target: Node3D, damage: float, reach_m: float, against_player: bool, from_m := 0.6) -> Lament:
	var made: Lament = load("res://world/magic/lament.tscn").instantiate()
	made.hostile = against_player
	made._source = source
	made._target = target
	made._way = Vector3(way.x, 0, way.z).normalized()
	made._damage = damage
	made._left_m = reach_m
	source.get_parent().add_child(made)
	made.global_position = source.global_position + Vector3.UP * HIGH_M + made._way * from_m
	made.trail.restart()
	return made


func _ready() -> void:
	VoiceBurst.write_glyphs(trail, "S~-.")


func _physics_process(delta: float) -> void:
	if spent:
		_fade_s += delta
		if _fade_s > trail.lifetime:
			queue_free()
		return
	_turn(delta)
	var step := _way * SPEED_MPS * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step + _way * RADIUS_M, WORLD_MASK)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_end()
		return
	global_position += step
	_left_m -= step.length()
	for box in _boxes():
		var to := box.global_position - global_position
		if Vector2(to.x, to.z).length() <= box.radius_m + RADIUS_M and absf(to.y) < 1.6:
			var hit := Hit.new(_damage, _way, _damage >= 30.0, _source if is_instance_valid(_source) else null)
			hit.parryable = false
			box.strike(hit)
			_end()
			return
	if _left_m <= 0.0:
		_end()


## Vira aos poucos para o alvo; sem ele, segue reto.
func _turn(delta: float) -> void:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return
	if _target.has_method(&"can_be_locked") and not _target.can_be_locked():
		return
	var to := _target.global_position - global_position
	if Vector2(to.x, to.z).length() < 0.2:
		return
	var yaw := rotate_toward(atan2(_way.x, _way.z), atan2(to.x, to.z), deg_to_rad(TURN_DEG_PER_S) * delta)
	_way = Vector3(sin(yaw), 0, cos(yaw))


func _boxes() -> Array[Hurtbox]:
	var made: Array[Hurtbox] = []
	if hostile:
		var player := get_tree().get_first_node_in_group("player") as Player
		if player != null and not player.health.is_dead():
			made.append(player.hurtbox)
		return made
	for node in get_tree().get_nodes_in_group("lock_target"):
		if not node.has_method(&"can_be_locked") or not node.can_be_locked():
			continue
		if node is Enemy:
			made.append((node as Enemy).hurtbox)
		elif node is Boss:
			made.append_array((node as Boss).hurtboxes)
	return made


func _end() -> void:
	spent = true
	trail.emitting = false
