extends RefCounted
## O Pântano: árvore torta, juncos, passarela podre e cabana afundada.

const OUT := "res://world/swamp/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const PROPS := preload("res://dev/models/prop_models.gd")
const ENEMY := preload("res://dev/models/enemy_models.gd")

const PLANK := Color("#8d7f70")
const PLANK_DARK := Color("#4f463d")
const REED := Color("#8f9478")
const REED_DRY := Color("#a59c80")
const MOSS_HANG := Color("#6b7262")
const ROPE := Color("#5e554a")
const DROWNED := Color("#9aa199")
const WEED := Color("#5d6553")
const MUD := Color("#5a5446")
const MUD_WET := Color("#7d7a6c")
const FLESH := Color("#8e8a86")
const EYE_WHITE := Color("#d8dccf")
const PUPIL := Color("#05060a")
const CLAW_TIP := Color("#c9c5b8")

var _props := PROPS.new()
var _enemy := ENEMY.new()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_props._noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_props._noise.fractal_octaves = 3
	_props._noise.frequency = 1.0
	_swamp_tree()
	_reeds()
	_save("boardwalk", S.simplified(S.build(_boardwalk_sdf, AABB(Vector3(-1.0, -0.9, -2.1), Vector3(2.0, 1.2, 4.2)), 0.035, _boardwalk_paint), 0.15))
	_drowned()
	_mud_demon()
	_save("hut", S.simplified(S.build(_hut_sdf, AABB(Vector3(-2.3, -0.6, -2.3), Vector3(4.6, 3.6, 4.6)), 0.05, _hut_paint), 0.1))


func _save(name: String, mesh: ArrayMesh) -> void:
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.get_faces().size() / 3, " triângulos")


# --- O demônio da lama ---

## Lama: escorre para baixo e brilha onde está molhada.
func _mud(p: Vector3, n: Vector3) -> Color:
	var streak := 0.5 + 0.5 * sin(p.x * 9.0 + sin(p.y * 6.0 + p.z * 4.0) * 2.0)
	var wet := smoothstep(0.3, 0.9, n.y) * 0.3
	return MUD.darkened(0.25 * streak).lerp(MUD_WET, wet).lerp(FLESH, 0.35 * smoothstep(0.5, 0.9, sin(p.x * 3.1 + p.z * 2.3) * sin(p.y * 2.7)))


## O monte: metade fora da lama, torto, de carne e lama, cheio de covas onde
## ficam os olhos, com algas penduradas e uma boca de dentes tortos.
func _mound_body(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, 0.1, 0), Vector3(2.3, 1.7, 2.0))
	for blob: Vector4 in LUMPS:
		d = S.blend(d, S.ball(p, Vector3(blob.x, blob.y, blob.z), Vector3.ONE * blob.w), 0.45)
	# Dobras de carne, fundas, que correm de cima para baixo.
	d += 0.1 * sin(atan2(p.x, p.z) * 7.0 + p.y * 1.5) * smoothstep(-0.3, 1.5, p.y)
	d += 0.05 * sin(p.x * 5.0 + sin(p.z * 4.0)) * sin(p.y * 4.5 + p.z * 3.0)
	return d


const LUMPS: Array[Vector4] = [
	Vector4(0.9, 0.9, -0.4, 1.1), Vector4(-1.0, 0.6, 0.3, 1.0), Vector4(0.0, 1.5, 0.6, 0.95),
	Vector4(1.6, 0.3, 0.9, 0.8), Vector4(-1.7, 0.2, -0.8, 0.9), Vector4(0.5, 1.9, -0.6, 0.7),
	Vector4(-0.6, 1.7, -0.3, 0.75), Vector4(2.0, 0.6, -0.6, 0.6),
]


func _mound_sdf(p: Vector3) -> float:
	var d := _mound_body(p)
	d = S.carve(d, S.ball(p, Vector3(0, 0.5, 2.0), Vector3(0.85, 0.2, 0.55)))
	for e: Vector4 in MudDemonAnimator.EYES:
		d = S.carve(d, S.ball(p, Vector3(e.x, e.y, e.z), Vector3.ONE * e.w * 1.05))
	d = minf(d, _teeth(p))
	d = minf(d, _weeds(p))
	return maxf(d, -p.y - 0.4)


## Dentes tortos em volta da boca.
func _teeth(p: Vector3) -> float:
	var d := INF
	for i in 9:
		var x := lerpf(-0.65, 0.65, i / 8.0)
		var up := i % 2 == 0
		var root := Vector3(x, 0.5 + (0.17 if up else -0.17) - 0.05 * absf(x), 1.95 - 0.25 * x * x)
		var tip := root + Vector3(0.03 * sin(i * 2.1), (-0.17 if up else 0.15) * (0.8 + 0.3 * absf(sin(i * 1.7))), 0.06)
		d = minf(d, S.limb(p, root, tip, 0.05, 0.008))
	return d


