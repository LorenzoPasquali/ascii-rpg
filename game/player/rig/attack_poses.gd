class_name AttackPoses
extends RefCounted
## As poses dos golpes, em números, para a mão direita. A esquerda usa as
## mesmas, espelhadas (`mirrored`).
##
## Cada golpe tem duas poses: armada (fim do preparo) e passada (fim do
## corte). O resto é o caminho entre elas. Eixos: torso e ombro em graus
## (x: à frente é + no torso e - no ombro; y: + gira para a esquerda; z),
## blade = (para baixo, para a esquerda), crouch em metros, stance = quanto as
## pernas se abrem para a frente e para trás, em metros.
##
## Em vez de ombro e cotovelo, a pose pode dizer `hand` (onde o pulso fica, do
## quadril, em metros) e `pole` (para onde o cotovelo aponta).

const POSES := {
	&"slash_in": [
		{torso = Vector3(6, -46, -4), shoulder = Vector3(-62, -62, -12), elbow = -50.0, blade = Vector2(-8, -140), crouch = 0.04, stance = 0},
		{torso = Vector3(16, 40, 4), shoulder = Vector3(-70, 42, 0), elbow = -18.0, blade = Vector2(16, 104), crouch = 0.1, stance = 0.12}],
	&"slash_out": [
		{torso = Vector3(8, 42, 4), shoulder = Vector3(-74, 52, 0), elbow = -62.0, blade = Vector2(-4, 132), crouch = 0.06, stance = 0.04},
		{torso = Vector3(14, -42, -4), shoulder = Vector3(-64, -60, -10), elbow = -14.0, blade = Vector2(14, -108), crouch = 0.1, stance = 0.14}],
	&"overhead": [
		{torso = Vector3(-8, -38, -5), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-145, 18), crouch = 0.08,
			stance = 0.1, hand = Vector3(-0.33, 0.7, -0.04), pole = Vector3(-0.7, 0.1, 0.7)},
		{torso = Vector3(30, 34, 4), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(8, 30), crouch = 0.17,
			stance = 0.34, hand = Vector3(-0.02, 0.16, 0.36), pole = Vector3(-0.7, -0.4, -0.3)}],
	# Lança: estocadas retas, a ponta vai à frente; o pesado é uma investida.
	&"thrust": [
		{torso = Vector3(4, -28, -2), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-4, 6), crouch = 0.08, stance = 0.04,
			hand = Vector3(-0.26, 0.32, -0.04), pole = Vector3(-0.9, -0.4, -0.2)},
		{torso = Vector3(14, 18, 2), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(2, 0), crouch = 0.12, stance = 0.22,
			hand = Vector3(-0.08, 0.38, 0.6), pole = Vector3(-0.8, -0.5, 0.0)}],
	&"thrust_high": [
		{torso = Vector3(0, -32, -2), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-12, 8), crouch = 0.06, stance = 0.04,
			hand = Vector3(-0.28, 0.46, -0.06), pole = Vector3(-0.9, -0.2, -0.3)},
		{torso = Vector3(12, 20, 2), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-4, -2), crouch = 0.1, stance = 0.24,
			hand = Vector3(-0.06, 0.5, 0.6), pole = Vector3(-0.8, -0.3, 0.0)}],
	&"spear_lunge": [
		{torso = Vector3(10, -44, -4), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-6, 10), crouch = 0.18, stance = 0.0,
			hand = Vector3(-0.32, 0.3, -0.18), pole = Vector3(-0.9, -0.4, -0.3)},
		{torso = Vector3(26, 22, 2), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(4, 0), crouch = 0.22, stance = 0.44,
			hand = Vector3(-0.04, 0.36, 0.66), pole = Vector3(-0.8, -0.5, 0.1)}],
	# Montante: as mesmas varridas da espada, com o corpo inteiro atrás.
	&"cleave_in": [
		{torso = Vector3(6, -64, -6), shoulder = Vector3(-60, -70, -14), elbow = -46.0, blade = Vector2(-14, -150), crouch = 0.08, stance = 0.02},
		{torso = Vector3(20, 54, 6), shoulder = Vector3(-70, 46, 0), elbow = -16.0, blade = Vector2(20, 112), crouch = 0.16, stance = 0.18}],
	&"cleave_out": [
		{torso = Vector3(8, 58, 6), shoulder = Vector3(-74, 58, 0), elbow = -60.0, blade = Vector2(-8, 140), crouch = 0.1, stance = 0.04},
		{torso = Vector3(18, -56, -6), shoulder = Vector3(-64, -66, -12), elbow = -12.0, blade = Vector2(18, -116), crouch = 0.16, stance = 0.2}],
	&"great_overhead": [
		{torso = Vector3(-14, -40, -5), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(-160, 14), crouch = 0.12,
			stance = 0.1, hand = Vector3(-0.3, 0.78, -0.08), pole = Vector3(-0.7, 0.1, 0.7)},
		{torso = Vector3(38, 30, 4), shoulder = Vector3.ZERO, elbow = 0.0, blade = Vector2(18, 26), crouch = 0.24,
			stance = 0.38, hand = Vector3(-0.02, 0.1, 0.38), pole = Vector3(-0.7, -0.4, -0.3)}],
	&"claw_in": [
		{torso = Vector3(10, -40, -6), shoulder = Vector3(-70, -72, -10), elbow = -78.0, blade = Vector2(20, -60), crouch = 0.08, stance = 0.04},
		{torso = Vector3(20, 38, 4), shoulder = Vector3(-84, 40, 0), elbow = -16.0, blade = Vector2(20, 30), crouch = 0.12, stance = 0.16}],
	&"claw_out": [
		{torso = Vector3(12, 40, 6), shoulder = Vector3(-80, 48, 0), elbow = -80.0, blade = Vector2(20, 40), crouch = 0.1, stance = 0.04},
		{torso = Vector3(18, -38, -4), shoulder = Vector3(-72, -58, -8), elbow = -14.0, blade = Vector2(20, -50), crouch = 0.12, stance = 0.16}],
	&"claw_lunge": [
		{torso = Vector3(20, -50, -6), shoulder = Vector3(34, -30, -16), elbow = -118.0, blade = Vector2(20, -40), crouch = 0.17, stance = 0.1},
		{torso = Vector3(34, 36, 2), shoulder = Vector3(-96, 6, 0), elbow = -6.0, blade = Vector2(10, 10), crouch = 0.16, stance = 0.34}],
}
## Poderes: a pose armada e a do golpe, na mão que o faz (o agarrão é da
## esquerda, demoníaca; o salto usa o corpo todo).
const POWER_POSES := {
	&"grab": [
		{torso = Vector3(18, 34, 4), shoulder = Vector3(-40, 50, 20), elbow = -95.0, blade = Vector2.ZERO, crouch = 0.14, stance = 0.12},
		{torso = Vector3(30, -20, -2), shoulder = Vector3(-92, -6, 6), elbow = -12.0, blade = Vector2.ZERO, crouch = 0.1, stance = 0.38}],
	# Cantar: a mão vai à garganta e solta a voz.
	&"sing_shout": [
		{torso = Vector3(-14, 10, 0), shoulder = Vector3(-60, 40, 30), elbow = -128.0, blade = Vector2.ZERO, crouch = 0.04, stance = 0.06},
		{torso = Vector3(24, -8, 0), shoulder = Vector3(-84, -20, 20), elbow = -14.0, blade = Vector2.ZERO, crouch = 0.12, stance = 0.24}],
	&"sing_lament": [
		{torso = Vector3(-8, 16, 4), shoulder = Vector3(-56, 46, 34), elbow = -130.0, blade = Vector2.ZERO, crouch = 0.02, stance = 0.04},
		{torso = Vector3(12, -10, 0), shoulder = Vector3(-104, -8, 8), elbow = -20.0, blade = Vector2.ZERO, crouch = 0.06, stance = 0.14}],
	&"sing_hush": [
		{torso = Vector3(10, 0, 0), shoulder = Vector3(-50, 44, 30), elbow = -134.0, blade = Vector2.ZERO, crouch = 0.1, stance = 0.02},
		{torso = Vector3(26, 0, 0), shoulder = Vector3(-38, -14, 34), elbow = -8.0, blade = Vector2.ZERO, crouch = 0.24, stance = 0.08}],
	&"leap": [
		{torso = Vector3(38, 0, 0), shoulder = Vector3(30, 20, -30), elbow = -60.0, blade = Vector2.ZERO, crouch = 0.32, stance = 0.0},
		{torso = Vector3(46, 0, 0), shoulder = Vector3(-150, 10, 10), elbow = -20.0, blade = Vector2.ZERO, crouch = 0.42, stance = 0.25}],
}
## Beber: o frasco sobe até a boca e vira.
const DRINK := {torso = Vector3(-9, 6, 0), shoulder = Vector3(-51, 78, -65), elbow = -87.0, blade = Vector2(-110, 0), crouch = 0.02}
## Onde o pulso para, com o gargalo na boca.
const DRINK_HAND := Vector3(-0.04, 0.63, 0.24)
const DRINK_TILT := -78.0
## Trocar de arma: a mão desce ao quadril, guarda uma e volta com a outra.
const SHEATHE := {torso = Vector3(6, -16, 0), shoulder = Vector3(20, 10, -24), elbow = -30.0, blade = Vector2(95, 0), crouch = 0.05}
const SHEATHE_HAND := Vector3(-0.27, 0.06, -0.12)
const KEYS := [&"torso", &"shoulder", &"elbow", &"blade", &"crouch", &"stance"]
const IN_METRES := [&"crouch", &"stance"]
## O quanto a mão se afasta do corpo no meio do corte, para fazer um arco.
const HAND_ARC := Vector3(-0.06, 0.2, 0.26)
## Quanto a carga torce além da pose armada.
const CHARGE_EXTRA := 0.14
const OVERSHOOT := 0.07
## O golpe sobe pelo corpo: tronco, depois ombro, cotovelo e lâmina.
const DELAY := {&"torso": 0.0, &"crouch": 0.0, &"stance": 0.0, &"shoulder": 0.1, &"blade": 0.12, &"elbow": 0.2}


