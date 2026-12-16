class_name DragonAnimator
extends Node
## Move o dragão por conta: quatro patas que pisam de verdade, pescoço e rabo
## que chegam atrasados, para o corpo ter peso. O corpo anda dentro de `body`,
## que gira inteiro no golpe do rabo.

const SMOOTH_PER_S := 9.0
const CHEST_M := 1.78
## Ossos: frente (braço, antebraço) e trás (coxa, canela, calcanhar).
const ARM_M := Vector2(0.95, 0.92)
const LEG_M := Vector2(0.9, 0.8)
const HOCK_M := 0.6
const ANKLE_M := 0.17
const FRONT_FOOT := Vector3(0.68, 0, 0.16)
const HIND_FOOT := Vector3(0.66, 0, -1.75)
const STRIDE_M := 1.7
const ON_GROUND := 0.64
const LIFT_M := 0.3
## Altura em que o rabo quer ficar, do quadril à ponta.
const TAIL_HIGH := [1.72, 1.28, 0.88, 0.6, 0.46, 0.4, 0.42, 0.5]
## Na morte: parte do tempo caindo, e quando começa a se desfazer.
const FALL_PART := 0.36
const DISSOLVE_FROM := 0.72
const SINK_M := 0.9
const BREATH_GLOW := 2.4

@export var body: Node3D
@export var chest: Node3D
@export var rump: Node3D
@export var neck: Array[Node3D] = []
@export var head: Node3D
@export var jaw: Node3D
@export var muzzle: Node3D
@export var tail: Array[Node3D] = []
@export var sting: Node3D
## Esquerda e direita.
@export var arms: Array[Node3D] = []
@export var legs: Array[Node3D] = []
@export var wings: Array[Node3D] = []
## Brilho frio do aviso, nas patas e no rabo.
@export var glow: OmniLight3D
@export var letters: DissolveLetters

var phase := 0.0

var _time := 0.0
var _going := 0.0
var _pose := DragonPoses.REST.duplicate()
var _from := DragonPoses.REST.duplicate()
var _last_attack: AttackData
var _was := BossBrain.State.SLEEP
var _yaw := INF
var _turning := 0.0
## O giro do corpo, atrasado: puxa o rabo.
var _drag := 0.0
var _aim := 0.0
## Velocidade, no corpo dele.
var _moving := Vector3.ZERO
var _pace := 0.0


func _ready() -> void:
	_time = randf() * 10.0


func advance_boss(brain: BossBrain, velocity: Vector3, facing: Vector3, delta: float) -> void:
	_time += delta
	_step_pose(brain, delta)
	_step_walk(velocity, facing, delta)
	var dead := brain.progress if brain.state == BossBrain.State.DEAD else 0.0
	var fall := smoothstep(0.04, FALL_PART, dead)
	_pose_body(brain, dead, fall)
	_pose_neck(fall)
	_pose_tail(brain, fall)
	for i in 2:
		_pose_front(i, fall)
		_pose_hind(i, fall)
		_pose_wing(i, fall)
	if dead >= DISSOLVE_FROM:
		letters.rise(Vector3(0, 0.5, -1.0))


## De onde sai o fogo, com -Z para fora da boca.
func mouth() -> Transform3D:
	return muzzle.global_transform.orthonormalized()


func tail_tip() -> Vector3:
	return sting.global_position


## Para que lado do corpo o fogo vai, em radianos: o pescoço acompanha.
static func fire_angle(attack: AttackData, progress: float) -> float:
	var half := deg_to_rad(attack.arc_deg) * 0.5
	return lerpf(-half, half, progress) * (1.0 if attack.from_right else -1.0)


