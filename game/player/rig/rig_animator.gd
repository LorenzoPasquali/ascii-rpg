class_name RigAnimator
extends Node
## Anima o boneco por conta, sem arquivos de animação. A passada (`Gait`)
## anda com a distância e as pernas são dobradas até o pé, que assim fica
## parado no chão enquanto pisa. O resto segue a velocidade e o estado.

## Acima deste giro entre olhar e andar, ele anda de costas.
const MAX_LEG_TWIST := deg_to_rad(100.0)
const SMOOTH_PER_S := 12.0
## Panos demoram mais para acompanhar o corpo.
const CLOTH_PER_S := 7.0
const RUN_MPS := Gait.RUN_MPS
const WALK_LEAN := deg_to_rad(6.0)
const RUN_LEAN := deg_to_rad(15.0)
const ROLL_CENTER := Vector3(0, 0.55, 0)
## Altura do quadril parado.
const HIP_HEIGHT_M := 0.89
const HIP_SIDE_M := 0.11
const THIGH_M := 0.45
const SHIN_M := 0.4
const ANKLE_M := 0.07
## Do tornozelo ao meio do pé.
const BALL_M := 0.12
## A perna de pau é um pouco mais curta que a boa: daí o mancar.
const PEG_M := 0.885
const PEG_SIDE_MAX := 0.16
## Mola que amortece a queda: o corpo desce, as pernas dobram e ele volta.
const SQUAT_STIFFNESS := 220.0
const SQUAT_DAMPING := 20.0
const SQUAT_PER_FALL := 0.7
const MAX_FALL_MPS := 10.0
const MAX_SQUAT_M := 0.28
const ROLL_SQUAT := 2.2
const JUMP_STRETCH := 1.6
## Quanto o tronco fica para trás ao arrancar e frear, por m/s de mudança.
const INERTIA_LEAN := deg_to_rad(5.0)
## Quanto o corpo deita na curva, por rad/s de giro correndo.
const BANK := 0.03
## Quanto a mão da espada atrasa quando ele gira, por rad/s.
const SWORD_LAG := 0.045
## Ritmo de erguer e baixar a guarda.
const GUARD_PER_S := 20.0
const KNOCK_LEAN := deg_to_rad(38.0)
## Ajoelhado no joelho bom, com a perna de pau esticada à frente.
const KNEEL_HIP_M := 0.56
const RISE_S := 0.5

@export var rig: PlayerRig
@export var body: Node3D
@export var hips: Node3D
@export var torso: Node3D

## De onde vêm golpes, bloqueio, tombo e morte. Vazio: só anda.
var fighter: Fighter:
	set(value):
		fighter = value
		fighter.attack_started.connect(_on_attack_started)
		fighter.blocked.connect(_on_blocked)

## Onde está na passada, de 0 a 1. Em 0 o pé bom pisa; em 0,5, a madeira.
var phase := 0.0

var _time := 0.0
var _pace := 0.0
## 0 parado, 1 andando; e 0 andando, 1 correndo.
var _going := 0.0
var _run := 0.0
var _air := 0.0
var _fall_pose := 0.0
var _tuck := 0.0
var _hip_yaw := 0.0
## Inclinação do tronco no espaço do boneco: x = lado, y = frente.
var _lean := Vector2.ZERO
## Velocidade que os panos "sentem", atrasada.
var _wind := Vector2.ZERO
## Quanto o corpo está abaixado (m) e a velocidade disso.
var _squat := 0.0
var _squat_speed := 0.0
var _fall := 0.0
## Velocidade atrasada: a diferença para a real é o tranco de arrancar e frear.
var _slow_move := Vector2.ZERO
var _real_move := Vector2.ZERO
var _last_yaw := 0.0
var _turn := 0.0
## Pose de golpe ou bloqueio de cada mão, e quanto ela vale sobre a de andar.
var _poses: Array[Dictionary] = [AttackPoses.at(&"slash_in", Fighter.State.WINDUP, 1.0, 0.0), AttackPoses.at(&"slash_in", Fighter.State.WINDUP, 1.0, 0.0)]
var _weights: Array[float] = [0.0, 0.0]
## De onde o preparo partiu: emendar golpes não dá salto.
var _from_pose := {}
var _from_weight := 0.0
## Tranco do golpe levado, no espaço do boneco.
var _knock := Vector2.ZERO
var _last_state := PlayerMotor.State.GROUND
## 0 a 1: quanto já ajoelhou, em tempo e em pose.
var _kneel_time := 0.0
var _kneel := 0.0
## Quanto a cabeça virou para trás no gole.
var _sip := 0.0


