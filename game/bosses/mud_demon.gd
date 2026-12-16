class_name MudDemon
extends Boss
## O demônio da lama: não sai do poço. Bate com os braços, faz braços saírem
## do chão onde o jogador estava, cospe névoa e mergulha para subir em outro
## ponto.

const GROUND_STRIKE := preload("res://bosses/ground_strike.tscn")
const MIST := preload("res://bosses/mist_cloud.tscn")
## Na segunda parte, o outro braço sai perto do primeiro.
const SECOND_ARM_M := 2.2
## Mergulhando, sobe pelo menos esta distância longe de onde estava.
const DIVE_MIN_M := 3.0

## Raio do poço: nunca sai dele.
@export var pool_m := 6.5

var _diving := false
var _rng := RandomNumberGenerator.new()
var _strikes: Array[GroundStrike] = []
var _clouds: Array[MistCloud] = []
var _layer_body := 0


func _ready() -> void:
	super()
	roam_m = pool_m
	_rng.randomize()
	brain.move_started.connect(_on_move_started)
	_layer_body = collision_layer


func home() -> Vector3:
	return _home.origin


func strikes() -> Array[GroundStrike]:
	_strikes = _strikes.filter(func(s: GroundStrike) -> bool: return is_instance_valid(s))
	return _strikes


func clouds() -> Array[MistCloud]:
	_clouds = _clouds.filter(func(c: MistCloud) -> bool: return is_instance_valid(c))
	return _clouds


func can_be_locked() -> bool:
	return super() and not _diving


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_inside_tree():
		return
	if _diving and brain.state != BossBrain.State.ACTIVE:
		_surface()
	# Nunca fora do poço, nem empurrado.
	var out := _flat(global_position - _home.origin)
	if out.length() > pool_m:
		global_position = _home.origin + out.normalized() * pool_m


func sleep() -> void:
	if _diving:
		_surface()
	global_position = _home.origin
	for strike in strikes():
		strike.queue_free()
	for cloud in clouds():
		cloud.queue_free()
	super()


func _on_move_started(move: BossMove) -> void:
	if move.kind != BossMove.Kind.GROUND or not _has_prey():
		return
	_spawn_strike(_player.global_position)
	if brain.phase > 1:
		var side := Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * SECOND_ARM_M
		_spawn_strike(_player.global_position + side)


func _spawn_strike(at: Vector3) -> void:
	var strike: GroundStrike = GROUND_STRIKE.instantiate()
	get_parent().add_child(strike)
	strike.global_position = Vector3(at.x, global_position.y, at.z)
	strike.start(brain.attack, self, brain.attack.windup_s * (data.phase_2_windup if brain.phase > 1 else 1.0))
	_strikes.append(strike)


func _on_swung() -> void:
	super()
	match brain.move.kind:
		BossMove.Kind.MIST:
			if _has_prey():
				var to := _flat(_player.global_position - global_position)
				var cloud: MistCloud = MIST.instantiate()
				get_parent().add_child(cloud)
				cloud.global_position = global_position + to.normalized() * minf(to.length(), 7.0)
				cloud.start(brain.attack.damage, self)
				_clouds.append(cloud)
		BossMove.Kind.DIVE:
			_dive()


func _dive() -> void:
	_diving = true
	rig.visible = false
	for box in hurtboxes:
		box.collision_layer = 0
	collision_layer = 0


func _surface() -> void:
	_diving = false
	var from := global_position
	var at := from
	for i in 12:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * pool_m * 0.9
		at = _home.origin + Vector3(sin(a) * r, 0, cos(a) * r)
		if _flat(at - from).length() >= DIVE_MIN_M:
			break
	global_position = at
	reset_physics_interpolation()
	rig.visible = true
	if brain.state != BossBrain.State.DEAD:
		for box in hurtboxes:
			box.collision_layer = 4
		collision_layer = _layer_body
	if _has_prey():
		var to := _flat(_player.global_position - global_position)
		if to.length() > 0.1:
			facing = to.normalized()
