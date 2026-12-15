class_name AttackPoses
extends RefCounted
## As poses dos golpes, em números, para a mão direita. A esquerda usa as
## mesmas, espelhadas (`mirrored`).
##
## Cada golpe tem duas poses: armada (fim do preparo) e passada (fim do
## corte). O resto é o caminho entre elas. Eixos: torso e ombro em graus
## (x: à frente é + no torso e - no ombro; y: + gira para a esquerda; z),
## blade = (para baixo, para a esquerda), crouch em metros.

const POSES := {
	&"slash_in": [
		{torso = Vector3(6, -46, -4), shoulder = Vector3(-62, -62, -12), elbow = -50.0, blade = Vector2(-8, -140), crouch = 0.04},
		{torso = Vector3(16, 40, 4), shoulder = Vector3(-70, 42, 0), elbow = -18.0, blade = Vector2(16, 104), crouch = 0.1}],
	&"slash_out": [
		{torso = Vector3(8, 42, 4), shoulder = Vector3(-74, 52, 0), elbow = -62.0, blade = Vector2(-4, 132), crouch = 0.06},
		{torso = Vector3(14, -42, -4), shoulder = Vector3(-64, -60, -10), elbow = -14.0, blade = Vector2(14, -108), crouch = 0.1}],
	&"overhead": [
		{torso = Vector3(-14, -22, -4), shoulder = Vector3(-150, -14, -10), elbow = -62.0, blade = Vector2(-128, -10), crouch = 0.02},
		{torso = Vector3(32, 12, 2), shoulder = Vector3(-92, 4, 0), elbow = -8.0, blade = Vector2(22, 4), crouch = 0.17}],
	&"claw_in": [
		{torso = Vector3(10, -40, -6), shoulder = Vector3(-70, -72, -10), elbow = -78.0, blade = Vector2(20, -60), crouch = 0.08},
		{torso = Vector3(20, 38, 4), shoulder = Vector3(-84, 40, 0), elbow = -16.0, blade = Vector2(20, 30), crouch = 0.12}],
	&"claw_out": [
		{torso = Vector3(12, 40, 6), shoulder = Vector3(-80, 48, 0), elbow = -80.0, blade = Vector2(20, 40), crouch = 0.1},
		{torso = Vector3(18, -38, -4), shoulder = Vector3(-72, -58, -8), elbow = -14.0, blade = Vector2(20, -50), crouch = 0.12}],
	&"claw_lunge": [
		{torso = Vector3(20, -50, -6), shoulder = Vector3(34, -30, -16), elbow = -118.0, blade = Vector2(20, -40), crouch = 0.17},
		{torso = Vector3(34, 36, 2), shoulder = Vector3(-96, 6, 0), elbow = -6.0, blade = Vector2(10, 10), crouch = 0.16}],
}
## Beber: o frasco sobe até a boca e vira.
const DRINK := {torso = Vector3(-9, 6, 0), shoulder = Vector3(-51, 78, -65), elbow = -87.0, blade = Vector2(-110, 0), crouch = 0.02}
## Onde o pulso para, com o gargalo na boca.
const DRINK_HAND := Vector3(-0.04, 0.63, 0.24)
const DRINK_TILT := -78.0
const KEYS := [&"torso", &"shoulder", &"elbow", &"blade", &"crouch"]
## Quanto a carga torce além da pose armada.
const CHARGE_EXTRA := 0.14
const OVERSHOOT := 0.07
## O golpe sobe pelo corpo: tronco, depois ombro, cotovelo e lâmina.
const DELAY := {&"torso": 0.0, &"crouch": 0.0, &"shoulder": 0.1, &"blade": 0.12, &"elbow": 0.2}


## Devolve a pose do momento, já em radianos, com `weight`: quanto ela vale
## sobre a pose de andar (0 a 1).
static func at(pose: StringName, state: Fighter.State, progress: float, charge: float) -> Dictionary:
	var wound: Dictionary = POSES[pose][0]
	var through: Dictionary = POSES[pose][1]
	var along := 0.0
	var weight := 1.0
	match state:
		Fighter.State.WINDUP:
			# Arranca depressa e assenta armado.
			weight = 1.0 - pow(1.0 - progress, 2.5)
		Fighter.State.CHARGE:
			along = -CHARGE_EXTRA * charge
		Fighter.State.ACTIVE:
			along = 1.0
		Fighter.State.RECOVER:
			# Passa um pouco do ponto e volta à guarda.
			along = 1.0 + OVERSHOOT * sin(PI * minf(progress * 2.5, 1.0))
			weight = 1.0 - smoothstep(0.5, 1.0, progress)
	var result := {&"weight": weight}
	for key: StringName in KEYS:
		var part := along
		if state == Fighter.State.ACTIVE:
			part = lerpf(-CHARGE_EXTRA * charge, 1.0, smoothstep(DELAY[key], 0.8 + DELAY[key], progress))
		var value: Variant = wound[key] + (through[key] - wound[key]) * part
		result[key] = value if key == &"crouch" else value * (PI / 180.0)
	return result


## Guarda do escudo: o antebraço atravessa na frente do peito, com o escudo
## preso nele. `hand` é onde o pulso vai, a partir do quadril; `blade`, para
## onde a frente do escudo olha.
static func guard() -> Dictionary:
	return {&"weight": 1.0, &"torso": Vector3(0.16, -0.22, 0.0), &"shoulder": Vector3.ZERO,
		&"elbow": 0.0, &"blade": Vector2(-0.06, 0.1), &"crouch": 0.07, &"hand": Vector3(0.0, 0.36, 0.28)}


static func mixed(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var result := to.duplicate()
	for key: StringName in KEYS:
		result[key] = from[key] + (to[key] - from[key]) * weight
	return result


## A mesma pose para a mão esquerda.
static func mirrored(pose: Dictionary) -> Dictionary:
	var other := pose.duplicate()
	for key: StringName in [&"torso", &"shoulder"]:
		other[key] = Vector3(pose[key].x, -pose[key].y, -pose[key].z)
	if other.has(&"hand"):
		other[&"hand"] = Vector3(-pose[&"hand"].x, pose[&"hand"].y, pose[&"hand"].z)
	other[&"blade"] = Vector2(pose[&"blade"].x, -pose[&"blade"].y)
	return other


## Pose do gole, com `weight` e `sip`: quanto a cabeça já virou para trás.
static func drink(progress: float) -> Dictionary:
	var sip := smoothstep(0.28, 0.5, progress) * (1.0 - smoothstep(0.72, 0.86, progress))
	return {
		&"torso": DRINK.torso * PI / 180.0,
		&"shoulder": DRINK.shoulder * PI / 180.0,
		&"elbow": deg_to_rad(DRINK.elbow),
		&"blade": Vector2(deg_to_rad(DRINK.blade.x + DRINK_TILT * sip), 0.0),
		&"crouch": DRINK.crouch,
		&"hand": DRINK_HAND,
		&"weight": smoothstep(0.0, 0.32, progress) * (1.0 - smoothstep(0.74, 1.0, progress)),
		&"sip": sip,
	}