## Giro do quadril em relação ao olhar.
static func legs_yaw(facing: Vector3, move: Vector3) -> float:
	if move.length_squared() < 0.0001:
		return 0.0
	var twist := _twist(facing, move)
	return wrapf(twist + PI, -PI, PI) if absf(twist) > MAX_LEG_TWIST else twist


static func is_backward(facing: Vector3, move: Vector3) -> bool:
	return move.length_squared() >= 0.0001 and absf(_twist(facing, move)) > MAX_LEG_TWIST


static func _twist(facing: Vector3, move: Vector3) -> float:
	return wrapf(atan2(move.x, move.z) - atan2(facing.x, facing.z), -PI, PI)


func advance(motor: PlayerMotor, facing: Vector3, delta: float) -> void:
	_time += delta
	var k := 1.0 - exp(-SMOOTH_PER_S * delta)
	var move := Vector3(motor.velocity.x, 0.0, motor.velocity.z)
	var speed := move.length()
	var local := move.rotated(Vector3.UP, -atan2(facing.x, facing.z))
	var airborne := motor.state == PlayerMotor.State.AIR
	var rolling := motor.state == PlayerMotor.State.DODGE

	_pace = lerpf(_pace, speed, k)
	if not airborne and not rolling:
		phase = wrapf(phase + speed * delta / Gait.stride_m(_pace) * (-1.0 if is_backward(facing, move) else 1.0), 0.0, 1.0)
	_going = lerpf(_going, clampf(speed / 1.5, 0.0, 1.0), k)
	_run = clampf((_pace - Gait.WALK_MPS) / (Gait.RUN_MPS - Gait.WALK_MPS), 0.0, 1.0)
	_air = lerpf(_air, 1.0 if airborne else 0.0, k)
	_fall_pose = lerpf(_fall_pose, smoothstep(1.0, -4.0, motor.velocity.y) if airborne else 0.0, k)
	_tuck = lerpf(_tuck, 1.0 if rolling and motor.dodge_progress < 0.72 else 0.0, 1.0 - exp(-SMOOTH_PER_S * 2.0 * delta))
	_hip_yaw = lerp_angle(_hip_yaw, legs_yaw(facing, move), k)
	var direction := Vector2(local.x, local.z) / maxf(speed, 0.01)
	_lean = _lean.lerp(direction * lerpf(WALK_LEAN * _going, RUN_LEAN, _run), k)
	_wind = _wind.lerp(Vector2(local.x, local.z), 1.0 - exp(-CLOTH_PER_S * delta))
	_real_move = Vector2(local.x, local.z)
	_slow_move = _slow_move.lerp(_real_move, k)
	_turn = lerpf(_turn, wrapf(rig.rotation.y - _last_yaw, -PI, PI) / delta, k)
	_last_yaw = rig.rotation.y
	_step_squat(motor, delta)
	_step_fight(facing, delta)
	_step_kneel(delta)

	_pose_body()
	_pose_good_leg()
	_pose_peg_leg()
	_pose_arms()
	_pose_skirt()
	_pose_cloth(motor.velocity.y if airborne else 0.0, delta)
	_pose_roll(motor)