func _step_pose(brain: BossBrain, delta: float) -> void:
	var state := brain.state
	var attacking := state in [BossBrain.State.WINDUP, BossBrain.State.ACTIVE, BossBrain.State.RECOVER]
	var shine := 0.0
	_aim = 0.0
	if attacking:
		if brain.attack != _last_attack or (state == BossBrain.State.WINDUP and _was != state):
			_last_attack = brain.attack
			_from = _pose
		_pose = DragonPoses.at(brain.attack.pose, state, brain.progress)
		if state == BossBrain.State.WINDUP:
			# O aviso começa de onde o corpo estava.
			_pose = DragonPoses.blended(_from, _pose, smoothstep(0.0, DragonPoses.ARM_PART, brain.progress))
			shine = brain.progress * brain.progress
			_pose[&"jaw"] += sin(_time * 61.0) * 1.2 * shine
		elif state == BossBrain.State.ACTIVE:
			shine = 1.0 - brain.progress
		if brain.move.kind == BossMove.Kind.FIRE:
			shine = 0.0
			var side := fire_angle(brain.attack, 0.0)
			match state:
				BossBrain.State.WINDUP: _aim = side * smoothstep(0.5, 1.0, brain.progress)
				BossBrain.State.ACTIVE: _aim = fire_angle(brain.attack, brain.progress)
				BossBrain.State.RECOVER: _aim = -side * (1.0 - smoothstep(0.6, 1.0, brain.progress))
	elif state == BossBrain.State.ROAR:
		var up := smoothstep(0.0, 0.25, brain.progress) * (1.0 - smoothstep(0.8, 1.0, brain.progress))
		_pose = DragonPoses.blended(_pose, DragonPoses.blended(DragonPoses.REST, DragonPoses.filled(DragonPoses.POSES[&"roar"][0]), up), 1.0 - exp(-14.0 * delta))
		_last_attack = null
	else:
		_pose = DragonPoses.blended(_pose, DragonPoses.REST, 1.0 - exp(-8.0 * delta))
		_last_attack = null
	_was = state
	glow.light_energy = BREATH_GLOW * shine
	glow.visible = shine > 0.01
	if glow.visible:
		var spot := sting if brain.move.kind == BossMove.Kind.SPIN else (muzzle if brain.attack.pose == &"bite" else _paw(arms[0 if not brain.attack.from_right else 1]))
		glow.global_position = spot.global_position


func _step_walk(velocity: Vector3, facing: Vector3, delta: float) -> void:
	var yaw := atan2(facing.x, facing.z)
	if _yaw == INF:
		_yaw = yaw
	var spin := angle_difference(_yaw, yaw) / maxf(delta, 0.0001)
	_yaw = yaw
	var k := 1.0 - exp(-SMOOTH_PER_S * delta)
	_turning = lerpf(_turning, clampf(spin, -3.0, 3.0), k)
	_drag = lerpf(_drag, _turning, 1.0 - exp(-3.0 * delta))
	# Em metros do corpo, que está em escala: senão a pata escorrega.
	var pace := Vector3(velocity.x, 0, velocity.z) / (body.get_parent() as Node3D).scale.x
	_moving = _moving.lerp(pace.rotated(Vector3.UP, -yaw), k)
	_pace = _moving.length() + absf(_turning) * 1.3
	_going = lerpf(_going, clampf(_pace / 0.5, 0.0, 1.0), k)
	phase = fposmod(phase + _pace * delta / STRIDE_M, 1.0)


func _pose_body(brain: BossBrain, dead: float, fall: float) -> void:
	var breath := sin(_time * 1.3)
	var around := 0.0
	if brain.state == BossBrain.State.ACTIVE and brain.move.kind == BossMove.Kind.SPIN:
		around = TAU * brain.progress * (1.0 if brain.attack.from_right else -1.0)
	body.rotation = Vector3(0, deg_to_rad(_pose[&"yaw"]) + around, 0)
	body.position.y = -SINK_M * smoothstep(DISSOLVE_FROM, 1.0, dead)
	var step := sin(phase * TAU)
	chest.position = Vector3(
		_pose[&"push"].x + 0.05 * step * _going,
		lerpf(CHEST_M - _pose[&"drop"] + 0.02 * breath + 0.035 * cos(phase * 2.0 * TAU) * _going, 0.78, fall),
		_pose[&"push"].y)
	chest.rotation = Vector3(
		deg_to_rad(_pose[&"pitch"]) * (1.0 - fall) + 0.01 * breath,
		0.05 * step * _going,
		deg_to_rad(_pose[&"roll"]) * (1.0 - fall) + 0.04 * step * _going + 0.3 * fall)
	# O quadril balança ao contrário do peito e não sobe com ele.
	rump.rotation = Vector3(-chest.rotation.x * 0.85, -0.1 * step * _going - _drag * 0.1 + deg_to_rad(_pose[&"tail"]) * 0.5, -chest.rotation.z * 0.5 - 0.05 * step * _going)


