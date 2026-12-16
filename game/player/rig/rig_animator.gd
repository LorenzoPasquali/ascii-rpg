class_name RigAnimator
extends Node
## Anima o boneco por conta, sem arquivos de animação. A passada (`Gait`)
## anda com a distância e as pernas são dobradas até o pé, que assim fica
## parado no chão enquanto pisa. O resto segue a velocidade e o estado.

## Acima deste giro entre olhar e andar, ele anda de costas.
## O poder é mostrado como um golpe: aviso, golpe e volta.
const POWER_AS_ATTACK := {Fighter.State.POWER_WINDUP: Fighter.State.WINDUP, Fighter.State.POWER_ACTIVE: Fighter.State.ACTIVE, Fighter.State.POWER_RECOVER: Fighter.State.RECOVER}
const MAX_LEG_TWIST := deg_to_rad(100.0)
const SMOOTH_PER_S := 12.0
## Panos demoram mais para acompanhar o corpo.
const CLOTH_PER_S := 7.0
const RUN_MPS := Gait.RUN_MPS
const WALK_LEAN := deg_to_rad(8.0)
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
## Da dobradiça à ponteira. A perna de pau apoia sem tornozelo: daí o mancar.
const PEG_SHIN_M := 0.435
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
## Andando de lado, o tronco gira para o rumo em vez de tombar para ele.
const SIDE_LEAN := 0.4
## Quanto o corpo deita na curva, por rad/s de giro correndo.
const BANK := 0.03
## Quanto a mão da espada atrasa quando ele gira, por rad/s.
const SWORD_LAG := 0.045
## Ritmo de erguer e baixar a guarda.
const GUARD_PER_S := 20.0
const CHARGE_FADE_S := 0.16
const SWING_FADE_S := 0.05
const KNOCK_LEAN := deg_to_rad(38.0)
## Do pulso ao meio do cabo, em cada mão (a do demônio é maior).
const GRIP_M: Array[float] = [0.104, 0.085]
## Da palma aberta ao pulso.
const PALM_M := 0.085
## O pulso não dobra além disto, medido entre o antebraço e a arma.
const WRIST_MIN := deg_to_rad(38.0)
const WRIST_MAX := deg_to_rad(138.0)
## Quanto o pulso ergue a lâmina acima do antebraço.
const WRIST_IDLE := deg_to_rad(56.0)
const WRIST_WALK := deg_to_rad(55.0)
const WRIST_RUN := deg_to_rad(50.0)
## Desse ângulo, a mão dobra uma parte; o resto é o cabo na diagonal da palma.
const HAND_SHARE := 0.6
const HAND_MAX := deg_to_rad(32.0)
const UPPER_ARM_M := 0.28
const WRIST := Vector3(0, -0.235, 0.01)
## Ajoelhado no joelho bom, com a perna de pau esticada à frente.
const KNEEL_HIP_M := 0.56
const RISE_S := 0.5
## Jogado longe: altura do voo, e do meio do corpo deitado.
const FLY_HIGH_M := 0.75
const LYING_M := 0.25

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
## A pose que aparecia quando a carga ou o corte começou: a nova entra por
## cima dela aos poucos, em vez de saltar.
var _fade_pose := {}
var _fade_weight := 0.0
var _fade_time := 0.0
var _fight_state := Fighter.State.FREE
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
	var thrown := fighter.thrown_s() if fighter != null else -1.0
	var flying := thrown >= 0.0 and thrown < Fighter.FLY_S * 0.55
	if thrown >= 0.0:
		# Voando ou no chão, as pernas não andam.
		move = Vector3.ZERO
		speed = 0.0
		local = Vector3.ZERO
	var rolling := motor.state == PlayerMotor.State.DODGE

	_pace = lerpf(_pace, speed, k)
	if not airborne and not rolling:
		phase = wrapf(phase + speed * delta / Gait.stride_m(_pace) * (-1.0 if is_backward(facing, move) else 1.0), 0.0, 1.0)
	_going = lerpf(_going, clampf(speed / 1.5, 0.0, 1.0), k)
	_run = clampf((_pace - Gait.WALK_MPS) / (Gait.RUN_MPS - Gait.WALK_MPS), 0.0, 1.0)
	_air = lerpf(_air, 1.0 if airborne or flying else 0.0, k)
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
	_fade_time += delta
	if fighter.state != _fight_state:
		_fight_state = fighter.state
		_fade_pose = _poses[fighter.hand]
		_fade_weight = _weights[fighter.hand]
		_fade_time = 0.0
	var attacking := fighter.state in [Fighter.State.WINDUP, Fighter.State.CHARGE, Fighter.State.ACTIVE, Fighter.State.RECOVER]
	for side in 2:
		var mirrored := side == Fighter.Hand.LEFT
		if side == fighter.hand and fighter.state in POWER_AS_ATTACK:
			var power := AttackPoses.at(fighter.power.pose, POWER_AS_ATTACK[fighter.state], fighter.progress, 0.0)
			_weights[side] = power[&"weight"]
			_poses[side] = AttackPoses.mirrored(power) if mirrored else power
		elif side == fighter.hand and attacking:
			var pose := AttackPoses.at(fighter.attack.pose, fighter.state, fighter.progress, fighter.charge)
			if fighter.state == Fighter.State.WINDUP and fighter.raising > 0.0:
				var heavy := AttackPoses.at(fighter.weapon(side).heavy.pose, Fighter.State.WINDUP, fighter.progress, 0.0)
				pose = AttackPoses.mixed(pose, heavy, smoothstep(0.0, 0.85, fighter.raising))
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
			if fighter.state in [Fighter.State.CHARGE, Fighter.State.ACTIVE]:
				var fade := smoothstep(0.0, CHARGE_FADE_S if fighter.state == Fighter.State.CHARGE else SWING_FADE_S, _fade_time)
				if fade < 1.0:
					pose = AttackPoses.mixed(_fade_pose, pose, fade)
					_weights[side] = lerpf(_fade_weight, 1.0, fade)
			_poses[side] = pose
		elif side == fighter.hand and fighter.state == Fighter.State.BLOCK:
			_weights[side] = lerpf(_weights[side], 1.0, 1.0 - exp(-GUARD_PER_S * delta))
			var guard := AttackPoses.guard()
			_poses[side] = AttackPoses.mixed(_poses[side], AttackPoses.mirrored(guard) if mirrored else guard, _weights[side])
		elif side == fighter.hand and fighter.state == Fighter.State.SWAP:
			var turn := AttackPoses.sheathe(fighter.progress)
			_weights[side] = turn[&"weight"]
			_poses[side] = AttackPoses.mirrored(turn) if mirrored else turn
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
	var rise := _rising()
	if rise > 0.0:
		# Levanta passando pelo joelho.
		_kneel = maxf(_kneel, smoothstep(0.22, 0.5, rise) * (1.0 - smoothstep(0.6, 1.0, rise)))


