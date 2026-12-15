class_name RigAnimator
extends Node
## Anima o boneco por conta, sem arquivos de animação: a passada anda com a
## distância (o pé não escorrega) e o resto segue a velocidade e o estado.

## Metros por passada completa (um passo de cada perna).
const STRIDE_M := 1.7
## Acima deste giro entre olhar e andar, ele anda de costas.
const MAX_LEG_TWIST := deg_to_rad(100.0)
const SMOOTH_PER_S := 12.0
## Panos demoram mais para acompanhar o corpo.
const CLOTH_PER_S := 5.0
const WALK_MPS := 4.0
const RUN_MPS := 6.5
const WALK_SWING := deg_to_rad(28.0)
const RUN_SWING := deg_to_rad(42.0)
const RUN_LEAN := deg_to_rad(14.0)
const AIR_LEGS := deg_to_rad(20.0)
const AIR_ARMS := deg_to_rad(35.0)
const ROLL_CENTER := Vector3(0, 0.6, 0)
const HIP_HEIGHT_M := 0.85
## Mola que amortece a queda: o corpo desce, as pernas dobram e ele volta.
const SQUAT_STIFFNESS := 220.0
const SQUAT_DAMPING := 20.0
const SQUAT_PER_FALL := 0.7
const MAX_FALL_MPS := 10.0
const MAX_SQUAT_M := 0.28
const ROLL_SQUAT := 2.2
const JUMP_STRETCH := 1.6
## Quanto o tronco fica para trás ao arrancar e frear, por m/s de mudança.
const INERTIA_LEAN := deg_to_rad(3.2)
## Quanto a mão da espada atrasa quando ele gira, por rad/s.
const SWORD_LAG := 0.045

@export var rig: PlayerRig
@export var body: Node3D
@export var hips: Node3D
@export var torso: Node3D

## Onde está na passada, de 0 a 1.
var phase := 0.0

var _time := 0.0
var _swing := 0.0
var _air := 0.0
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
var _last_state := PlayerMotor.State.GROUND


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

	if not airborne and not rolling:
		phase = wrapf(phase + speed * delta / STRIDE_M * (-1.0 if is_backward(facing, move) else 1.0), 0.0, 1.0)
	_swing = lerpf(_swing, 0.0 if airborne or rolling else _swing_for(speed), k)
	_air = lerpf(_air, 1.0 if airborne else 0.0, k)
	_tuck = lerpf(_tuck, 1.0 if rolling and motor.dodge_progress < 0.75 else 0.0, 1.0 - exp(-SMOOTH_PER_S * 2.0 * delta))
	_hip_yaw = lerp_angle(_hip_yaw, legs_yaw(facing, move), k)
	_lean = _lean.lerp(Vector2(local.x, local.z) / RUN_MPS * RUN_LEAN * clampf(speed / RUN_MPS, 0.3, 1.0), k)
	_wind = _wind.lerp(Vector2(local.x, local.z), 1.0 - exp(-CLOTH_PER_S * delta))
	_real_move = Vector2(local.x, local.z)
	_slow_move = _slow_move.lerp(_real_move, k)
	_turn = lerpf(_turn, wrapf(rig.rotation.y - _last_yaw, -PI, PI) / delta, k)
	_last_yaw = rig.rotation.y
	_step_squat(motor, delta)

	_pose_legs()
	_pose_torso()
	_pose_arms()
	_pose_cloth(motor.velocity.y if airborne else 0.0)
	_pose_roll(motor)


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


func _swing_for(speed: float) -> float:
	if speed <= WALK_MPS:
		return WALK_SWING * speed / WALK_MPS
	return lerpf(WALK_SWING, RUN_SWING, clampf((speed - WALK_MPS) / (RUN_MPS - WALK_MPS), 0.0, 1.0))


func _pose_legs() -> void:
	var cycle := sin(phase * TAU)
	hips.rotation.y = _hip_yaw
	var left := rig.joint(&"leg_left")
	var right := rig.joint(&"leg_right")
	left.rotation.x = cycle * _swing - AIR_LEGS * _air - deg_to_rad(95.0) * _tuck
	right.rotation.x = -cycle * _swing + AIR_LEGS * _air - deg_to_rad(80.0) * _tuck
	# Abaixado, os pés continuam no chão: a perna boa dobra para a frente e a
	# de pau, que não dobra, escorrega para trás.
	var bend := acos(clampf(1.0 - maxf(_squat, 0.0) / HIP_HEIGHT_M, 0.0, 1.0))
	left.rotation.x -= bend
	right.rotation.x += bend
	# O joelho bom dobra quando a perna vem para a frente; a prótese, nunca.
	var shin := _child(&"leg_left", ^"Shin")
	if shin != null:
		var lift := maxf(-cos(phase * TAU), 0.0)
		shin.rotation.x = deg_to_rad(6.0) + lift * _swing * 1.5 + deg_to_rad(45.0) * _air + deg_to_rad(95.0) * _tuck + bend * 2.0


