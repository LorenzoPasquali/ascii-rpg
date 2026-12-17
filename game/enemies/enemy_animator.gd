class_name EnemyAnimator
extends Node
## Anima um inimigo por conta, como o `RigAnimator` faz com o jogador. O
## jeito de cada tipo andar vem dos números abaixo.

const SMOOTH_PER_S := 11.0
const KNOCK_LEAN := deg_to_rad(42.0)
const GLOW_ENERGY := 2.6
## Na morte: parte do tempo caindo, e quando começa a se desfazer.
const FALL_PART := 0.28
const DISSOLVE_FROM := 0.7
const SINK_M := 0.5

@export var rig: Node3D
@export var body: Node3D
@export var hips: Node3D
@export var torso: Node3D
@export var head: Node3D
@export var leg_left: Node3D
@export var leg_right: Node3D
@export var arm_left: Node3D
@export var arm_right: Node3D
## Vazia em quem ataca com as mãos.
@export var weapon: Node3D
## Brilho frio do aviso.
@export var glow: OmniLight3D
@export var letters: DissolveLetters

@export_group("Corpo")
@export var hip_m := 0.8
@export var thigh_m := 0.42
@export var shin_m := 0.44
@export var hip_side_m := 0.1

@export_group("Jeito")
## Tronco e cabeça em repouso, em graus para a frente.
@export var stoop_deg := 30.0
@export var head_deg := -15.0
## 0 a 1: quanto arrasta a perna direita.
@export var limp := 0.0
## Balanço do corpo de um lado para o outro, em graus.
@export var sway_deg := 3.0
## 0 a 1: usa as mãos como patas.
@export var crawl := 0.0
@export var arm_rest := Vector3(-10, 0, 12)
@export var elbow_rest_deg := -25.0
@export var blade_rest := Vector2(40, -20)

var phase := 0.0

var _time := 0.0
var _pace := 0.0
var _going := 0.0
var _twist := 0.0
var _weight := 0.0
var _pose := EnemyPoses.at(&"club_side", EnemyBrain.State.WINDUP, 0.0)
var _from_pose := {}
var _from_weight := 0.0
var _last_attack: AttackData
var _knock := Vector2.ZERO
## Quanto estava caído ao começar a se levantar.
var _fallen := 0.0


func _ready() -> void:
	_time = randf() * 10.0


## Sem o balanço sorteado de cada um.
func still() -> void:
	_time = 0.0


func advance(brain: EnemyBrain, velocity: Vector3, facing: Vector3, delta: float) -> void:
	show_state(brain.state, brain.progress, brain.attack, brain.push, velocity, facing, delta)


## O mesmo, para quem não tem um `EnemyBrain` (os chefes de duas pernas).
func show_state(state: EnemyBrain.State, progress: float, attack: AttackData, shove: Vector3,
		velocity: Vector3, facing: Vector3, delta: float) -> void:
	_time += delta
	var k := 1.0 - exp(-SMOOTH_PER_S * delta)
	var local := Vector3(velocity.x, 0, velocity.z).rotated(Vector3.UP, -atan2(facing.x, facing.z))
	var speed := local.length()
	_pace = lerpf(_pace, speed, k)
	_going = lerpf(_going, clampf(speed / 0.8, 0.0, 1.0), k)
	var backward := local.z < -0.3 * speed
	phase = wrapf(phase + speed * delta / Gait.stride_m(_pace) * (-1.0 if backward else 1.0), 0.0, 1.0)
	var twist := 0.0
	if speed > 0.2:
		twist = atan2(local.x, local.z)
		if backward:
			twist = wrapf(twist + PI, -PI, PI)
	_twist = lerp_angle(_twist, twist, k)
	_step_attack(state, progress, attack, delta)
	var push := Vector2.ZERO
	if state in [EnemyBrain.State.STAGGER, EnemyBrain.State.PARRIED, EnemyBrain.State.GRABBED]:
		var way := shove.rotated(Vector3.UP, -atan2(facing.x, facing.z))
		push = Vector2(way.x, way.z) * KNOCK_LEAN * ((1.0 - progress) if state == EnemyBrain.State.STAGGER else 0.8)
	_knock = _knock.lerp(push, 1.0 - exp(-26.0 * delta))
	var dead := progress if state == EnemyBrain.State.DEAD else 0.0
	# Caído pelo agarrão: deita como na morte e se levanta, sem se desfazer.
	if state == EnemyBrain.State.DOWN:
		dead = FALL_PART * (1.0 - smoothstep(0.65, 1.0, progress))
	elif state == EnemyBrain.State.COLLAPSED:
		# No fim, os ossos tremem: vai voltar.
		dead = FALL_PART * smoothstep(0.0, 0.12, progress)
		torso.position.x += 0.02 * sin(_time * 50.0) * smoothstep(0.7, 1.0, progress)
	elif state == EnemyBrain.State.RISING:
		dead = _fallen * (1.0 - smoothstep(0.0, 1.0, progress))
	if state != EnemyBrain.State.RISING:
		_fallen = dead if state == EnemyBrain.State.COLLAPSED else 0.0
	_pose_body(dead)
	_pose_leg(leg_left, phase, hip_side_m, 0.0)
	_pose_leg(leg_right, fposmod(phase + 0.5, 1.0), -hip_side_m, limp)
	_pose_arms(dead)
	_pose_fall(shove, facing, dead)


