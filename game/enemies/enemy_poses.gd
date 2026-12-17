class_name EnemyPoses
extends RefCounted
## Poses dos golpes dos inimigos, em números: armada (o aviso) e passada
## (fim do golpe). Ângulos em graus. Ombro: - ergue para a frente; y + leva
## para a esquerda. blade = arma no espaço do corpo (para baixo, para a
## esquerda). lift = salto, em metros.

const POSES := {
	&"club_side": [
		{torso = Vector3(6, -52, -4), right = Vector3(-74, -66, -12), right_elbow = -62.0, left = Vector3(-34, 0, 24), left_elbow = -50.0, blade = Vector2(-28, -150), crouch = 0.04, lift = 0.0},
		{torso = Vector3(26, 46, 4), right = Vector3(-84, 46, 0), right_elbow = -10.0, left = Vector3(20, 0, 34), left_elbow = -30.0, blade = Vector2(16, 98), crouch = 0.12, lift = 0.0}],
	&"club_lunge": [
		{torso = Vector3(-16, -24, -4), right = Vector3(-166, -12, -8), right_elbow = -52.0, left = Vector3(-58, 8, 14), left_elbow = -48.0, blade = Vector2(-128, -8), crouch = 0.12, lift = 0.0},
		{torso = Vector3(40, 10, 0), right = Vector3(-104, 4, 0), right_elbow = -6.0, left = Vector3(24, 0, 40), left_elbow = -24.0, blade = Vector2(18, 4), crouch = 0.16, lift = 0.0}],
	&"rake_right": [
		{torso = Vector3(26, -42, -8), right = Vector3(-128, -58, -24), right_elbow = -58.0, left = Vector3(-48, 0, 18), left_elbow = -40.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(64, 34, 6), right = Vector3(-128, 42, 0), right_elbow = -14.0, left = Vector3(-30, 0, 30), left_elbow = -40.0, blade = Vector2.ZERO, crouch = 0.08, lift = 0.0}],
	&"rake_left": [
		{torso = Vector3(30, 42, 8), right = Vector3(-48, 0, -18), right_elbow = -40.0, left = Vector3(-128, 58, 24), left_elbow = -58.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(64, -34, -6), right = Vector3(-30, 0, -30), right_elbow = -40.0, left = Vector3(-128, -42, 0), left_elbow = -14.0, blade = Vector2.ZERO, crouch = 0.08, lift = 0.0}],
	&"pounce": [
		{torso = Vector3(78, 0, 0), right = Vector3(38, -14, -30), right_elbow = -84.0, left = Vector3(38, 14, 30), left_elbow = -84.0, blade = Vector2.ZERO, crouch = 0.24, lift = 0.0},
		{torso = Vector3(58, 0, 0), right = Vector3(-142, 10, -8), right_elbow = -10.0, left = Vector3(-142, -10, 8), left_elbow = -10.0, blade = Vector2.ZERO, crouch = 0.05, lift = 0.5}],
	&"hammer_down": [
		{torso = Vector3(-16, -14, 0), right = Vector3(-154, -16, 0), right_elbow = -40.0, left = Vector3(-142, 34, 0), left_elbow = -50.0, blade = Vector2(-128, -4), crouch = 0.03, lift = 0.0},
		{torso = Vector3(42, 6, 0), right = Vector3(-102, 10, 0), right_elbow = -6.0, left = Vector3(-104, -34, 0), left_elbow = -18.0, blade = Vector2(26, 2), crouch = 0.2, lift = 0.0}],
	&"hammer_sweep": [
		{torso = Vector3(10, -62, -4), right = Vector3(-58, -58, -8), right_elbow = -30.0, left = Vector3(-76, -54, 0), left_elbow = -56.0, blade = Vector2(4, -158), crouch = 0.08, lift = 0.0},
		{torso = Vector3(18, 60, 4), right = Vector3(-70, 44, 0), right_elbow = -10.0, left = Vector3(-56, 34, 10), left_elbow = -46.0, blade = Vector2(10, 128), crouch = 0.12, lift = 0.0}],
	# O cavaleiro do sino: espadão numa mão, corpo ereto, golpes compridos.
	&"knight_in": [
		{torso = Vector3(2, -56, -6), right = Vector3(-76, -70, -14), right_elbow = -52.0, left = Vector3(-30, 0, 26), left_elbow = -44.0, blade = Vector2(-20, -150), crouch = 0.04, lift = 0.0},
		{torso = Vector3(20, 48, 4), right = Vector3(-80, 48, 0), right_elbow = -8.0, left = Vector3(26, 0, 40), left_elbow = -24.0, blade = Vector2(12, 108), crouch = 0.12, lift = 0.0}],
	&"knight_out": [
		{torso = Vector3(6, 50, 6), right = Vector3(-84, 58, 0), right_elbow = -58.0, left = Vector3(10, 0, 30), left_elbow = -40.0, blade = Vector2(-10, 142), crouch = 0.06, lift = 0.0},
		{torso = Vector3(18, -46, -4), right = Vector3(-72, -62, -10), right_elbow = -8.0, left = Vector3(-40, 0, 34), left_elbow = -30.0, blade = Vector2(12, -112), crouch = 0.12, lift = 0.0}],
	&"knight_thrust": [
		{torso = Vector3(8, -48, -4), right = Vector3(24, -20, -22), right_elbow = -104.0, left = Vector3(-74, 14, 10), left_elbow = -20.0, blade = Vector2(-4, 6), crouch = 0.16, lift = 0.0},
		{torso = Vector3(30, 24, 0), right = Vector3(-92, 4, 0), right_elbow = -4.0, left = Vector3(34, 0, 30), left_elbow = -30.0, blade = Vector2(4, 0), crouch = 0.2, lift = 0.0}],
	&"knight_over": [
		{torso = Vector3(-18, -12, 0), right = Vector3(-160, -14, 0), right_elbow = -44.0, left = Vector3(-146, 32, 0), left_elbow = -52.0, blade = Vector2(-140, -4), crouch = 0.0, lift = 0.0},
		{torso = Vector3(46, 8, 0), right = Vector3(-98, 10, 0), right_elbow = -6.0, left = Vector3(-96, -34, 0), left_elbow = -18.0, blade = Vector2(32, 2), crouch = 0.24, lift = 0.0}],
	# Abre os braços e joga o peito: o sino balança para trás, e bate.
	&"knight_toll": [
		{torso = Vector3(-24, 0, 0), right = Vector3(-30, -10, -62), right_elbow = -26.0, left = Vector3(-30, 10, 62), left_elbow = -26.0, blade = Vector2(70, -40), crouch = 0.0, lift = 0.0},
		{torso = Vector3(34, 0, 0), right = Vector3(26, 0, -54), right_elbow = -14.0, left = Vector3(26, 0, 54), left_elbow = -14.0, blade = Vector2(74, -60), crouch = 0.16, lift = 0.0}],
	# O cantor: ergue-se, abre o peito e canta; as mãos compridas arranham.
	&"chant_shout": [
		{torso = Vector3(-22, 0, 0), right = Vector3(-20, -10, -70), right_elbow = -60.0, left = Vector3(-20, 10, 70), left_elbow = -60.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(30, 0, 0), right = Vector3(34, 0, -60), right_elbow = -10.0, left = Vector3(34, 0, 60), left_elbow = -10.0, blade = Vector2.ZERO, crouch = 0.1, lift = 0.0}],
	&"chant_lament": [
		{torso = Vector3(-10, 0, 8), right = Vector3(-70, 50, 0), right_elbow = -110.0, left = Vector3(-70, -50, 0), left_elbow = -110.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(16, 0, -4), right = Vector3(-92, -24, 0), right_elbow = -10.0, left = Vector3(-92, 24, 0), left_elbow = -10.0, blade = Vector2.ZERO, crouch = 0.06, lift = 0.0}],
	&"chant_hush": [
		{torso = Vector3(-16, 0, 0), right = Vector3(-168, 0, -18), right_elbow = -30.0, left = Vector3(-168, 0, 18), left_elbow = -30.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(34, 0, 0), right = Vector3(-50, 0, -26), right_elbow = -8.0, left = Vector3(-50, 0, 26), left_elbow = -8.0, blade = Vector2.ZERO, crouch = 0.22, lift = 0.0}],
	# O demônio do prólogo: tudo sai do braço esquerdo, e o corpo vai atrás.
	&"arm_slam": [
		{torso = Vector3(-14, 22, 8), right = Vector3(-20, 0, -40), right_elbow = -20.0, left = Vector3(-168, 6, 14), left_elbow = -46.0, blade = Vector2.ZERO, crouch = 0.0, lift = 0.0},
		{torso = Vector3(50, -10, -4), right = Vector3(40, 0, -50), right_elbow = -20.0, left = Vector3(-96, -10, 0), left_elbow = -12.0, blade = Vector2.ZERO, crouch = 0.2, lift = 0.0}],
	&"arm_sweep": [
		{torso = Vector3(22, 58, 8), right = Vector3(-50, 0, -30), right_elbow = -20.0, left = Vector3(-70, 78, 26), left_elbow = -34.0, blade = Vector2.ZERO, crouch = 0.12, lift = 0.0},
		{torso = Vector3(34, -52, -6), right = Vector3(34, 0, -46), right_elbow = -20.0, left = Vector3(-66, -46, 0), left_elbow = -16.0, blade = Vector2.ZERO, crouch = 0.22, lift = 0.0}],
	&"arm_rush": [
		{torso = Vector3(44, 34, 6), right = Vector3(-30, 0, -34), right_elbow = -20.0, left = Vector3(34, 10, 30), left_elbow = -70.0, blade = Vector2.ZERO, crouch = 0.3, lift = 0.0},
		{torso = Vector3(40, -26, 0), right = Vector3(40, 0, -50), right_elbow = -20.0, left = Vector3(-84, -14, 0), left_elbow = -10.0, blade = Vector2.ZERO, crouch = 0.16, lift = 0.0}],
}
const KEYS := [&"torso", &"right", &"right_elbow", &"left", &"left_elbow", &"blade", &"crouch", &"lift"]
const METERS := [&"crouch", &"lift"]
## Parte do aviso gasta para armar; no resto ele segura a pose e treme.
const ARM_PART := 0.6
const DELAY := {&"torso": 0.0, &"crouch": 0.0, &"lift": 0.0, &"right": 0.1, &"left": 0.1, &"blade": 0.12, &"right_elbow": 0.2, &"left_elbow": 0.2}


