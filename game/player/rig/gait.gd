class_name Gait
extends RefCounted
## A passada em números: onde o pé está em cada momento do ciclo e quanto a
## perna dobra para chegar lá. Só contas, sem cena.

const WALK_MPS := 4.0
const RUN_MPS := 6.5
## Quanto do apoio acontece à frente do quadril.
const AHEAD := 0.47
const TOE_OFF := 0.95
const HEEL_STRIKE := -0.25
## Do meio do pé ao calcanhar: o quanto ele sobe quando a ponta levanta.
const FOOT_M := 0.2


## Metros por ciclo (um passo de cada perna).
static func stride_m(speed: float) -> float:
	if speed <= WALK_MPS:
		return lerpf(0.9, 1.75, speed / WALK_MPS)
	return lerpf(1.75, 2.45, clampf((speed - WALK_MPS) / (RUN_MPS - WALK_MPS), 0.0, 1.0))


## Parte do ciclo em que cada pé fica no chão. Abaixo de 0,5 há um instante
## com os dois no ar: é isso que faz parecer corrida.
static func duty(speed: float) -> float:
	if speed <= WALK_MPS:
		return lerpf(0.62, 0.48, speed / WALK_MPS)
	return lerpf(0.48, 0.34, clampf((speed - WALK_MPS) / (RUN_MPS - WALK_MPS), 0.0, 1.0))


static func lift_m(speed: float) -> float:
	return lerpf(0.08, 0.34, clampf(speed / RUN_MPS, 0.0, 1.0))


## Meio do pé no momento `p` (0 a 1) do ciclo: x = giro (ponta para baixo),
## y = altura, z = à frente do quadril.
static func step(p: float, speed: float) -> Vector3:
	var stride := stride_m(speed)
	var on_ground := duty(speed)
	var front := stride * on_ground * AHEAD
	if p < on_ground:
		var t := p / on_ground
		var strike := HEEL_STRIKE * (1.0 - smoothstep(0.0, 0.18, t))
		return Vector3(strike + TOE_OFF * smoothstep(0.5, 1.0, t), -strike * FOOT_M, front - stride * p)
	var t := (p - on_ground) / (1.0 - on_ground)
	var back := front - stride * on_ground
	# Sai para trás na velocidade do chão e volta a ela antes de pisar.
	var z := cubic_interpolate_hermite(back, front, -stride * (1.0 - on_ground) * 0.6, t)
	var pitch := lerpf(TOE_OFF, HEEL_STRIKE, smoothstep(0.15, 0.95, t))
	return Vector3(pitch, lift_m(speed) * sin(PI * pow(t, 0.8)) - HEEL_STRIKE * FOOT_M * t * t, z)


static func cubic_interpolate_hermite(from: float, to: float, slope: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * from + (t3 - 2.0 * t2 + t) * slope \
			+ (-2.0 * t3 + 3.0 * t2) * to + (t3 - t2) * slope


## Perna de dois ossos até `target` (x = frente, y = altura, a partir do
## quadril). Devolve (ângulo da coxa para a frente, dobra do joelho).
static func bend(target: Vector2, thigh_m: float, shin_m: float) -> Vector2:
	var reach := clampf(target.length(), absf(thigh_m - shin_m) + 0.05, (thigh_m + shin_m) * 0.995)
	var knee := acos(clampf((thigh_m * thigh_m + shin_m * shin_m - reach * reach) / (2.0 * thigh_m * shin_m), -1.0, 1.0))
	var open := acos(clampf((thigh_m * thigh_m + reach * reach - shin_m * shin_m) / (2.0 * thigh_m * reach), -1.0, 1.0))
	return Vector2(atan2(target.x, -target.y) + open, PI - knee)