func _on_attack_started() -> void:
	_from_pose = _poses[fighter.hand]
	_from_weight = _weights[fighter.hand]


func _on_blocked(_hit: Hit) -> void:
	_squat_speed += 1.6
	_knock.y -= 0.22


func _fall_down() -> float:
	return fighter.progress if fighter != null and fighter.state == Fighter.State.DEAD else 0.0


## 0 a 1: quanto já se levantou depois de ser jogado longe.
func _rising() -> float:
	var thrown := fighter.thrown_s() if fighter != null else -1.0
	return clampf((thrown - Fighter.FLY_S - Fighter.LIE_S) / Fighter.GET_UP_S, 0.0, 1.0)


## 0 a 1: quanto o corpo está mole, sem segurar os braços.
func _limp() -> float:
	if fighter != null and fighter.thrown_s() >= 0.0:
		return smoothstep(0.1, 0.4, fighter.thrown_s()) * (1.0 - smoothstep(0.0, 0.4, _rising()))
	return smoothstep(0.1, 0.5, _fall_down())


func _lying() -> float:
	return _limp() if fighter != null and fighter.thrown_s() >= 0.0 else 0.0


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
	# Meio do apoio da perna de pau. Andando, o corpo passa por cima da perna;
	# no trote e na corrida ele afunda nela e voa entre um passo e outro. Na
	# madeira, que não amortece, afunda menos.
	var peg := phase - 0.5 - Gait.duty(_pace) * 0.5
	var bound := smoothstep(1.5, RUN_MPS, _pace)
	var bob := lerpf(0.018, -0.048, bound) * cos(peg * 2.0 * TAU) + lerpf(0.01, 0.016, bound) * cos(peg * TAU)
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
	var bank := clampf(_turn * BANK * _pace / RUN_MPS, -0.12, 0.12)
	torso.position = Vector3(-0.03 * sway, height + breath * 0.005, 0.0)
	torso.rotation = Vector3(
		_lean.y + jolt.y + maxf(_squat, 0.0) * 1.9 + breath * 0.014 + 0.04 + deg_to_rad(52.0) * _tuck
			+ absf(swing) * 0.05 * _run - 0.1 * _air * (1.0 - _fall_pose) + 0.16 * _fall_pose,
		swing * lerpf(0.16, 0.3, _run) + _hip_yaw * 0.35 - 0.1 * (1.0 - _going),
		-(_lean.x + jolt.x) * SIDE_LEAN - bank - 0.04 * sway)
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