## Pose do momento, em radianos, com `weight` (0 a 1): quanto vale sobre a de andar.
static func at(pose: StringName, state: EnemyBrain.State, progress: float) -> Dictionary:
	var wound: Dictionary = POSES[pose][0]
	var through: Dictionary = POSES[pose][1]
	var weight := 1.0
	if state == EnemyBrain.State.WINDUP:
		weight = smoothstep(0.0, ARM_PART, progress)
	elif state == EnemyBrain.State.RECOVER:
		weight = 1.0 - smoothstep(0.4, 1.0, progress)
	var result := {&"weight": weight}
	for key: StringName in KEYS:
		var along := 0.0
		if state == EnemyBrain.State.ACTIVE:
			along = smoothstep(DELAY[key], 0.8 + DELAY[key], progress)
			if key == &"lift":
				along = sin(PI * progress)
		elif state == EnemyBrain.State.RECOVER:
			along = 1.0 + 0.05 * sin(PI * minf(progress * 2.5, 1.0)) if key != &"lift" else 0.0
		elif state == EnemyBrain.State.WINDUP:
			# Recua mais um pouco antes de soltar.
			along = -0.1 * smoothstep(ARM_PART, 1.0, progress)
			if key == &"lift":
				along = 0.0
		if state == EnemyBrain.State.ACTIVE and key != &"lift":
			along = lerpf(-0.1, 1.0, along)
		var value: Variant = wound[key] + (through[key] - wound[key]) * along
		result[key] = value if key in METERS else value * (PI / 180.0)
	return result


static func mixed(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var result := to.duplicate()
	for key: StringName in KEYS:
		result[key] = from[key] + (to[key] - from[key]) * weight
	return result