func _step_fight(facing: Vector3, delta: float) -> void:
	if fighter == null:
		return
	var attacking := fighter.state in [Fighter.State.WINDUP, Fighter.State.CHARGE, Fighter.State.ACTIVE, Fighter.State.RECOVER]
	for side in 2:
		var mirrored := side == Fighter.Hand.LEFT
		if side == fighter.hand and attacking:
			var pose := AttackPoses.at(fighter.attack.pose, fighter.state, fighter.progress, fighter.charge)
			if mirrored:
				pose = AttackPoses.mirrored(pose)
			_weights[side] = pose[&"weight"]
			if fighter.state == Fighter.State.WINDUP:
				_weights[side] = lerpf(_from_weight, 1.0, pose[&"weight"])
				if _from_weight > 0.01:
					pose = AttackPoses.mixed(_from_pose, pose, pose[&"weight"])
			elif fighter.state == Fighter.State.CHARGE:
				# Treme de esforço, cada vez mais.
				pose[&"blade"] += Vector2(sin(_time * 73.0), sin(_time * 61.0)) * 0.035 * fighter.charge
			_poses[side] = pose
		elif side == fighter.hand and fighter.state == Fighter.State.BLOCK:
			_weights[side] = lerpf(_weights[side], 1.0, 1.0 - exp(-GUARD_PER_S * delta))
			var guard := AttackPoses.guard()
			_poses[side] = AttackPoses.mixed(_poses[side], AttackPoses.mirrored(guard) if mirrored else guard, _weights[side])
		elif side == fighter.hand and fighter.state == Fighter.State.USE:
			var gulp := AttackPoses.drink(fighter.progress)
			_weights[side] = lerpf(_weights[side], gulp[&"weight"], 1.0 - exp(-GUARD_PER_S * delta))
			_poses[side] = AttackPoses.mirrored(gulp) if mirrored else gulp
		else:
			_weights[side] *= exp(-GUARD_PER_S * delta)
	var sip := sin(PI * fighter.progress) if fighter.state == Fighter.State.USE else 0.0
	_sip = lerpf(_sip, sip, 1.0 - exp(-GUARD_PER_S * delta))
	var push := Vector2.ZERO
	if fighter.state == Fighter.State.STAGGER:
		var local := fighter.direction.rotated(Vector3.UP, -atan2(facing.x, facing.z))
		push = Vector2(local.x, local.z) * KNOCK_LEAN * (1.0 - fighter.progress)
	_knock = _knock.lerp(push, 1.0 - exp(-28.0 * delta))


func _step_kneel(delta: float) -> void:
	var resting := fighter != null and fighter.state == Fighter.State.REST
	_kneel_time = move_toward(_kneel_time, 1.0 if resting else 0.0, delta / (Fighter.KNEEL_S if resting else RISE_S))
	_kneel = smoothstep(0.0, 1.0, _kneel_time)


func _on_attack_started() -> void:
	_from_pose = _poses[fighter.hand]
	_from_weight = _weights[fighter.hand]


func _on_blocked(_hit: Hit) -> void:
	_squat_speed += 1.6
	_knock.y -= 0.22


func _fall_down() -> float:
	return fighter.progress if fighter != null and fighter.state == Fighter.State.DEAD else 0.0


func _step_squat(motor: PlayerMotor, delta: float) -> void:
	if motor.state != _last_state:
		if _last_state == PlayerMotor.State.AIR:
			_squat_speed += minf(_fall, MAX_FALL_MPS) * SQUAT_PER_FALL
		elif _last_state == PlayerMotor.State.DODGE:
			_squat_speed += ROLL_SQUAT
		elif motor.velocity.y > 0.0:
			_squat_speed -= JUMP_STRETCH
		_last_state = motor.state
	_fall = maxf(-motor.velocity.y, 0.0) if motor.state == PlayerMotor.State.AIR else 0.0
	_squat_speed += (-_squat * SQUAT_STIFFNESS - _squat_speed * SQUAT_DAMPING) * delta
	_squat = clampf(_squat + _squat_speed * delta, -0.05, MAX_SQUAT_M)


## +1 com o pé bom todo à frente, -1 com a madeira à frente.
func _swing() -> float:
	return cos((phase - 0.02) * TAU) * _going * (1.0 - _air) * (1.0 - _tuck)