## Devolve a pose do momento, já em radianos, com `weight`: quanto ela vale
## sobre a pose de andar (0 a 1).
static func at(pose: StringName, state: Fighter.State, progress: float, charge: float) -> Dictionary:
	var parts: Array = POSES[pose] if POSES.has(pose) else POWER_POSES[pose]
	var wound: Dictionary = parts[0]
	var through: Dictionary = parts[1]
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
		result[key] = value if key in IN_METRES else value * (PI / 180.0)
	if wound.has(&"hand"):
		var part := along
		if state == Fighter.State.ACTIVE:
			part = lerpf(-CHARGE_EXTRA * charge, 1.0, smoothstep(DELAY[&"shoulder"], 0.8 + DELAY[&"shoulder"], progress))
		result[&"reach"] = 1.0
		result[&"hand"] = wound[&"hand"].lerp(through[&"hand"], part) + HAND_ARC * maxf(4.0 * part * (1.0 - part), 0.0)
		result[&"pole"] = wound[&"pole"].lerp(through[&"pole"], part)
	return result


## Guarda do escudo: o antebraço atravessa na frente do peito, com o escudo
## preso nele. `hand` é onde o pulso vai, a partir do quadril; `blade`, para
## onde a frente do escudo olha.
static func guard() -> Dictionary:
	return {&"weight": 1.0, &"torso": Vector3(0.16, -0.22, 0.0), &"shoulder": Vector3.ZERO,
		&"elbow": 0.0, &"blade": Vector2(-0.06, 0.1), &"crouch": 0.07, &"stance": 0.06,
		&"reach": 1.0, &"hand": Vector3(0.0, 0.36, 0.28), &"pole": Vector3(-1.0, -0.35, 0.5)}