## Algas e lama escorrendo pelos lados.
func _weeds(p: Vector3) -> float:
	var d := INF
	for i in 16:
		var a := TAU * i / 16.0 + 0.2 * sin(i * 3.3)
		var top := Vector3(sin(a) * 1.75, 1.35 + 0.3 * sin(i * 2.7), cos(a) * 1.55)
		var bottom := Vector3(sin(a) * 2.25, -0.1, cos(a) * 2.0)
		d = minf(d, S.limb(p, top, bottom, 0.05, 0.02))
	return d


func _mound_paint(p: Vector3, n: Vector3) -> Color:
	if S.ball(p, Vector3(0, 0.5, 2.0), Vector3(0.9, 0.24, 0.6)) < 0.0 and _teeth(p) > 0.01:
		return PUPIL
	if _teeth(p) < 0.01:
		return CLAW_TIP.darkened(0.25)
	if _weeds(p) < 0.01 and _weeds(p) < _mound_body(p):
		return WEED.darkened(0.15)
	var socket := INF
	for e: Vector4 in MudDemonAnimator.EYES:
		socket = minf(socket, p.distance_to(Vector3(e.x, e.y, e.z)) - e.w * 1.35)
	# Carne mais viva e escura em volta dos olhos.
	return _mud(p, n).lerp(FLESH.darkened(0.35), 0.6 * (1.0 - smoothstep(0.0, 0.12, socket)))


## Braço comprido de lama e carne, da base (origem) para +Y, com dedos finos.
func _mud_arm_sdf(p: Vector3) -> float:
	var d := S.limb(p, Vector3(0, -0.2, 0), Vector3(0.1, 1.15, 0.05), 0.24, 0.15)
	d = S.blend(d, S.limb(p, Vector3(0.1, 1.15, 0.05), Vector3(-0.05, 2.0, 0.15), 0.15, 0.1), 0.06)
	# Tendões: sulcos que torcem pelo braço.
	d += 0.022 * absf(sin(atan2(p.x, p.z) * 4.0 + p.y * 2.5))
	for i in 4:
		var a := (i - 1.5) * 0.42
		var root := Vector3(-0.05 + sin(a) * 0.1, 2.05, 0.15 + cos(a) * 0.06)
		var tip := root + Vector3(sin(a) * 0.28, 0.42, 0.22 + 0.1 * cos(a * 2.0))
		d = minf(d, S.limb(p, root, tip, 0.06, 0.015))
		d = minf(d, S.limb(p, tip, tip + Vector3(sin(a) * 0.05, 0.05, 0.22), 0.015, 0.004))
	return d


func _mud_demon() -> void:
	_save("mud_mound", S.simplified(S.build(_mound_sdf, AABB(Vector3(-2.7, -0.45, -2.4), Vector3(5.4, 3.0, 5.0)), 0.06, _mound_paint), 0.12))
	_save("mud_arm", S.simplified(S.build(_mud_arm_sdf, AABB(Vector3(-0.6, -0.55, -0.5), Vector3(1.2, 3.4, 1.2)), 0.035, func(p: Vector3, n: Vector3) -> Color:
		return CLAW_TIP if p.y > 2.3 else _mud(p, n)), 0.3))
	var eye := func(p: Vector3) -> float: return S.ball(p, Vector3.ZERO, Vector3.ONE)
	_save("mud_eye", S.simplified(S.build(eye, AABB(Vector3(-1.1, -1.1, -1.1), Vector3(2.2, 2.2, 2.2)), 0.22, func(p: Vector3, _n: Vector3) -> Color:
		if p.z > 0.82 and Vector2(p.x, p.y * 1.6).length() < 0.35:
			return PUPIL
		return EYE_WHITE.darkened(0.25 * (1.0 - smoothstep(0.0, 0.9, p.z)))), 0.4))


# --- O afogado ---

## Pele inchada, encharcada, mais clara onde a água a lavou.
func _wet(p: Vector3, n: Vector3) -> Color:
	var blotch := sin(p.x * 27.0 + sin(p.y * 19.0) * 2.0) * sin(p.y * 15.0 + p.z * 23.0)
	return DROWNED.darkened(0.25 + 0.14 * blotch - 0.12 * n.y).lerp(WEED, 0.25 * smoothstep(0.1, -0.1, p.y))


