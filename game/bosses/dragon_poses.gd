class_name DragonPoses
extends RefCounted
## Poses dos golpes do dragão: o aviso e o fim de cada um. Ângulos em graus,
## metros no corpo dele. O pescoço e a cabeça são medidos contra o chão, não
## contra o osso anterior: assim a boca aponta para onde se quer.
##
## drop: quanto o peito baixa; push: avança e vai para o lado; pitch, roll e
## yaw: tronco; neck: inclinação na base, no meio e no topo; look: para que
## lado o pescoço vira; head e jaw: cabeça e boca aberta; left e right: a pata
## da frente, a partir de onde pisa; tail: curva por elo; tail_up: altura da
## ponta; spread e raise: asa aberta (0 a 1) e erguida.

const REST := {
	drop = 0.0, push = Vector2.ZERO, pitch = 0.0, roll = 0.0, yaw = 0.0,
	neck = Vector3(52, 34, 4), look = 0.0, head = -14.0, jaw = 4.0,
	left = Vector3.ZERO, right = Vector3.ZERO,
	tail = 0.0, tail_up = 0.0, spread = 0.0, raise = 0.0}

const POSES := {
	&"claw": [
		{drop = 0.02, push = Vector2(0.18, -0.25), pitch = -9.0, roll = 9.0, yaw = -16.0, neck = Vector3(64, 46, 6), look = 14.0, head = -22.0, jaw = 16.0,
		right = Vector3(-0.55, 1.45, 0.25), spread = 0.3, raise = 8.0, tail = 5.0},
		{drop = 0.3, push = Vector2(-0.1, 0.55), pitch = 9.0, roll = -8.0, yaw = 22.0, neck = Vector3(34, 14, -8), look = -8.0, head = -24.0, jaw = 30.0,
		right = Vector3(1.0, 0.12, 1.45), spread = 0.15, raise = 0.0, tail = -7.0}],
	&"bite": [
		{drop = 0.1, push = Vector2(0, -0.45), pitch = -5.0, neck = Vector3(84, 74, 22), look = 0.0, head = -26.0, jaw = 40.0, spread = 0.35, raise = 14.0, tail = 0.0},
		{drop = 0.42, push = Vector2(0, 0.7), pitch = 12.0, neck = Vector3(6, -8, -20), look = 0.0, head = -16.0, jaw = 2.0, spread = 0.1, raise = -6.0, tail = 0.0}],
	&"fire": [
		{drop = -0.05, push = Vector2(0, -0.4), pitch = -11.0, neck = Vector3(82, 66, 34), look = 0.0, head = 6.0, jaw = 12.0, spread = 0.7, raise = 20.0, tail = 4.0},
		{drop = 0.22, push = Vector2(0, 0.2), pitch = 4.0, neck = Vector3(40, 16, -14), look = 0.0, head = -21.0, jaw = 40.0, spread = 0.45, raise = 6.0, tail = -4.0}],
	&"tail": [
		{drop = 0.34, push = Vector2(-0.12, 0.0), pitch = 4.0, roll = -7.0, yaw = -34.0, neck = Vector3(30, 12, -4), look = -42.0, head = -10.0, jaw = 14.0, tail = 13.0, tail_up = 0.12, spread = 0.2, raise = 4.0},
		{drop = 0.26, push = Vector2(0.0, 0.0), pitch = 0.0, roll = 9.0, yaw = 0.0, neck = Vector3(34, 16, -4), look = 30.0, head = -12.0, jaw = 34.0, tail = -19.0, tail_up = 0.4, spread = 0.55, raise = 10.0}],
	&"roar": [
		{drop = -0.1, push = Vector2(0, -0.2), pitch = -13.0, neck = Vector3(70, 58, 34), look = 0.0, head = 18.0, jaw = 46.0, spread = 1.0, raise = 24.0, tail = 0.0},
		{}],
}

## Parte do aviso em que ele já chegou à pose; o resto é a ameaça.
const ARM_PART := 0.62
## A cabeça demora para subir depois do fogo: é a abertura.
const HOLD := {&"fire": 0.6, &"tail": 0.55}


## Pose misturada com o repouso, em radianos onde é ângulo.
static func at(pose: StringName, state: BossBrain.State, progress: float) -> Dictionary:
	var parts: Array = POSES[pose.trim_suffix("_left")]
	var wound := filled(parts[0])
	var through := filled(parts[1])
	var made: Dictionary
	match state:
		BossBrain.State.WINDUP:
			var arm := smoothstep(0.0, ARM_PART, progress)
			made = blended(REST, wound, arm + 0.06 * smoothstep(ARM_PART, 1.0, progress))
		BossBrain.State.ACTIVE:
			var quick := 0.25 if pose == &"fire" else 0.85
			made = blended(wound, through, smoothstep(0.0, quick, progress))
		_:
			var hold: float = HOLD.get(pose, 0.35)
			made = blended(through, REST, smoothstep(hold, 1.0, progress))
	return mirrored(made) if pose.ends_with("_left") else made


static func blended(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var made := {}
	for key: StringName in REST:
		made[key] = from[key] + (to[key] - from[key]) * weight
	return made


static func mirrored(pose: Dictionary) -> Dictionary:
	var made := pose.duplicate()
	for key: StringName in [&"roll", &"yaw", &"look", &"tail"]:
		made[key] = -pose[key]
	made[&"push"] = Vector2(-pose[&"push"].x, pose[&"push"].y)
	made[&"left"] = pose[&"right"] * Vector3(-1, 1, 1)
	made[&"right"] = pose[&"left"] * Vector3(-1, 1, 1)
	return made


static func filled(part: Dictionary) -> Dictionary:
	var made := REST.duplicate()
	made.merge(part, true)
	return made