func _pose_body() -> void:
	var breath := sin(_time * TAU * 0.25)
	var swing := _swing()
	# Meio do apoio da perna de pau: o corpo passa por cima dela, que não
	# dobra, e afunda no joelho bom na outra metade.
	var peg := phase - 0.5 - Gait.duty(_pace) * 0.5
	var bob := lerpf(0.02, -0.022, _run) * cos(peg * 2.0 * TAU) + lerpf(0.012, 0.026, _run) * cos(peg * TAU)
	var height := HIP_HEIGHT_M + (bob - 0.025) * _going * (1.0 - _air) - _squat - 0.12 * _tuck
	for side in 2:
		height -= _poses[side][&"crouch"] * _weights[side]
	height -= 0.3 * smoothstep(0.0, 0.3, _fall_down()) * (1.0 - smoothstep(0.3, 0.55, _fall_down()))
	height = lerpf(height, KNEEL_HIP_M, _kneel)
	var sway := cos(peg * TAU) * _going * (1.0 - _air)
	hips.position = Vector3(-0.02 * sway, height, 0.0)
	# O quadril ergue o lado da madeira enquanto ela passa no ar.
	hips.rotation = Vector3(0.0, _hip_yaw - swing * 0.14, 0.07 * sway + 0.02 * (1.0 - _going))

	var jolt := (_real_move - _slow_move) * INERTIA_LEAN
	var bank := clampf(_turn * BANK * _pace / RUN_MPS, -0.22, 0.22)
	torso.position = Vector3(-0.03 * sway, height + breath * 0.005, 0.0)
	torso.rotation = Vector3(
		_lean.y + jolt.y + maxf(_squat, 0.0) * 1.9 + breath * 0.014 + 0.04 + deg_to_rad(52.0) * _tuck
			+ absf(swing) * 0.05 * _run - 0.1 * _air * (1.0 - _fall_pose) + 0.16 * _fall_pose,
		swing * lerpf(0.14, 0.26, _run) + _hip_yaw * 0.15 - 0.1 * (1.0 - _going),
		-_lean.x - jolt.x - bank - 0.06 * sway)
	for side in 2:
		var twist: Vector3 = _poses[side][&"torso"]
		torso.rotation = torso.rotation.lerp(twist, _weights[side])
		# O quadril puxa o golpe, mas gira menos que os ombros.
		hips.rotation.y += twist.y * 0.4 * _weights[side]
	# No meio do caminho ele se curva mais, para pôr o joelho no chão.
	torso.rotation = torso.rotation.lerp(Vector3(0.2 + breath * 0.02, -0.12, 0.03), _kneel)
	torso.rotation.x += 0.35 * sin(PI * _kneel)
	torso.rotation += Vector3(_knock.y, 0.0, -_knock.x)
	# A cabeça fica firme no rumo, sem acompanhar o balanço dos ombros.
	rig.joint(&"head").rotation = Vector3(
		-torso.rotation.x * 0.65 + deg_to_rad(60.0) * _tuck + breath * 0.01 - 0.42 * _sip + 0.36 * _kneel,
		-torso.rotation.y * 0.9 + sin(_time * 0.6) * 0.05 * (1.0 - _going),
		-torso.rotation.z * 0.6)


## Leva um ponto do chão (no rumo das pernas) para a junta da perna.
func _to_hip(target: Vector3, side: float) -> Vector3:
	var ground := target.rotated(Vector3.UP, _hip_yaw)
	return hips.basis.inverse() * (ground - hips.position) - Vector3(side, 0.0, 0.0)


func _pose_good_leg() -> void:
	var step := Gait.step(phase, _pace)
	var ball := Vector3(0.13, 0.0, 0.17).lerp(Vector3(lerpf(0.1, 0.05, _run), step.y, step.z), _going)
	var pitch := step.x * _going
	# No ar o joelho sobe; caindo, a perna procura o chão.
	ball = ball.lerp(Vector3(0.12, lerpf(0.42, 0.1, _fall_pose), lerpf(0.36, 0.26, _fall_pose)), _air)
	pitch = lerpf(pitch, lerpf(0.6, 0.25, _fall_pose), _air)
	ball = ball.lerp(Vector3(0.1, 0.46, 0.42), _tuck)
	pitch = lerpf(pitch, 0.5, _tuck)
	ball = ball.lerp(Vector3(0.14, 0.02, -0.44), _kneel)
	pitch = lerpf(pitch, 1.15, _kneel)
	var ankle := ball + Vector3(0.0, ANKLE_M, -BALL_M).rotated(Vector3.RIGHT, pitch)
	var reach := _to_hip(ankle, HIP_SIDE_M)
	var open := atan2(reach.x, -reach.y)
	var angles := Gait.bend(Vector2(reach.z, -Vector2(reach.x, reach.y).length()), THIGH_M, SHIN_M)
	rig.joint(&"leg_left").basis = Basis(Vector3.BACK, open) * Basis(Vector3.RIGHT, -angles.x)
	var shin := _child(&"leg_left", ^"Shin")
	if shin != null:
		shin.rotation.x = angles.y
	var foot := _child(&"leg_left", ^"Shin/Foot")
	if foot != null:
		foot.rotation.x = clampf(pitch + angles.x - angles.y, -0.6, 0.9)