func _step_attack(state: EnemyBrain.State, progress: float, attack: AttackData, delta: float) -> void:
	var attacking := state in [EnemyBrain.State.WINDUP, EnemyBrain.State.ACTIVE, EnemyBrain.State.RECOVER]
	var shine := 0.0
	if attacking:
		if attack != _last_attack:
			_last_attack = attack
			_from_pose = _pose
			_from_weight = _weight
		var pose := EnemyPoses.at(attack.pose, state, progress)
		_weight = pose[&"weight"]
		if state == EnemyBrain.State.WINDUP:
			if _from_weight > 0.01:
				pose = EnemyPoses.mixed(_from_pose, pose, _weight)
			_weight = lerpf(_from_weight, 1.0, _weight)
			shine = progress * progress
			pose[&"blade"] += Vector2(sin(_time * 71.0), sin(_time * 59.0)) * 0.04 * shine
			pose[&"right_elbow"] += sin(_time * 67.0) * 0.04 * shine
		elif state == EnemyBrain.State.ACTIVE:
			shine = 1.0 - progress
		_pose = pose
	else:
		_weight *= exp(-14.0 * delta)
		_last_attack = null
	glow.light_energy = GLOW_ENERGY * shine
	# Luz apagada não ocupa uma das poucas vagas de luz do cenário.
	glow.visible = shine > 0.01


func _pose_body(dead: float) -> void:
	var breath := sin(_time * 1.7)
	var step := cos(phase * TAU)
	var drag := maxf(-step, 0.0) * limp
	var height := hip_m + 0.02 * cos(phase * 2.0 * TAU) * _going - 0.06 * drag * _going
	height -= _pose[&"crouch"] * _weight + 0.3 * hip_m * smoothstep(0.0, FALL_PART * 0.6, dead) * (1.0 - smoothstep(FALL_PART * 0.6, FALL_PART, dead))
	hips.position = Vector3(-0.03 * step * _going, height, 0.0)
	hips.rotation = Vector3(0.0, _twist + step * 0.12 * _going, 0.06 * step * _going)
	torso.position = Vector3(hips.position.x, height + 0.006 * breath, 0.0)
	var sway := deg_to_rad(sway_deg)
	var rest := Vector3(
		deg_to_rad(stoop_deg) + 0.03 * breath + 0.16 * drag * _going + 0.025 * _pace,
		-step * 0.14 * _going + 0.05 * sin(_time * 0.7),
		sway * step * _going + sway * 0.5 * sin(_time * 0.9))
	torso.rotation = rest.lerp(_pose[&"torso"], _weight) + Vector3(_knock.y, 0.0, -_knock.x)
	# Caído, o corpo se estende no chão.
	torso.rotation = torso.rotation.lerp(Vector3(0.1, 0.15, 0.0), smoothstep(0.08, FALL_PART, dead))
	hips.rotation.y += _pose[&"torso"].y * 0.35 * _weight
	# A cabeça procura o jogador, e cai de lado de vez em quando.
	head.rotation = Vector3(
		-torso.rotation.x * 0.75 + deg_to_rad(head_deg) * 0.4 + 0.05 * breath,
		-torso.rotation.y * 0.8,
		-torso.rotation.z * 0.5 + 0.16 * sin(_time * 0.53) * (1.0 - _weight))