func _drowned() -> void:
	var e := _enemy
	var body := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3(0, -0.02, 0), Vector3(0, 0.24, -0.02), 0.16, 0.18)
		d = S.blend(d, S.ball(p, Vector3(0, 0.36, -0.03), Vector3(0.2, 0.19, 0.17)), 0.08)
		# Barriga estufada de água.
		d = S.blend(d, S.ball(p, Vector3(0, 0.12, 0.06), Vector3(0.17, 0.15, 0.16)), 0.06)
		return S.blend(d, S.limb(p, Vector3(-0.2, 0.45, -0.01), Vector3(0.2, 0.45, -0.01), 0.07, 0.07), 0.06)
	var weeds := func(p: Vector3) -> float:
		var d := INF
		for i in 9:
			var a := TAU * i / 9.0
			var at := Vector3(sin(a) * 0.18, 0.46 - 0.2 * absf(sin(i * 1.7)), cos(a) * 0.16)
			d = minf(d, S.limb(p, at, at + Vector3(sin(a) * 0.04, -0.28 - 0.12 * absf(sin(i * 2.9)), cos(a) * 0.03), 0.016, 0.005))
		return d
	e._save("drowned_torso", [[body, _wet], [weeds, WEED]], e._box(-0.36, -0.2, -0.32, 0.36, 0.66, 0.34), 0.017)
	var skull := func(p: Vector3) -> float:
		var d := S.blend(S.ball(p, Vector3(0, 0.11, -0.01), Vector3(0.1, 0.12, 0.12)), S.ball(p, Vector3(0, 0.02, 0.06), Vector3(0.07, 0.08, 0.07)), 0.05)
		for side: float in [-1.0, 1.0]:
			d = S.carve(d, S.ball(p, Vector3(side * 0.038, 0.1, 0.11), Vector3(0.026, 0.022, 0.03)))
		return S.carve(d, S.ball(p, Vector3(0, 0.0, 0.125), Vector3(0.038, 0.05, 0.04)))
	var hair := func(p: Vector3) -> float:
		var d := maxf(S.ball(p, Vector3(0, 0.15, -0.03), Vector3(0.106, 0.105, 0.12)), 0.11 - p.y + p.z * 0.5)
		for i in 11:
			var a := lerpf(-2.7, 2.7, i / 10.0)
			var root := Vector3(sin(a) * 0.09, 0.16, -cos(a) * 0.1 - 0.02)
			d = minf(d, S.limb(p, root, root + Vector3(sin(a) * 0.04, -0.34 - 0.08 * sin(i * 2.3), -cos(a) * 0.03), 0.02, 0.005))
		return d
	e._save("drowned_head", [
		[skull, func(p: Vector3, n: Vector3) -> Color:
			var hole := minf(Vector2(absf(p.x) - 0.038, p.y - 0.1).length() - 0.024, Vector2(p.x, p.y * 0.7).length() - 0.032)
			return ENEMY.VOID if hole < 0.0 and p.z > 0.07 else _wet(p, n).lightened(0.1)],
		[hair, WEED.darkened(0.2)],
	], e._box(-0.2, -0.32, -0.22, 0.2, 0.3, 0.25), 0.0145)


## Árvore torta, deitada sobre a água, com raízes em arco e musgo pendurado.
func _swamp_tree() -> void:
	_props._rng.seed = 313
	_props._noise.seed = 313
	var limbs := [
		[Vector3(0, -0.2, 0), Vector3(0.5, 1.0, 0.1), 0.36, 0.26],
		[Vector3(0.5, 1.0, 0.1), Vector3(1.4, 1.9, -0.1), 0.26, 0.18],
		[Vector3(1.4, 1.9, -0.1), Vector3(1.6, 3.1, 0.2), 0.18, 0.06],
		[Vector3(1.0, 1.6, 0.0), Vector3(0.2, 2.6, -0.6), 0.12, 0.04],
		[Vector3(1.5, 2.4, 0.0), Vector3(2.6, 2.8, 0.5), 0.1, 0.03],
	]
	# Raízes em arco, saindo da água e voltando.
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		limbs.append([Vector3(0, 0.3, 0) + out * 0.15, out * 0.9 + Vector3(0, 0.45, 0), 0.12, 0.08])
		limbs.append([out * 0.9 + Vector3(0, 0.45, 0), out * 1.5 + Vector3(0, -0.3, 0), 0.08, 0.05])
	var moss := func(p: Vector3) -> float:
		var d := INF
		for i in 7:
			var at := Vector3(0.4 + i * 0.32, 1.95 + 0.25 * sin(i * 1.7), -0.1 + 0.2 * sin(i * 2.3))
			var long := 0.5 + 0.35 * absf(sin(i * 3.1))
			d = minf(d, S.limb(p, at, at + Vector3(0, -long, 0.02), 0.05, 0.012))
		return d
	var shape := func(p: Vector3) -> float: return maxf(minf(_props._trunk(p, limbs), moss.call(p)), -p.y - 0.3)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		if moss.call(p) < _props._trunk(p, limbs):
			return MOSS_HANG.darkened(0.25 * smoothstep(1.9, 1.2, p.y))
		return _props._paint_bark(p, n).darkened(0.15)
	_save("swamp_tree", S.simplified(S.build(shape, AABB(Vector3(-1.8, -0.35, -1.8), Vector3(4.8, 3.7, 3.6)), 0.06, paint), 0.35))