## A perna de pau não dobra: o que sobra de comprimento abre para o lado,
## e o que ainda sobrar vai para trás.
func _pose_peg_leg() -> void:
	var step := Gait.step(fposmod(phase + 0.5, 1.0), _pace)
	var tip := Vector3(-0.15, 0.0, -0.13).lerp(Vector3(-0.1, minf(step.y * 0.4, 0.1), step.z * 0.85), _going)
	tip = tip.lerp(Vector3(-0.17, lerpf(0.16, 0.06, _fall_pose), lerpf(-0.42, -0.2, _fall_pose)), _air)
	tip = tip.lerp(Vector3(-0.14, 0.5, 0.72), _tuck)
	tip = tip.lerp(Vector3(-0.22, 0.02, 0.66), _kneel)
	var reach := _to_hip(tip, -HIP_SIDE_M)
	var spare := PEG_M * PEG_M - reach.y * reach.y - reach.z * reach.z
	var side := clampf(sqrt(maxf(spare, 0.0)), 0.0, PEG_SIDE_MAX)
	reach.x = -side
	var rest := PEG_M * PEG_M - reach.y * reach.y - side * side
	if spare > side * side:
		reach.z = sqrt(maxf(rest, 0.0)) * (-1.0 if reach.z <= 0.0 else 1.0)
	rig.joint(&"leg_right").quaternion = Quaternion(Vector3.DOWN, reach.normalized())


func _pose_arms() -> void:
	var swing := _swing()
	var breath := sin(_time * TAU * 0.25 + 0.6) * 0.03
	var still := 1.0 - _going
	# O braço livre bombeia do cotovelo; parado, pende um pouco à frente.
	var shoulder := Vector3(swing * lerpf(0.5, 0.85, _run) + breath + 0.15 * _run - 0.1 * still, 0.0, 0.14)
	var elbow := -lerpf(0.3, 1.45, _run) - swing * -0.25 * _run - 0.15 * still
	shoulder = shoulder.lerp(Vector3(lerpf(-0.9, -0.3, _fall_pose), 0.0, lerpf(0.5, 1.05, _fall_pose)), _air)
	elbow = lerpf(elbow, -0.7, _air)
	shoulder = shoulder.lerp(Vector3(-1.0, 0.0, 0.1), _tuck)
	elbow = lerpf(elbow, -1.7, _tuck)
	var left := fighter.weapon(Fighter.Hand.LEFT) if fighter != null else null
	var shield := left != null and left.blocks
	if shield:
		elbow = minf(elbow, -1.1)
	# Ajoelhado, estende a mão (ou o que sobrou dela) para o calor.
	shoulder = shoulder.lerp(Vector3(-0.95 + breath, 0.0, 0.1), _kneel)
	elbow = lerpf(elbow, -0.55, _kneel)
	_set_arm(&"arm_left", &"hand_left", shoulder, elbow, Fighter.Hand.LEFT)

	# O da espada balança menos: a arma pesa. Correndo, fica atrás do corpo.
	shoulder = Vector3(-swing * lerpf(0.22, 0.16, _run) - breath + lerpf(-0.12, 0.5, _run), 0.0, -lerpf(0.16, 0.34, _run))
	elbow = -lerpf(0.55, 0.35, _run)
	shoulder = shoulder.lerp(Vector3(lerpf(-0.2, 0.3, _fall_pose), 0.0, lerpf(-0.6, -0.95, _fall_pose)), _air)
	elbow = lerpf(elbow, -0.6, _air)
	shoulder = shoulder.lerp(Vector3(-0.6, 0.0, -0.25), _tuck)
	elbow = lerpf(elbow, -1.2, _tuck)
	shoulder = shoulder.lerp(Vector3(-0.3 + breath, 0.0, -0.32), _kneel)
	elbow = lerpf(elbow, -0.7, _kneel)
	_set_arm(&"arm_right", &"hand_right", shoulder, elbow, Fighter.Hand.RIGHT)

	# A lâmina é mirada no espaço do corpo: guarda baixa à frente; correndo,
	# vai arrastada para trás, pelo lado de fora.
	var pitch := lerpf(0.5 - swing * 0.05 + breath, 0.3 + swing * 0.06, _run)
	var yaw := lerpf(-0.22 - 0.2 * _going, -2.35, smoothstep(0.0, 1.0, _run)) - clampf(_turn * SWORD_LAG, -0.6, 0.6)
	pitch = lerpf(pitch, lerpf(0.1, 0.45, _fall_pose), _air)
	yaw = lerpf(lerpf(yaw, -1.2, _air * (1.0 - _run)), -1.5, _tuck)
	pitch = lerpf(pitch, 0.34, _kneel)
	yaw = lerpf(yaw, -0.95, _kneel)
	_aim_hand(&"arm_right", &"hand_right", Vector2(pitch, yaw), Fighter.Hand.RIGHT)
	# Na esquerda, o escudo descansa virado para fora; a espada, espelhada.
	_aim_hand(&"arm_left", &"hand_left", Vector2(0.1, 1.25) if shield else Vector2(pitch, -yaw), Fighter.Hand.LEFT)