func _pose_neck(fall: float) -> void:
	var bends: Vector3 = _pose[&"neck"]
	var look := deg_to_rad(_pose[&"look"]) + _aim + _turning * 0.16 + 0.05 * sin(_time * 0.6) * (1.0 - absf(signf(_aim)))
	var above := _in_body(chest)
	var twist := 0.0
	for i in neck.size():
		var t := i / float(neck.size() - 1)
		var rise := lerpf(bends.x, bends.y, t * 2.0) if t < 0.5 else lerpf(bends.y, bends.z, t * 2.0 - 1.0)
		rise += 2.5 * sin(_time * 1.3 - i * 0.7) - 5.0 * sin(phase * TAU * 2.0 - i * 0.6) * _going * 0.4
		# Morto, o pescoço se deita para o lado.
		rise = lerpf(rise, -24.0 if i == 0 else (-8.0 if i == 1 else 0.0), fall)
		twist = lerpf(look * smoothstep(0.0, 1.0, (i + 1) / float(neck.size())), 0.25 * (i + 1), fall)
		above = _aim_bone(neck[i], above, rise, twist)
	var nod: float = lerpf(_pose[&"head"] + 2.0 * sin(_time * 1.3 - 3.0), -4.0, fall)
	above = _aim_bone(head, above, nod, twist)
	if fall > 0.0:
		head.rotation.z += 0.5 * fall
	jaw.rotation.x = deg_to_rad(lerpf(_pose[&"jaw"] + 1.5 * sin(_time * 1.3), 22.0, fall))


## Cada elo desce até a altura que lhe cabe: nunca entra no chão.
func _pose_tail(brain: BossBrain, fall: float) -> void:
	var above := _in_body(rump)
	var curl := deg_to_rad(_pose[&"tail"])
	var bent := 0.0
	for i in tail.size():
		var bone := tail[i]
		var from := (above * bone.position).y
		var high: float = TAIL_HIGH[i + 1] + _pose[&"tail_up"] * (i + 1) / tail.size()
		high = lerpf(high, 0.4 * _thick(i), fall)
		if brain.state == BossBrain.State.WINDUP and brain.move.kind == BossMove.Kind.SPIN:
			high += 0.05 * sin(_time * 40.0) * brain.progress
		high = maxf(high + 0.04 * sin(_time * 0.9 - i * 0.6) * (1.0 - fall), 0.42 * _thick(i))
		var rise := asin(clampf((high - from) / (0.95 * _thick(i)), -0.85, 0.85))
		var wave := 0.07 * sin(_time * 0.8 - i * 0.75) + 0.1 * sin(phase * TAU - i * 0.8) * _going
		bent += (wave + curl - _drag * 0.1) * (1.0 - fall * 0.6)
		above = _aim_bone(bone, above, -rad_to_deg(rise), bent + _flat_yaw(rump))


func _thick(i: int) -> float:
	var size := 1.0
	for j in i + 1:
		size *= tail[j].scale.x
	return size


## Vira um osso para a inclinação (graus, para cima) e o lado pedidos, medidos
## no corpo, e devolve onde ele ficou.
func _aim_bone(bone: Node3D, above: Transform3D, rise_deg: float, side: float) -> Transform3D:
	var size := bone.scale
	var wanted := Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, -deg_to_rad(rise_deg))
	bone.basis = (above.basis.orthonormalized().inverse() * wanted).scaled_local(size)
	return above * bone.transform


func _flat_yaw(node: Node3D) -> float:
	var ahead := _in_body(node).basis.z
	return atan2(ahead.x, ahead.z)


func _in_body(node: Node3D) -> Transform3D:
	var made := node.transform
	var up := node.get_parent() as Node3D
	while up != body:
		made = up.transform * made
		up = up.get_parent() as Node3D
	return made


# --- Pernas ---

## Onde o pé está agora, no corpo. Andando ou virando, o pé no chão recua na
## velocidade do chão e não escorrega.
func _foot(rest: Vector3, offset: float) -> Vector3:
	var at := fposmod(phase + offset, 1.0)
	var flow := _moving + Vector3.UP.cross(rest) * _turning
	var travel := flow / maxf(_pace, 0.05) * STRIDE_M * ON_GROUND
	var up := 0.0
	var along: float
	if at < ON_GROUND:
		along = 0.5 - at / ON_GROUND
	else:
		var t := (at - ON_GROUND) / (1.0 - ON_GROUND)
		along = -0.5 + smoothstep(0.0, 1.0, t)
		up = LIFT_M * sin(PI * t)
	return rest + (travel * along + Vector3.UP * up) * _going