## Quanto o golpe ou a guarda abre as pernas, em metros.
func _stance() -> float:
	var open := 0.0
	for side in 2:
		open = maxf(open, _poses[side][&"stance"] * _weights[side])
	return open * (1.0 - _air) * (1.0 - _tuck) * (1.0 - _kneel)


## O pé sai do chão no passo do corte.
func _step_lift() -> float:
	if fighter == null or fighter.state != Fighter.State.ACTIVE:
		return 0.0
	return sin(PI * fighter.progress) * 0.35 * _stance()


func _pose_good_leg() -> void:
	var step := Gait.step(phase, _pace)
	var ball := Vector3(0.13, 0.0, 0.17).lerp(Vector3(lerpf(0.1, 0.05, _run), step.y, step.z), _going)
	var pitch := step.x * _going
	# No ar o joelho sobe; caindo, a perna procura o chão.
	ball = ball.lerp(Vector3(0.12, lerpf(0.42, 0.1, _fall_pose), lerpf(0.36, 0.26, _fall_pose)), _air)
	pitch = lerpf(pitch, lerpf(0.6, 0.25, _fall_pose), _air)
	ball = ball.lerp(Vector3(0.1, 0.46, 0.42), _tuck)
	pitch = lerpf(pitch, 0.5, _tuck)
	# Mole, a perna fica esticada.
	ball = ball.lerp(Vector3(0.15, -0.02, 0.04), _lying())
	pitch = lerpf(pitch, 0.7, _lying())
	ball = ball.lerp(Vector3(0.14, 0.02, -0.44), _kneel)
	pitch = lerpf(pitch, 1.15, _kneel)
	ball += Vector3(0.02, _step_lift(), _stance())
	var ankle := ball + Vector3(0.0, ANKLE_M, -BALL_M).rotated(Vector3.RIGHT, pitch)
	var angles := _bend_leg(&"leg_left", _to_hip(ankle, HIP_SIDE_M), SHIN_M)
	var foot := _child(&"leg_left", ^"Shin/Foot")
	if foot != null:
		foot.rotation.x = clampf(pitch + angles.x - angles.y, -0.6, 0.9)