## Mira o que está na mão no espaço do corpo: x = para baixo, y = para a esquerda.
func _aim_hand(arm: StringName, slot: StringName, aim: Vector2, side: Fighter.Hand) -> void:
	aim = aim.lerp(_poses[side][&"blade"], _weights[side])
	# Morto, a arma deita no chão ao lado do corpo.
	aim = aim.lerp(Vector2(1.45, aim.y), smoothstep(0.15, 0.5, _fall_down()))
	var hand := rig.joint(slot)
	if rig.get_part(slot) == null:
		hand.basis = Basis.IDENTITY
		return
	var holder := torso.basis * rig.joint(arm).basis * (hand.get_parent() as Node3D).basis
	hand.basis = holder.inverse() * Basis.from_euler(Vector3(aim.x, aim.y, 0.0))


## Ombro e cotovelo; a junta da mão acompanha o antebraço da parte.
func _set_arm(arm: StringName, hand: StringName, shoulder: Vector3, elbow: float, side: Fighter.Hand) -> void:
	shoulder = shoulder.lerp(_poses[side][&"shoulder"], _weights[side])
	elbow = lerpf(elbow, _poses[side][&"elbow"], _weights[side])
	# Golpeado, os braços abrem; morto, caem moles.
	var limp := smoothstep(0.1, 0.5, _fall_down())
	shoulder.x *= 1.0 - limp
	shoulder.z += (_knock.length() * 1.1 + limp * 0.8) * (1.0 if side == Fighter.Hand.LEFT else -1.0)
	rig.joint(arm).rotation = shoulder
	var joint := rig.joint(hand).get_parent() as Node3D
	var forearm := _child(arm, ^"Forearm")
	if forearm != null:
		forearm.rotation.x = elbow
		joint.position = forearm.position
	joint.rotation.x = elbow