func _pose_front(i: int, fall: float) -> void:
	var side := 1.0 if i == 0 else -1.0
	var arm := arms[i]
	var foot := _foot(FRONT_FOOT * Vector3(side, 1, 1), 0.25 if i == 0 else 0.75)
	var lifted: Vector3 = _pose[&"left" if i == 0 else &"right"]
	foot = (foot + lifted).lerp(Vector3(side * 1.15, 0, 0.75), fall)
	foot.y = maxf(foot.y, 0.0)
	var above := _in_body(chest)
	var ankle := foot + Vector3.UP * ANKLE_M
	var forearm := arm.get_node(^"Forearm") as Node3D
	var bones := _bend(above, arm, ankle, ARM_M, -1.0)
	arm.basis = bones[0]
	forearm.basis = bones[1]
	# A pata solta do chão aponta as garras para a frente e para baixo.
	var tilt := clampf(lifted.y, 0.0, 1.0) * -0.7 * (1.0 - fall) + clampf(foot.y * 1.4, 0.0, 0.5) * (1.0 if lifted.y < 0.1 else 0.0)
	_flatten(_paw(arm), above * arm.transform * forearm.transform, tilt, side * 0.12)


func _pose_hind(i: int, fall: float) -> void:
	var side := 1.0 if i == 0 else -1.0
	var leg := legs[i]
	var foot := _foot(HIND_FOOT * Vector3(side, 1, 1), 0.0 if i == 0 else 0.5)
	foot = foot.lerp(Vector3(side * 1.2, 0, -1.4), fall)
	var above := _in_body(rump)
	var ankle := foot + Vector3.UP * ANKLE_M
	# O calcanhar fica no ar, atrás da pata.
	var lean := lerpf(0.5, 1.15, fall) + foot.y * 0.9
	var heel := ankle + Vector3(0, cos(lean), -sin(lean)) * HOCK_M
	var shin := leg.get_node(^"Shin") as Node3D
	var bones := _bend(above, leg, heel, LEG_M, 1.0)
	leg.basis = bones[0]
	shin.basis = bones[1]
	var hock := shin.get_node(^"Hock") as Node3D
	var down := above * leg.transform * shin.transform
	hock.basis = down.basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, -lean)
	_flatten(hock.get_node(^"Paw") as Node3D, down * hock.transform, foot.y * 1.6, side * 0.14)


## Dobra uma perna de dois ossos até o alvo. `way`: 1 dobra como joelho, -1
## como cotovelo.
func _bend(above: Transform3D, joint: Node3D, target: Vector3, bones: Vector2, way: float) -> Array[Basis]:
	var reach := above.affine_inverse() * target - joint.position
	var open := atan2(reach.x, -reach.y)
	var angles := Gait.bend(Vector2(reach.z * way, -Vector2(reach.x, reach.y).length()), bones.x, bones.y)
	return [Basis(Vector3.BACK, open) * Basis(Vector3.RIGHT, -angles.x * way), Basis(Vector3.RIGHT, angles.y * way)]


func _flatten(paw: Node3D, above: Transform3D, tilt: float, out: float) -> void:
	paw.basis = above.basis.orthonormalized().inverse() * Basis(Vector3.UP, out) * Basis(Vector3.RIGHT, tilt)


func _paw(arm: Node3D) -> Node3D:
	return arm.get_node(^"Forearm/Paw") as Node3D


# --- Asas ---

func _pose_wing(i: int, fall: float) -> void:
	var wing := wings[i]
	var side := 1.0 if i == 0 else -1.0
	var open := lerpf(_pose[&"spread"], 0.6, fall)
	var flap := 2.0 * sin(_time * 1.3 - 0.8) + 3.0 * sin(phase * TAU * 2.0) * _going
	var up := lerpf(lerpf(38.0, 24.0, open) + _pose[&"raise"] + flap, -14.0, fall)
	var back := lerpf(58.0, 6.0, open)
	# A asa direita é a esquerda no espelho.
	wing.basis = Basis.from_scale(Vector3(side, 1, 1)) * Basis(Vector3.UP, deg_to_rad(back)) * Basis(Vector3.BACK, deg_to_rad(up))
	var hand := wing.get_node(^"Hand") as Node3D
	# Dobrada, a mão da asa desce rente ao flanco, com o pano em pé.
	var folded := Basis(Vector3.BACK, deg_to_rad(-72.0)) * Basis(Vector3.UP, deg_to_rad(34.0)) * Basis(Vector3.RIGHT, deg_to_rad(-58.0))
	var opened := Basis(Vector3.BACK, deg_to_rad(-14.0))
	hand.basis = Basis(folded.get_rotation_quaternion().slerp(opened.get_rotation_quaternion(), open))
	(wing.get_node(^"Web") as Node3D).scale.z = lerpf(0.5, 1.0, open)
	hand.scale = Vector3(1, 1, lerpf(0.55, 1.0, open))