## A perna de pau tem uma dobradiça solta: firme quando apoia, dobra quando
## passa no ar. Sem pé nem tornozelo, ela não empurra o chão.
func _pose_peg_leg() -> void:
	var step := Gait.step(fposmod(phase + 0.5, 1.0), _pace)
	var tip := Vector3(-0.15, 0.0, -0.1).lerp(Vector3(lerpf(-0.11, -0.07, _run), step.y * 0.85, step.z - 0.05), _going)
	tip = tip.lerp(Vector3(-0.17, lerpf(0.2, 0.06, _fall_pose), lerpf(-0.36, -0.2, _fall_pose)), _air)
	tip = tip.lerp(Vector3(-0.14, 0.42, 0.4), _tuck)
	tip = tip.lerp(Vector3(-0.2, 0.04, 0.02), _lying())
	tip = tip.lerp(Vector3(-0.22, 0.02, 0.66), _kneel)
	tip.z -= _stance() * 0.8
	_bend_leg(&"leg_right", _to_hip(tip, -HIP_SIDE_M), PEG_SHIN_M)


## Dobra coxa e canela até `reach`, a partir do quadril.
func _bend_leg(slot: StringName, reach: Vector3, shin_m: float) -> Vector2:
	var open := atan2(reach.x, -reach.y)
	var angles := Gait.bend(Vector2(reach.z, -Vector2(reach.x, reach.y).length()), THIGH_M, shin_m)
	rig.joint(slot).basis = Basis(Vector3.BACK, open) * Basis(Vector3.RIGHT, -angles.x)
	var shin := _child(slot, ^"Shin")
	if shin != null:
		shin.rotation.x = angles.y
	return angles


## Cada mão tem um alvo, medido do quadril no espaço do tronco; o ombro e o
## cotovelo se dobram para chegar lá.
func _pose_arms() -> void:
	var swing := _swing()
	var breath := sin(_time * TAU * 0.25 + 0.6) * 0.008
	var left := fighter.weapon(Fighter.Hand.LEFT) if fighter != null else null
	if left == null or left.part == null:
		_pose_free_arm(swing, breath)
	elif left.blocks:
		_pose_shield_arm(swing, breath)
	else:
		_pose_sword_arm(Fighter.Hand.LEFT, -swing, breath)
	_pose_sword_arm(Fighter.Hand.RIGHT, swing, breath)


## Sem nada na mão, o braço bombeia do ombro e do cotovelo.
func _pose_free_arm(swing: float, breath: float) -> void:
	var back := 0.5 + swing * 0.5
	# No golpe da outra mão ele equilibra: avança na armada e recua no corte.
	var strike := _weights[Fighter.Hand.RIGHT]
	back = lerpf(back, clampf(0.5 + _poses[Fighter.Hand.RIGHT][&"torso"].y * 0.8, 0.0, 1.0), strike)
	var walk := Vector3(0.24, 0.1, 0.3).lerp(Vector3(0.37, 0.0, -0.1), back)
	var run := Vector3(0.14, 0.34, 0.34).lerp(Vector3(0.32, 0.11, 0.0), back)
	var hand := Vector3(0.36, -0.04 + breath, 0.13).lerp(walk.lerp(run, maxf(_run, strike)), maxf(_going, strike))
	hand = hand.lerp(Vector3(lerpf(0.5, 0.66, _fall_pose), lerpf(0.4, 0.62, _fall_pose), 0.16), _air)
	hand = hand.lerp(Vector3(0.16, 0.16, 0.34), _tuck)
	# Ajoelhado, estende a mão (ou o que sobrou dela) para o calor.
	hand = hand.lerp(Vector3(0.22, 0.26 + breath, 0.46), _kneel)
	_reach(Fighter.Hand.LEFT, hand, Vector3(0.3, -0.3, -1.0))
	_hold(Fighter.Hand.LEFT, Vector3.BACK)