## A saia é presa no quadril em quatro painéis, e as coxas empurram cada um.
func _pose_skirt() -> void:
	var skirt := _child(&"chest", ^"Skirt")
	if skirt == null:
		return
	# Pendurada no tronco, mas não deita com ele.
	skirt.basis = torso.basis.inverse() * Basis(Vector3.UP, _hip_yaw)
	var forward := 0.0
	var backward := 0.0
	for leg: StringName in [&"leg_left", &"leg_right"]:
		var down := rig.joint(leg).basis * Vector3.DOWN
		var angle := atan2(down.z, -down.y)
		forward = maxf(forward, angle)
		backward = maxf(backward, -angle)
	var drag := clampf(_wind.length() / RUN_MPS, 0.0, 1.0)
	var flutter := sin(_time * 10.0) * 0.04 * drag
	_skirt_panel(skirt, ^"Front", Vector3(-minf(forward * 0.85, 1.4) + drag * 0.1 + flutter, 0.0, 0.0))
	_skirt_panel(skirt, ^"Back", Vector3(minf(backward * 0.85, 1.2) + drag * 0.22 - flutter, 0.0, 0.0))
	var spread := 0.05 + (forward + backward) * 0.1
	_skirt_panel(skirt, ^"Left", Vector3((backward - forward) * 0.35 + flutter, 0.0, spread))
	_skirt_panel(skirt, ^"Right", Vector3((backward - forward) * 0.35 - flutter, 0.0, -spread))


func _skirt_panel(skirt: Node3D, path: NodePath, angles: Vector3) -> void:
	var panel := skirt.get_node_or_null(path) as Node3D
	if panel != null:
		panel.rotation = angles


## Manto e cachecol ficam para trás de quem anda e sobem na queda.
func _pose_cloth(fall: float, delta: float) -> void:
	var strength := clampf(_wind.length() / RUN_MPS, 0.0, 1.0)
	var lift := clampf(-fall * 0.09, -0.1, 0.8)
	# O pano pende para o chão, e não no rumo do tronco inclinado.
	var back := clampf(_wind.y / RUN_MPS, 0.0, 1.3) * 0.75 - torso.rotation.x * (1.0 - _tuck) * 0.6 + lift
	# Na cambalhota o pano enrola junto com o corpo.
	back = lerpf(back, 0.05, _tuck)
	# Ao girar, o pano demora a acompanhar e abre para o lado.
	var side := -clampf(_wind.x / RUN_MPS * 0.5 + _turn * 0.05, -0.7, 0.7)
	var cloak := _child(&"chest", ^"Cloak") as ClothChain
	if cloak != null:
		cloak.blow(Vector2(maxf(back, 0.02), side), strength + 0.12, delta)
	var tails := _child(&"chest", ^"ScarfTails") as ClothChain
	if tails != null:
		tails.blow(Vector2(maxf(back * 1.25 + 0.12 * strength, 0.04), side * 1.2), strength * 1.4 + 0.15, delta)


## Cambalhota inteira na direção da esquiva, girando pelo meio do corpo.
func _pose_roll(motor: PlayerMotor) -> void:
	if motor.state != PlayerMotor.State.DODGE:
		body.transform = _fallen()
		return
	# Pelo giro do boneco, e não pela mira: ele ainda está virando para ela.
	var direction := motor.dodge_direction.rotated(Vector3.UP, -rig.rotation.y)
	var turn := Basis(Vector3.UP.cross(direction).normalized(), TAU * smoothstep(0.0, 1.0, motor.dodge_progress))
	# Encolhido ele é menor: desce para as costas tocarem o chão.
	var dip := Vector3.DOWN * 0.12 * sin(PI * motor.dodge_progress)
	body.transform = Transform3D(turn, ROLL_CENTER - turn * ROLL_CENTER + dip)


## Morto: os joelhos cedem e o corpo tomba para onde o golpe empurrou.
func _fallen() -> Transform3D:
	var t := _fall_down()
	if t <= 0.0:
		return Transform3D.IDENTITY
	var way := fighter.direction.rotated(Vector3.UP, -rig.rotation.y)
	var drop := clampf((t - 0.12) / 0.4, 0.0, 1.0)
	# Cai acelerando e quica de leve.
	var angle := 1.5 * drop * drop - 0.09 * sin(PI * clampf((t - 0.52) / 0.2, 0.0, 1.0))
	return Transform3D(Basis(Vector3.UP.cross(way).normalized(), angle), Vector3.UP * 0.16 * drop)


func _child(slot: StringName, path: NodePath) -> Node3D:
	var part := rig.get_part(slot)
	return part.get_node_or_null(path) if part != null else null