func _pose_leg(leg: Node3D, at: float, side: float, lame: float) -> void:
	var size := (thigh_m + shin_m) / 0.9
	var step := Gait.step(at, _pace)
	var idle := Vector3(side * 1.5, 0.0, 0.1 if side > 0.0 else -0.1)
	var foot := idle.lerp(Vector3(side * 0.9, step.y * lerpf(1.0, 0.1, lame), step.z * size * lerpf(1.0, 0.6, lame) - 0.14 * lame), _going)
	var ground := foot.rotated(Vector3.UP, _twist)
	var reach := hips.basis.inverse() * (ground - hips.position) - Vector3(side, 0.0, 0.0)
	var open := atan2(reach.x, -reach.y)
	var angles := Gait.bend(Vector2(reach.z, -Vector2(reach.x, reach.y).length()), thigh_m, shin_m)
	leg.basis = Basis(Vector3.BACK, open) * Basis(Vector3.RIGHT, -angles.x)
	(leg.get_node(^"Shin") as Node3D).rotation.x = angles.y


func _pose_arms(dead: float) -> void:
	var step := cos(phase * TAU) * _going
	var limp_arms := smoothstep(0.05, FALL_PART, dead)
	for side: float in [1.0, -1.0]:
		var right := side < 0.0
		var rest := arm_rest * (PI / 180.0)
		# Balança ao contrário da perna do mesmo lado; de quatro, vai mais longe.
		var swing := step * side * lerpf(0.22, 0.75, crawl)
		var shoulder := Vector3(rest.x + swing - _knock.length() * 0.5, rest.y * side, rest.z * side + _knock.length() * 0.8 * side)
		var elbow := deg_to_rad(elbow_rest_deg) - maxf(-swing, 0.0) * 0.5 * crawl
		shoulder = shoulder.lerp(_pose[&"right" if right else &"left"], _weight)
		elbow = lerpf(elbow, _pose[&"right_elbow" if right else &"left_elbow"], _weight)
		shoulder = shoulder.lerp(Vector3(0.0, 0.0, 0.9 * side), limp_arms)
		var arm := arm_right if right else arm_left
		arm.rotation = shoulder
		(arm.get_node(^"Forearm") as Node3D).rotation.x = lerpf(elbow, -0.2, limp_arms)
	if weapon == null:
		return
	var aim := (blade_rest * (PI / 180.0) + Vector2(0.05 * step, 0.0)).lerp(_pose[&"blade"], _weight)
	aim = aim.lerp(Vector2(1.45, aim.y), limp_arms)
	var holder := torso.basis * arm_right.basis * (weapon.get_parent() as Node3D).basis
	weapon.basis = holder.inverse() * Basis.from_euler(Vector3(aim.x, aim.y, 0.0))


## Salto do golpe; na morte, tomba para onde foi empurrado e afunda.
func _pose_fall(shove: Vector3, facing: Vector3, dead: float) -> void:
	var lift: float = _pose[&"lift"] * _weight
	if dead <= 0.0:
		body.transform = Transform3D(Basis.IDENTITY, Vector3.UP * lift)
		return
	var way := shove.rotated(Vector3.UP, -atan2(facing.x, facing.z))
	way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	var drop := clampf((dead - 0.05) / (FALL_PART - 0.05), 0.0, 1.0)
	var angle := 1.5 * drop * drop - 0.08 * sin(PI * clampf((dead - FALL_PART) / 0.08, 0.0, 1.0))
	var gone := smoothstep(DISSOLVE_FROM, 1.0, dead)
	body.transform = Transform3D(Basis(Vector3.UP.cross(way).normalized(), angle), Vector3.UP * (0.15 * drop - SINK_M * gone))
	if dead >= DISSOLVE_FROM:
		letters.rise(way * hip_m)