## Cotovelo dobrado junto das costelas e antebraço quase deitado. A lâmina sai
## do antebraço, só erguida pelo pulso: quando o braço balança, ela vai junto.
func _pose_sword_arm(side: Fighter.Hand, swing: float, breath: float) -> void:
	var out := 1.0 if side == Fighter.Hand.LEFT else -1.0
	# O braço armado balança menos que o livre, por causa do peso.
	var hand := Vector3(0.29, 0.07 + breath, 0.23)
	hand = hand.lerp(Vector3(0.3, 0.09, 0.18) + Vector3(-0.01, 0.02, 0.07) * swing, _going)
	hand = hand.lerp(Vector3(0.28, 0.25, 0.16) + Vector3(-0.01, 0.02, 0.08) * swing, _run)
	# Atrás do escudo erguido, a espada espera recolhida e aberta para fora.
	var other := fighter.weapon(1 - side) if fighter != null else null
	var behind := _weights[1 - side] if other != null and other.blocks else 0.0
	hand = hand.lerp(Vector3(0.37, 0.2, 0.04), behind)
	hand = hand.lerp(Vector3(lerpf(0.46, 0.58, _fall_pose), lerpf(0.3, 0.46, _fall_pose), 0.2), _air)
	hand = hand.lerp(Vector3(0.26, 0.1, 0.3), _tuck)
	hand = hand.lerp(Vector3(0.36, 0.06 + breath, 0.26), _kneel)
	_reach(side, Vector3(hand.x * out, hand.y, hand.z), Vector3(0.3 * out, -0.5, -0.9))

	var arm := &"arm_left" if side == Fighter.Hand.LEFT else &"arm_right"
	var elbow := rig.joint(&"hand_left" if side == Fighter.Hand.LEFT else &"hand_right").get_parent() as Node3D
	var forearm := torso.basis * rig.joint(arm).basis * elbow.basis * Vector3.DOWN
	var cock := lerpf(lerpf(WRIST_IDLE, WRIST_WALK, _going), WRIST_RUN, _run)
	var blade := forearm.rotated(Vector3.RIGHT, -cock)
	# Parado, a ponta fecha um pouco para a frente do corpo.
	blade = blade.rotated(Vector3.UP, -0.16 * out * (1.0 - _going))
	blade = blade.rotated(Vector3.UP, 0.45 * out * behind)
	# Em movimento, o pulso desconta o giro dos ombros: a ponta segue o rumo.
	blade.x *= 1.0 - 0.8 * _going
	blade = blade.lerp(Vector3(0.0, 0.72, 0.69), 0.33 * _going)
	blade = blade.lerp(Vector3(0.75 * out, 0.35, 0.5), _air)
	blade = blade.lerp(Vector3(0.9 * out, 0.1, -0.3), _tuck)
	blade = blade.lerp(Vector3(0.8 * out, -0.28, 0.5), _kneel)
	# A arma pesa: ao girar o corpo, ela chega um pouco depois.
	_hold(side, blade.normalized().rotated(Vector3.UP, -clampf(_turn * SWORD_LAG, -0.35, 0.35)))


## O escudo vai preso no antebraço, na frente do lado esquerdo do corpo.
func _pose_shield_arm(swing: float, breath: float) -> void:
	var hand := Vector3(0.17, 0.17 + breath, 0.34).lerp(Vector3(0.2, 0.2, 0.33) + Vector3(0.0, 0.015, -0.04) * swing, _going)
	var front := Vector3(0.75, 0.1, 0.65)
	hand = hand.lerp(Vector3(0.3, 0.34, 0.22), _air)
	hand = hand.lerp(Vector3(0.1, 0.2, 0.32), _tuck)
	hand = hand.lerp(Vector3(0.3, 0.1 + breath, 0.36), _kneel)
	_reach(Fighter.Hand.LEFT, hand, Vector3(0.9, -0.6, -0.5))
	_hold(Fighter.Hand.LEFT, front.normalized())


