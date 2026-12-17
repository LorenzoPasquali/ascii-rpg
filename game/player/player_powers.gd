class_name PlayerPowers
extends RefCounted
## O que os poderes fazem no mundo: quem o agarrão pega e onde o solta.

## O agarrão num chefe: uma garrada, sem pegar.
const BOSS_CLAW := 40.0
## Onde o agarrado fica, à frente, e quanto sobe.
const HOLD_M := 1.05
const LIFT_M := 0.85
## Parte da volta em que ele bate no chão.
const SLAM_AT := 0.4
const LAND_M := 1.35

var _player: Player
var _held: Enemy
var _leaping: PowerData


func _init(player: Player) -> void:
	_player = player


## O golpe do poder saiu agora.
func struck(power: PowerData) -> void:
	if power.id == &"grab":
		_try_grab(power)
	elif power.id == &"leap":
		_leaping = power
		_player.motor.leap(_player.facing, _safe_distance(power.travel_m), power.active_s)
	elif power.id == &"shout":
		_shout(power)
	elif power.id == &"lament":
		_lament(power)
	elif power.id == &"hush":
		HushZone.open(_player, _player.global_position, false)


## O grito: todos à frente apanham, e os comuns voam.
func _shout(power: PowerData) -> void:
	VoiceBurst.open(_player, _player.facing, power.reach_m, power.arc_deg)
	_strike_around(power, power.reach_m, power.arc_deg)


## O lamento vai atrás de quem está travado na mira, ou do mais perto à frente.
func _lament(power: PowerData) -> void:
	var target: Node3D = _player.lock.target if _player.lock.target != null else _nearest(power, 70.0)
	Lament.open(_player, _player.facing, target, power.damage_for(_player.progress.attributes), power.reach_m, false)


## Caiu do salto: esmaga quem está em volta, uma vez.
func crush() -> void:
	var power := _leaping
	_leaping = null
	if power == null:
		return
	_strike_around(power, power.radius_m, 360.0)


## Bate uma vez em todos dentro do alcance e do ângulo.
func _strike_around(power: PowerData, reach: float, arc_deg: float) -> void:
	var center := _player.global_position
	for node: Node in _player.get_tree().get_nodes_in_group("lock_target"):
		var body := node as Node3D
		if body == null or not body.has_method(&"can_be_locked") or not body.can_be_locked():
			continue
		var away := body.global_position - center
		away.y = 0.0
		var radius: float = body.data.radius_m if body.get(&"data") != null else 0.3
		if away.length() - radius > reach or absf(body.global_position.y - center.y) > 1.5:
			continue
		var way := away.normalized() if away.length() > 0.05 else _player.facing
		if away.length() > radius and rad_to_deg(_player.facing.angle_to(way)) > arc_deg * 0.5:
			continue
		var hit := Hit.new(power.damage_for(_player.progress.attributes), way, true, _player)
		hit.freeze_s = 0.08
		hit.parryable = false
		if body is Enemy:
			hit.launch_m = power.launch_m
			(body as Enemy).hurtbox.strike(hit)
		elif body is Boss:
			(body as Boss).hurtboxes[0].strike(hit)


## Até onde dá para saltar sem cair do mapa: para antes da beira.
func _safe_distance(wanted: float) -> float:
	var space := _player.get_world_3d().direct_space_state
	var from := _player.global_position
	var step := 0.25
	var reach := 0.0
	while reach + step <= wanted + 0.001:
		var at := from + _player.facing * (reach + step)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 2.0, 1))
		if hit.is_empty() or hit.position.y < from.y - 0.6:
			return maxf(reach - 0.3, 0.0)
		reach += step
	return wanted


func step() -> void:
	if _held == null:
		return
	var fighter := _player.fighter
	var still := fighter.power != null and fighter.power.id == &"grab" \
			and fighter.state in [Fighter.State.POWER_ACTIVE, Fighter.State.POWER_RECOVER]
	if not is_instance_valid(_held) or _held.brain.state != EnemyBrain.State.GRABBED:
		_held = null
		return
	var ground := _player.global_position + _player.facing * LAND_M
	if not still:
		_held.let_go(ground)
		_held = null
		return
	var lift := smoothstep(0.0, 1.0, fighter.progress) if fighter.state == Fighter.State.POWER_ACTIVE \
			else 1.0 - smoothstep(SLAM_AT * 0.6, SLAM_AT, fighter.progress)
	_held.global_position = _player.global_position + _player.facing * HOLD_M + Vector3.UP * (0.25 + LIFT_M * lift)
	_held.facing = -_player.facing
	if fighter.state == Fighter.State.POWER_RECOVER and fighter.progress >= SLAM_AT:
		_held.slam(fighter.power.damage_for(_player.progress.attributes), ground)
		_held = null


func _try_grab(power: PowerData) -> void:
	var target := _nearest(power)
	if target is Enemy:
		if (target as Enemy).grab():
			_held = target
	elif target is Boss:
		var boss := target as Boss
		boss.hurtboxes[0].strike(Hit.new(BOSS_CLAW * power.damage_for(_player.progress.attributes) / power.damage,
				_player.facing, true, _player))


## O mais perto à frente, dentro do alcance.
func _nearest(power: PowerData, arc_deg := -1.0) -> Node3D:
	var wide := arc_deg if arc_deg > 0.0 else power.arc_deg
	var best: Node3D = null
	var best_m := power.reach_m
	for node: Node in _player.get_tree().get_nodes_in_group("lock_target"):
		var body := node as Node3D
		if body == null or not body.has_method(&"can_be_locked") or not body.can_be_locked():
			continue
		var to := body.global_position - _player.global_position
		to.y = 0.0
		var radius: float = body.data.radius_m if body.get(&"data") != null else 0.3
		var distance := to.length() - radius
		if distance > best_m or absf(body.global_position.y - _player.global_position.y) > 1.0:
			continue
		if to.length() > 0.05 and rad_to_deg(_player.facing.angle_to(to.normalized())) > wide * 0.5 + 15.0:
			continue
		best = body
		best_m = distance
	return best