## Moita de juncos finos, alguns quebrados.
func _reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var blades := []
	for i in 34:
		var at := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		var tall := rng.randf_range(0.7, 1.45)
		var lean := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
		var bent := rng.randf() < 0.2
		blades.append([at, at + lean * 0.5 + Vector3(0, tall * (0.55 if bent else 1.0), 0), bent, lean])
	var shape := func(p: Vector3) -> float:
		var d := INF
		for b: Array in blades:
			d = minf(d, S.limb(p, b[0], b[1], 0.018, 0.006))
			if b[2]:
				d = minf(d, S.limb(p, b[1], b[1] + b[3] * 1.4 + Vector3(0, -0.25, 0), 0.008, 0.004))
		return d
	var paint := func(p: Vector3, _n: Vector3) -> Color: return REED.lerp(REED_DRY, smoothstep(0.4, 1.3, p.y))
	_save("reeds", S.simplified(S.build(shape, AABB(Vector3(-0.9, -0.05, -0.9), Vector3(1.8, 1.6, 1.8)), 0.022, paint), 0.3))


## Passarela: tábuas atravessadas sobre duas vigas, estacas, falhas e tortas.
func _boardwalk_sdf(p: Vector3) -> float:
	var d := INF
	for side: float in [-0.7, 0.7]:
		d = minf(d, S.box(p, Vector3(side, -0.12, 0), Vector3(0.07, 0.07, 2.0), 0.02))
		for z: float in [-1.6, 0.0, 1.6]:
			d = minf(d, S.limb(p, Vector3(side, -0.1, z), Vector3(side * 1.03, -0.85, z + 0.05), 0.07, 0.06))
	for i in 18:
		var z := -1.9 + i * 0.225
		if i in [5, 12]:
			continue
		var tilt := 0.04 * sin(i * 2.7)
		var q := Vector3(p.x, p.y - tilt * p.x - 0.01 * sin(i * 1.3), p.z - z)
		var short := 0.12 * absf(sin(i * 4.1))
		d = minf(d, S.box(q, Vector3(short * signf(sin(i * 1.9)), 0, 0), Vector3(0.82 - short, 0.025, 0.095), 0.012))
	return d


func _boardwalk_paint(p: Vector3, _n: Vector3) -> Color:
	var grain := 0.5 + 0.5 * sin(p.x * 31.0 + sin(p.z * 9.0) * 2.0)
	return PLANK.lerp(PLANK_DARK, 0.35 + 0.4 * grain * smoothstep(0.0, -0.3, p.y) + 0.25 * smoothstep(-0.05, -0.6, p.y))


## Cabana afundada e torta: paredes de tábua, telhado aberto, porta escura.
func _hut_sdf(p: Vector3) -> float:
	var q := p.rotated(Vector3.FORWARD, 0.12).rotated(Vector3.RIGHT, -0.05)
	var room := S.box(q, Vector3(0, 0.9, 0), Vector3(1.6, 1.4, 1.6), 0.03)
	var walls := maxf(room, -S.box(q, Vector3(0, 0.9, 0), Vector3(1.5, 1.6, 1.5), 0.02))
	walls = maxf(walls, -S.box(q, Vector3(0.3, 0.6, 1.6), Vector3(0.45, 0.75, 0.2), 0.02))
	walls -= 0.012 * absf(sin(q.y * 26.0))
	# Telhado em duas águas, comido de um lado.
	var roof := maxf(absf(q.y - 2.35 + absf(q.x) * 0.55) - 0.05, maxf(absf(q.x) - 1.9, absf(q.z) - 1.85))
	roof = maxf(roof, -S.ball(q, Vector3(-0.9, 2.1, 0.5), Vector3(0.9, 0.7, 1.0)))
	return minf(walls, roof)


func _hut_paint(p: Vector3, n: Vector3) -> Color:
	var q := p.rotated(Vector3.FORWARD, 0.12)
	if q.y > 2.0:
		return PLANK_DARK.lerp(MOSS_HANG, 0.4 + 0.3 * sin(q.x * 7.0 + q.z * 5.0))
	var wet := smoothstep(0.5, -0.2, q.y)
	return PLANK.lerp(PLANK_DARK, 0.3 + 0.35 * absf(sin(q.y * 26.0)) + 0.35 * wet).lightened(maxf(n.y, 0.0) * 0.1)