## Dobra o braço até o pulso chegar em `hand`, com o cotovelo para `pole`.
## Os golpes e a guarda entram por cima, conforme o peso deles.
func _reach(side: Fighter.Hand, hand: Vector3, pole: Vector3) -> void:
	var arm := &"arm_left" if side == Fighter.Hand.LEFT else &"arm_right"
	var base := _solve_arm(arm, hand, pole)
	var pose := _poses[side]
	var weight := _weights[side]
	var turn: Quaternion = base[0]
	var elbow: float = base[1]
	var posed := Quaternion.from_euler(pose[&"shoulder"])
	var bent: float = pose[&"elbow"]
	if pose.has(&"hand"):
		var aimed := _solve_arm(arm, pose[&"hand"], pose[&"pole"])
		posed = posed.slerp(aimed[0], pose[&"reach"])
		bent = lerpf(bent, aimed[1], pose[&"reach"])
	turn = turn.slerp(posed, weight)
	elbow = lerpf(elbow, bent, weight)
	_set_arm(arm, turn, elbow, side)


## Devolve [giro do ombro, dobra do cotovelo].
func _solve_arm(arm: StringName, hand: Vector3, pole: Vector3) -> Array:
	var upper := UPPER_ARM_M
	var forearm := _child(arm, ^"Forearm")
	if forearm != null:
		upper = -forearm.position.y
	var lower := -_wrist(arm).y
	var to := hand - rig.joint(arm).position
	var far := clampf(to.length(), absf(upper - lower) + 0.08, (upper + lower) * 0.985)
	var way := to.normalized()
	var bent := acos(clampf((upper * upper + far * far - lower * lower) / (2.0 * upper * far), -1.0, 1.0))
	var down := way * cos(bent) + (pole - way * pole.dot(way)).normalized() * sin(bent)
	var fore := (way * far - down * upper) / lower
	var front := (fore - down * fore.dot(down)).normalized()
	return [Basis((-down).cross(front), -down, front).get_rotation_quaternion(), -down.angle_to(fore)]


func _wrist(arm: StringName) -> Vector3:
	var mark := _child(arm, ^"Forearm/Wrist")
	return mark.position if mark != null else WRIST


## Fecha a mão no que ela segura. `aim`, no espaço do corpo: para onde a
## lâmina aponta ou, num escudo, para onde a frente dele olha. O antebraço
## manda no resto: o cabo fica sempre atravessado na palma.
func _hold(side: Fighter.Hand, aim: Vector3) -> void:
	var left := side == Fighter.Hand.LEFT
	var arm := &"arm_left" if left else &"arm_right"
	var hand := rig.joint(&"hand_left" if left else &"hand_right")
	var elbow := hand.get_parent() as Node3D
	var wrist := _wrist(arm)
	var palm := Basis.IDENTITY
	var holds := rig.get_part(&"hand_left" if left else &"hand_right") != null
	if holds:
		var pose: Vector2 = _poses[side][&"blade"]
		aim = aim.slerp(Basis.from_euler(Vector3(pose.x, pose.y, 0.0)).z, _weights[side])
		var holder := torso.basis * rig.joint(arm).basis * elbow.basis
		var weapon := fighter.weapon(side) if fighter != null else null
		var shield := weapon != null and weapon.blocks and fighter.state != Fighter.State.USE
		if not shield:
			# Morto, a arma deita no chão ao lado do corpo.
			aim = aim.slerp(Vector3(aim.x, -4.0, aim.z).normalized(), _limp())
		hand.basis = holder.inverse() * (_strapped(holder * Vector3.DOWN, aim) if shield else gripped(holder * Vector3.DOWN, aim))
		palm = hand.basis if shield else _palm(hand.basis)
		hand.position = wrist + palm * Vector3(GRIP_M[side], 0.0, 0.0)
	else:
		hand.basis = Basis.IDENTITY
		palm = hand.basis
		hand.position = wrist + Vector3.DOWN * PALM_M
	_show_hand(arm, ^"Fist", elbow, Transform3D(palm, hand.position), holds or _child(arm, ^"Open") == null)
	_show_hand(arm, ^"Open", elbow, Transform3D(palm, hand.position), not holds)