static func mixed(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var result := to.duplicate()
	for key: StringName in KEYS:
		result[key] = from[key] + (to[key] - from[key]) * weight
	var reach_from: float = from.get(&"reach", 0.0)
	var reach_to: float = to.get(&"reach", 0.0)
	result[&"reach"] = lerpf(reach_from, reach_to, weight)
	# Ombro e cotovelo só contam de quem os usa; a mão, idem.
	var bent_from := (1.0 - reach_from) * (1.0 - weight)
	var bent_to := (1.0 - reach_to) * weight
	if bent_from + bent_to > 0.0001:
		for key: StringName in [&"shoulder", &"elbow"]:
			result[key] = (from[key] * bent_from + to[key] * bent_to) / (bent_from + bent_to)
	for key: StringName in [&"hand", &"pole"]:
		if from.has(key):
			result[key] = from[key].lerp(to[key], weight) if to.has(key) else from[key]
	return result


## A mesma pose para a mão esquerda.
static func mirrored(pose: Dictionary) -> Dictionary:
	var other := pose.duplicate()
	for key: StringName in [&"torso", &"shoulder"]:
		other[key] = Vector3(pose[key].x, -pose[key].y, -pose[key].z)
	for key: StringName in [&"hand", &"pole"]:
		if other.has(key):
			other[key] = Vector3(-pose[key].x, pose[key].y, pose[key].z)
	other[&"blade"] = Vector2(pose[&"blade"].x, -pose[&"blade"].y)
	return other


## Pose da troca, com `weight`: sobe e desce num arco só.
static func sheathe(progress: float) -> Dictionary:
	return {
		&"torso": SHEATHE.torso * PI / 180.0,
		&"shoulder": SHEATHE.shoulder * PI / 180.0,
		&"elbow": deg_to_rad(SHEATHE.elbow),
		&"blade": Vector2(deg_to_rad(SHEATHE.blade.x), 0.0),
		&"crouch": SHEATHE.crouch,
		&"stance": 0.0,
		&"reach": 1.0,
		&"hand": SHEATHE_HAND,
		&"pole": Vector3(-0.6, 0.2, -0.6),
		&"weight": sin(PI * clampf(progress, 0.0, 1.0)),
	}


## Pose do gole, com `weight` e `sip`: quanto a cabeça já virou para trás.
static func drink(progress: float) -> Dictionary:
	var sip := smoothstep(0.28, 0.5, progress) * (1.0 - smoothstep(0.72, 0.86, progress))
	return {
		&"torso": DRINK.torso * PI / 180.0,
		&"shoulder": DRINK.shoulder * PI / 180.0,
		&"elbow": deg_to_rad(DRINK.elbow),
		&"blade": Vector2(deg_to_rad(DRINK.blade.x + DRINK_TILT * sip), 0.0),
		&"crouch": DRINK.crouch,
		&"stance": 0.0,
		&"reach": 1.0,
		&"hand": DRINK_HAND,
		&"pole": Vector3(-0.3, -0.5, -0.9),
		&"weight": smoothstep(0.0, 0.32, progress) * (1.0 - smoothstep(0.74, 1.0, progress)),
		&"sip": sip,
	}