func _pose_torso() -> void:
	var breath := sin(_time * TAU * 0.25)
	# A perna de pau é dura: o corpo sobe mais quando passa por cima dela.
	var limp := maxf(sin(phase * TAU), 0.0) * 0.6
	var bob := (absf(cos(phase * TAU)) + limp) * _swing * 0.07
	torso.position.y = HIP_HEIGHT_M + bob + breath * 0.006 - _squat
	hips.position.y = HIP_HEIGHT_M + bob * 0.5 - _squat
	var jolt := (_real_move - _slow_move) * INERTIA_LEAN
	torso.rotation = Vector3(
		_lean.y + jolt.y + maxf(_squat, 0.0) * 1.6 + breath * 0.012 + deg_to_rad(40.0) * _tuck,
		sin(phase * TAU) * _swing * 0.22 + _hip_yaw * 0.15,
		-_lean.x - jolt.x + sin(phase * TAU) * _swing * 0.08)
	rig.joint(&"head").rotation = Vector3(-_lean.y * 0.6 + deg_to_rad(25.0) * _tuck, -torso.rotation.y, 0.0)


func _pose_arms() -> void:
	var cycle := sin(phase * TAU)
	var breath := sin(_time * TAU * 0.25 + 0.6) * 0.03
	var left := rig.joint(&"arm_left")
	var right := rig.joint(&"arm_right")
	left.rotation = Vector3(
		-cycle * _swing * 0.65 + breath - AIR_ARMS * _air - deg_to_rad(70.0) * _tuck,
		0.0, deg_to_rad(9.0) + AIR_ARMS * _air)
	# A mão da espada balança menos: a arma pesa.
	right.rotation = Vector3(
		deg_to_rad(-14.0) + cycle * _swing * 0.3 - breath - AIR_ARMS * 0.6 * _air - deg_to_rad(40.0) * _tuck,
		0.0, deg_to_rad(-10.0) - AIR_ARMS * _air)
	rig.joint(&"hand_right").rotation = Vector3(
		deg_to_rad(34.0) + _swing * 0.35 + cycle * _swing * 0.15, deg_to_rad(-12.0) - clampf(_turn * SWORD_LAG, -0.6, 0.6), 0.0)


## Manto e cachecol ficam para trás de quem anda e sobem na queda.
func _pose_cloth(fall: float) -> void:
	var strength := _wind.length() / RUN_MPS
	var flutter := sin(_time * 9.0) * 0.07 * strength + sin(_time * 1.3) * 0.015
	var back := clampf(_wind.y / RUN_MPS, -0.15, 1.2)
	# Ao girar, o pano demora a acompanhar e abre para o lado.
	var side := clampf(_wind.x / RUN_MPS + _turn * 0.06, -1.2, 1.2)
	var lift := clampf(-fall * 0.07, -0.1, 0.6)
	var cloak := _child(&"chest", ^"Cloak")
	if cloak != null:
		cloak.rotation = Vector3(back * 0.42 + flutter + lift, 0.0, -side * 0.22 + flutter * 0.4)
	var scarf := _child(&"chest", ^"Scarf")
	if scarf != null:
		scarf.rotation = Vector3(back * 0.3 + flutter * 1.5 + lift * 0.7, 0.0, -side * 0.18 - flutter)


## Cambalhota inteira na direção da esquiva, girando pelo meio do corpo.
func _pose_roll(motor: PlayerMotor) -> void:
	if motor.state != PlayerMotor.State.DODGE:
		body.transform = Transform3D.IDENTITY
		return
	# Pelo giro do boneco, e não pela mira: ele ainda está virando para ela.
	var direction := motor.dodge_direction.rotated(Vector3.UP, -rig.rotation.y)
	var turn := Basis(Vector3.UP.cross(direction).normalized(), TAU * smoothstep(0.0, 1.0, motor.dodge_progress))
	body.transform = Transform3D(turn, ROLL_CENTER - turn * ROLL_CENTER)


func _child(slot: StringName, path: NodePath) -> Node3D:
	var part := rig.get_part(slot)
	return part.get_node_or_null(path) if part != null else null