func _show_hand(arm: StringName, path: NodePath, elbow: Node3D, hand: Transform3D, on: bool) -> void:
	var mesh := _child(arm, path)
	if mesh != null:
		mesh.visible = on
		mesh.transform = elbow.transform * hand


## Eixos da mão com um cabo: Z sai pelo polegar, X segue o antebraço. Um
## ângulo que quebraria o pulso vira o mais próximo que ele aguenta.
static func gripped(forearm: Vector3, blade: Vector3) -> Basis:
	var across := blade - forearm * blade.dot(forearm)
	if across.length() < 0.02:
		across = Vector3.UP - forearm * forearm.y
	var angle := clampf(forearm.angle_to(blade), WRIST_MIN, WRIST_MAX)
	var z := forearm * cos(angle) + across.normalized() * sin(angle)
	var x := (forearm - z * forearm.dot(z)).normalized()
	return Basis(x, z.cross(x), z)


## A mão em volta do cabo, no espaço do antebraço (que aponta para -Y): dobra
## menos que a arma, porque o cabo se deita na diagonal da palma.
static func _palm(grip: Basis) -> Basis:
	var bend := PI * 0.5 - Vector3.DOWN.angle_to(grip.z)
	return Basis(grip.y, bend - clampf(bend * HAND_SHARE, -HAND_MAX, HAND_MAX)) * grip


## O escudo não gira no pulso: só em volta do antebraço.
static func _strapped(forearm: Vector3, front: Vector3) -> Basis:
	var y := (front - forearm * front.dot(forearm)).normalized()
	return Basis(forearm, y, forearm.cross(y))


## Ombro e cotovelo; a junta da mão acompanha o antebraço da parte.
func _set_arm(arm: StringName, turn: Quaternion, elbow: float, side: Fighter.Hand) -> void:
	# Golpeado, os braços abrem; morto, caem moles.
	var limp := _limp()
	var out := 1.0 if side == Fighter.Hand.LEFT else -1.0
	turn = turn.slerp(Quaternion(Vector3.BACK, 0.9 * out), limp)
	rig.joint(arm).quaternion = Quaternion(Vector3.BACK, _knock.length() * 1.1 * out) * turn
	var joint := rig.joint(&"hand_left" if side == Fighter.Hand.LEFT else &"hand_right").get_parent() as Node3D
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
	if tails != null and cloak != null:
		tails.drape(cloak, 0.1 * strength, strength + 0.1, delta)


## Cambalhota inteira na direção da esquiva, girando pelo meio do corpo.
func _pose_roll(motor: PlayerMotor) -> void:
	if motor.state != PlayerMotor.State.DODGE:
		body.transform = _thrown() if fighter != null and fighter.thrown_s() >= 0.0 else _fallen()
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


## Jogado longe: sai do chão deitando no ar, bate, quica e fica; depois o
## tronco sobe enquanto ele se apoia no joelho.
func _thrown() -> Transform3D:
	var t := fighter.thrown_s()
	var way := fighter.direction.rotated(Vector3.UP, -rig.rotation.y)
	var air := clampf(t / Fighter.FLY_S, 0.0, 1.0)
	var bounce := clampf((t - Fighter.FLY_S) / 0.2, 0.0, 1.0)
	var down := smoothstep(0.0, 0.75, air) * (1.0 - smoothstep(0.0, 0.5, _rising()))
	var angle := 1.5 * down + 0.12 * sin(PI * bounce)
	var up := LYING_M * down + FLY_HIGH_M * 4.0 * air * (1.0 - air) + 0.09 * sin(PI * bounce)
	return Transform3D(Basis(Vector3.UP.cross(way).normalized(), angle), Vector3.UP * up)


func _child(slot: StringName, path: NodePath) -> Node3D:
	var part := rig.get_part(slot)
	return part.get_node_or_null(path) if part != null else null
