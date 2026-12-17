extends RefCounted
## As Catacumbas: esqueleto, foice de osso, ossuário, sarcófago, e o cantor
## sem boca.

const OUT := "res://world/catacombs/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

const BONE := Color("#cfccbf")
const BONE_DARK := Color("#7d786b")
const RAG := Color("#5c5f66")
const RAG_DARK := Color("#35383f")
const RUST := Color("#75614f")
const IRON := Color("#8a929c")
const STONE := Color("#8f949c")
const STONE_DARK := Color("#50545c")
const PALE := Color("#c6bfb8")
const PALE_DARK := Color("#857c7a")
const ROBE := Color("#6a6b72")
const ROBE_DARK := Color("#2b2d33")
const VOID := Color("#05060a")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("skeleton_torso", [[_ribs, _bone], [_spine, _bone]], _box(-0.32, -0.12, -0.26, 0.32, 0.62, 0.24), 0.0135, 0.14)
	_save("skeleton_head", [[_skull, _skull_paint]], _box(-0.17, -0.14, -0.2, 0.17, 0.32, 0.2), 0.012, 0.25)
	_save("skeleton_rags", [[_kilt, _cloth(RAG, RAG_DARK, 0.5)], [_pelvis, _bone]], _box(-0.3, -0.6, -0.28, 0.3, 0.1, 0.28), 0.016, 0.2)
	_save("skeleton_arm", [[func(p: Vector3) -> float: return _long_bone(p, 0.3, 0.026), _bone]], _box(-0.1, -0.38, -0.1, 0.1, 0.08, 0.1), 0.0115, 0.3)
	_save("skeleton_forearm", [[func(p: Vector3) -> float: return _two_bones(p, 0.26, 0.016), _bone], [_hand, _bone]], _box(-0.12, -0.46, -0.1, 0.12, 0.08, 0.14), 0.0105, 0.3)
	_save("skeleton_thigh", [[func(p: Vector3) -> float: return _long_bone(p, 0.42, 0.032), _bone]], _box(-0.1, -0.5, -0.1, 0.1, 0.08, 0.1), 0.0135, 0.3)
	_save("skeleton_shin", [[func(p: Vector3) -> float: return _two_bones(p, 0.38, 0.021), _bone], [_foot, _bone]], _box(-0.1, -0.48, -0.1, 0.1, 0.08, 0.24), 0.0125, 0.3)
	_save("skeleton_weapon", [[_old_blade, func(p: Vector3, _n: Vector3) -> Color: return IRON.lerp(RUST, 0.5 + 0.4 * sin(p.z * 29.0 + p.x * 40.0))]], _box(-0.16, -0.05, -0.18, 0.16, 0.05, 0.98), 0.0125, 0.3)
	_save("scythe", [[_scythe_shaft, BONE_DARK], [_scythe_blade, _bone]], _box(-1.0, -0.1, -0.75, 0.3, 0.1, 1.6), 0.0135, 0.14)
	# Cenário.
	_save("bone_pile", [[_pile, _bone]], _box(-1.1, -0.1, -0.9, 1.1, 0.85, 0.9), 0.034, 0.25)
	_save("sarcophagus", [[_sarcophagus, _stone]], _box(-0.75, -0.1, -1.4, 0.75, 1.2, 1.4), 0.04, 0.12)
	_save("skull_wall", [[_skull_wall, _skull_wall_paint]], _box(-1.1, -0.05, -0.35, 1.1, 2.4, 0.35), 0.034, 0.1)
	# O cantor.
	_save("singer_torso", [[_singer_body, _singer_paint], [_teeth, BONE]], _box(-0.34, -0.14, -0.26, 0.34, 0.94, 0.32), 0.0145, 0.3)
	_save("singer_head", [[_singer_head, _singer_face]], _box(-0.16, -0.2, -0.22, 0.16, 0.42, 0.2), 0.0115, 0.3)
	_save("singer_robe", [[_robe, _cloth(ROBE, ROBE_DARK, 0.95)]], _box(-0.48, -0.98, -0.48, 0.48, 0.1, 0.5), 0.019, 0.1)
	_save("singer_arm", [[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.052, 0.034), _pale], [func(p: Vector3) -> float: return S.between(S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.08, 0.1) + 0.008 * sin(atan2(p.x, p.z) * 7.0), 0.014), p.y, -0.34 + 0.05 * sin(atan2(p.x, p.z) * 5.0), 0.06), _cloth(ROBE, ROBE_DARK, 0.4)]], _box(-0.16, -0.48, -0.16, 0.16, 0.12, 0.16), 0.0135, 0.3)
	_save("singer_forearm", [[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.46, 0), 0.034, 0.024), _pale], [_long_hand, _pale]], _box(-0.16, -0.98, -0.1, 0.16, 0.06, 0.2), 0.0115, 0.35)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _save(name: String, layers: Array, bounds: AABB, cell: float, keep: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = BONE
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.simplified(S.build(sdf, bounds, cell, paint, 0.4), keep)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


# --- Tintas ---

func _bone(p: Vector3, n: Vector3) -> Color:
	var stain := 0.5 + 0.5 * sin(p.x * 23.0 + sin(p.y * 19.0 + p.z * 11.0) * 2.0)
	return BONE.lerp(BONE_DARK, 0.15 + 0.35 * stain - 0.15 * n.y)


func _pale(p: Vector3, n: Vector3) -> Color:
	var vein := smoothstep(0.1, 0.0, absf(sin(p.y * 9.0 + sin(p.x * 14.0 + p.z * 11.0) * 1.6)))
	return PALE.lerp(PALE_DARK, 0.2 + 0.45 * vein - 0.15 * n.y)


func _stone(p: Vector3, n: Vector3) -> Color:
	return STONE.lerp(STONE_DARK, 0.3 + 0.3 * sin(p.x * 4.0 + sin(p.z * 5.0 + p.y * 3.0)) - 0.2 * n.y)


func _cloth(color: Color, hem: Color, length: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var down := clampf(-p.y / length, 0.0, 1.0)
		return Color(color.lerp(hem, 0.25 + 0.65 * down), 1.0 - 0.45 * smoothstep(0.3, 1.0, down))


# --- Esqueleto ---

func _long_bone(p: Vector3, length: float, thick: float) -> float:
	var d := S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), thick, thick * 0.9)
	d += thick * 0.3 * sin(PI * clampf(-p.y / length, 0.0, 1.0))
	for y: float in [0.0, -length]:
		for side: float in [-1.0, 1.0]:
			d = S.blend(d, S.ball(p, Vector3(side * thick * 0.6, y, 0), Vector3.ONE * thick * 1.15), thick * 0.5)
	return d


func _two_bones(p: Vector3, length: float, thick: float) -> float:
	var d := INF
	for side: float in [-1.0, 1.0]:
		d = minf(d, S.limb(p, Vector3(side * thick * 0.9, 0, 0), Vector3(side * thick * 1.2, -length, 0), thick, thick * 0.85))
	d = minf(d, S.ball(p, Vector3.ZERO, Vector3(thick * 2.2, thick * 1.5, thick * 1.7)))
	return minf(d, S.ball(p, Vector3(0, -length, 0), Vector3(thick * 2.2, thick * 1.3, thick * 1.5)))


func _ribs(p: Vector3) -> float:
	var d := INF
	for i in 6:
		var y := 0.2 + i * 0.052
		var wide := 0.125 + 0.035 * sin(PI * (i + 1) / 7.0)
		var q := Vector3(p.x, p.y - y - 0.05 * p.z / wide * 0.6, p.z + 0.01)
		var ring := Vector2(Vector2(q.x, q.z * 1.2).length() - wide, q.y).length() - 0.0135
		# Abertas na frente.
		d = minf(d, maxf(ring, 0.022 - absf(p.x) if p.z > 0.0 else -1.0))
	d = minf(d, S.box(p, Vector3(0, 0.35, 0.125), Vector3(0.018, 0.11, 0.011), 0.006))
	# Clavículas e omoplatas.
	for side: float in [-1.0, 1.0]:
		d = minf(d, S.limb(p, Vector3(0, 0.47, 0.09), Vector3(side * 0.2, 0.46, 0.0), 0.016, 0.02))
		d = minf(d, S.ball(p, Vector3(side * 0.11, 0.38, -0.12), Vector3(0.062, 0.085, 0.015)))
	return d


func _spine(p: Vector3) -> float:
	var d := INF
	for i in 12:
		var y := -0.04 + i * 0.047
		var z := -0.085 - 0.02 * sin(i * 0.5)
		d = minf(d, S.ball(p, Vector3(0, y, z), Vector3(0.028, 0.019, 0.028)))
		d = minf(d, S.limb(p, Vector3(0, y, z), Vector3(0, y - 0.014, z - 0.046), 0.011, 0.006))
	return d


func _pelvis(p: Vector3) -> float:
	var d := INF
	for side: float in [-1.0, 1.0]:
		var wing := S.shell(S.ball(p, Vector3(side * 0.08, 0.02, -0.02), Vector3(0.085, 0.085, 0.07)), 0.011)
		d = minf(d, maxf(wing, -p.y - 0.035))
	return minf(d, S.limb(p, Vector3(-0.07, -0.03, 0.04), Vector3(0.07, -0.03, 0.04), 0.018, 0.018))


func _kilt(p: Vector3) -> float:
	var a := atan2(p.x, p.z)
	var tube := S.shell(Vector2(p.x, p.z).length() - 0.135 - 0.18 * clampf(-p.y, 0.0, 1.0) + 0.012 * sin(a * 9.0), 0.013)
	return S.between(tube, p.y, -0.34 + 0.2 * sin(a * 2.0 + 0.8) + 0.05 * sin(a * 9.0), 0.02) * 0.7


func _skull(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, 0.15, -0.02), Vector3(0.1, 0.108, 0.125))
	d = S.blend(d, S.box(p, Vector3(0, 0.06, 0.05), Vector3(0.05, 0.05, 0.042), 0.02), 0.03)
	for side: float in [-1.0, 1.0]:
		d = S.blend(d, S.ball(p, Vector3(side * 0.065, 0.085, 0.06), Vector3(0.026, 0.017, 0.032)), 0.015)
		d = S.carve(d, S.ball(p, Vector3(side * 0.041, 0.128, 0.1), Vector3(0.03, 0.028, 0.045)))
	d = S.carve(d, S.ball(p, Vector3(0, 0.078, 0.11), Vector3(0.013, 0.02, 0.03)))
	# Queixo caído, solto.
	var jaw := S.box(p, Vector3(0, -0.035, 0.05), Vector3(0.045, 0.013, 0.045), 0.012)
	for side: float in [-1.0, 1.0]:
		jaw = minf(jaw, S.limb(p, Vector3(side * 0.048, -0.03, 0.01), Vector3(side * 0.055, 0.06, -0.01), 0.012, 0.011))
	for i in 6:
		var x := (i - 2.5) * 0.0145
		d = minf(d, S.box(p, Vector3(x, 0.003, 0.088), Vector3(0.0055, 0.012, 0.005), 0.002))
		jaw = minf(jaw, S.box(p, Vector3(x, -0.016, 0.09), Vector3(0.0055, 0.01, 0.005), 0.002))
	d = minf(d, jaw)
	return minf(d, S.limb(p, Vector3(0, -0.1, -0.06), Vector3(0, 0.06, -0.04), 0.026, 0.026))


func _skull_paint(p: Vector3, n: Vector3) -> Color:
	var hole := minf(Vector2(absf(p.x) - 0.041, p.y - 0.128).length() - 0.028, Vector2(p.x, (p.y - 0.078) * 0.7).length() - 0.013)
	return VOID if hole < 0.0 and p.z > 0.03 else _bone(p, n).lightened(0.06)


func _hand(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, -0.3, 0.005), Vector3(0.032, 0.03, 0.018))
	for i in 4:
		var x := (i - 1.5) * 0.019
		var knuckle := Vector3(x, -0.345, 0.02)
		d = minf(d, S.limb(p, Vector3(x * 0.6, -0.3, 0.005), knuckle, 0.008, 0.008))
		d = minf(d, S.limb(p, knuckle, Vector3(x * 0.9, -0.36, 0.06), 0.008, 0.006))
	return minf(d, S.limb(p, Vector3(0.025, -0.3, 0.01), Vector3(0.045, -0.34, 0.04), 0.008, 0.006))


func _foot(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, -0.41, -0.015), Vector3(0.03, 0.026, 0.04))
	for i in 4:
		d = minf(d, S.limb(p, Vector3(0, -0.405, 0.01), Vector3((i - 1.5) * 0.022, -0.425, 0.15), 0.013, 0.008))
	return d


func _old_blade(p: Vector3) -> float:
	var bend := 0.1 * pow(clampf(p.z, 0.0, 1.0), 2.0)
	var half := lerpf(0.032, 0.048, clampf(p.z, 0.0, 1.0)) - 0.012 * maxf(sin(p.z * 37.0) - 0.5, 0.0)
	var edge := absf(p.x - bend) / half + absf(p.y) / 0.015 - 1.0
	var d := maxf(edge * 0.014, maxf(0.08 - p.z, p.z - 0.94 - (p.x - bend) * 0.9))
	d = minf(d, S.limb(p, Vector3(0, 0, -0.13), Vector3(0, 0, 0.08), 0.02, 0.02))
	return minf(d, S.box(p, Vector3(0, 0, 0.08), Vector3(0.1, 0.016, 0.016), 0.006))


# --- Foice ---

func _scythe_shaft(p: Vector3) -> float:
	var bow := 0.06 * sin(p.z * 2.6)
	var d := S.limb(p - Vector3(bow, 0, 0), Vector3(0, 0, -0.7), Vector3(0, 0, 1.46), 0.03, 0.026) + 0.004 * sin(p.z * 40.0)
	return minf(d * 0.9, S.ring(Vector3(p.x - bow, p.z - 1.38, p.y), Vector3.ZERO, 0.034, 0.014))


## Costela enorme, afiada por dentro.
func _scythe_blade(p: Vector3) -> float:
	var center := Vector2(-0.42, 0.82)
	var at := Vector2(p.x, p.z) - center
	var around := atan2(at.x, at.y)
	# De cima do cabo (0,7 rad) até a ponta (-1,75 rad).
	var along := clampf((0.72 - around) / 2.45, 0.0, 1.0)
	var wide := 0.075 * (1.0 - pow(along, 2.2)) + 0.004
	var d := maxf(absf(at.length() - 0.66) - wide, absf(p.y) - 0.022 * (1.0 - 0.6 * along))
	return maxf(d, maxf(around - 0.72, -1.75 - around) * 0.5) * 0.85


# --- Cenário ---

func _pile(p: Vector3) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var d := INF
	for i in 26:
		var at := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.6, 0.6))
		at.y = 0.45 * maxf(1.0 - Vector2(at.x, at.z * 1.3).length(), 0.0) + 0.05
		var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.4), rng.randf_range(-1, 1)).normalized() * 0.22
		d = minf(d, S.limb(p, at - way, at + way, 0.04, 0.032))
		for end: float in [-1.0, 1.0]:
			d = minf(d, S.ball(p, at + way * end, Vector3.ONE * 0.055))
	for i in 5:
		var at := Vector3(0.5 * sin(i * 2.1), 0.42 - 0.07 * i, 0.4 * cos(i * 1.7))
		var q := (p - at).rotated(Vector3.UP, i * 1.3) * 0.75
		d = minf(d, _skull(q) / 0.75)
	return d


func _sarcophagus(p: Vector3) -> float:
	var d := S.box(p, Vector3(0, 0.36, 0), Vector3(0.58, 0.36, 1.2), 0.04)
	# Tampa torta, meio aberta.
	var lid := (p - Vector3(0.12, 0.82, 0.05)).rotated(Vector3.UP, 0.12)
	d = minf(d, S.box(lid, Vector3.ZERO, Vector3(0.62, 0.09, 1.25), 0.03))
	d = minf(d, S.ball(lid, Vector3(0, 0.08, 0), Vector3(0.28, 0.12, 0.95)))
	d = minf(d, S.ball(lid, Vector3(0, 0.12, -0.8), Vector3(0.17, 0.13, 0.2)))
	return d + 0.012 * sin(p.z * 9.0) * sin(p.y * 12.0 + p.x * 5.0)


## Painel de caveiras em fileiras, emoldurado.
func _skull_wall(p: Vector3) -> float:
	var d := S.box(p, Vector3(0, 1.15, -0.12), Vector3(1.0, 1.15, 0.12), 0.02)
	for y: float in [0.06, 2.26]:
		d = minf(d, S.box(p, Vector3(0, y, 0.02), Vector3(1.04, 0.08, 0.2), 0.02))
	return minf(d, _skull(_cell(p)) / 0.62)


func _cell(p: Vector3) -> Vector3:
	var row := clampf(floorf((p.y - 0.2) / 0.36), 0.0, 4.0)
	var x := clampf(roundf(p.x / 0.32), -2.0, 2.0) * 0.32
	return (p - Vector3(x, 0.27 + row * 0.36, 0.06)) * 0.62 * Vector3(1, 1, 1)


func _skull_wall_paint(p: Vector3, n: Vector3) -> Color:
	return _skull_paint(_cell(p), n) if _skull(_cell(p)) < 0.012 else _stone(p, n)


# --- O cantor sem boca ---

## Gargantas: rasgos no peito, em ziguezague do pescoço ao ventre, com dentes.
const THROATS: Array[Vector3] = [Vector3(-0.02, 0.63, 0.15), Vector3(0.055, 0.45, 0.185), Vector3(-0.05, 0.27, 0.15), Vector3(0.03, 0.09, 0.16)]
const THROAT_SIZE := Vector3(0.034, 0.085, 0.07)


func _singer_body(p: Vector3) -> float:
	var d := S.limb(p, Vector3(0, -0.05, 0), Vector3(0, 0.28, -0.01), 0.1, 0.11)
	d = S.blend(d, S.ball(p, Vector3(0, 0.48, 0.0), Vector3(0.18, 0.23, 0.14)), 0.08)
	d = S.blend(d, S.limb(p, Vector3(-0.22, 0.64, -0.01), Vector3(0.22, 0.64, -0.01), 0.048, 0.048), 0.05)
	d = S.blend(d, S.limb(p, Vector3(0, 0.62, 0), Vector3(0, 0.92, 0.03), 0.06, 0.045), 0.05)
	d -= 0.01 * maxf(sin(p.y * 62.0), 0.0) * smoothstep(0.06, 0.16, absf(p.x)) * smoothstep(0.2, 0.3, p.y)
	for at in THROATS:
		# Lábios em volta de cada rasgo.
		d = S.blend(d, S.ball(p, at, THROAT_SIZE * 1.5 - Vector3(0, 0.02, 0.04)), 0.02)
		d = S.carve(d, S.ball(p, at + Vector3(0, 0, 0.02), THROAT_SIZE))
	return d


func _teeth(p: Vector3) -> float:
	var d := INF
	for at in THROATS:
		for i in 5:
			var y := (i - 2) * 0.03
			for side: float in [-1.0, 1.0]:
				var root := at + Vector3(side * 0.034 * sqrt(1.0 - pow(y / 0.09, 2.0)), y, 0.022)
				d = minf(d, S.limb(p, root, root - Vector3(side * 0.022, 0, -0.006), 0.0085, 0.003))
	return d


func _singer_paint(p: Vector3, n: Vector3) -> Color:
	for at in THROATS:
		if S.ball(p, at + Vector3(0, 0, 0.02), THROAT_SIZE * 1.06) < 0.0:
			return VOID
	return _pale(p, n)


## Rosto liso, comprido, de olhos fechados; onde haveria boca, nada.
func _singer_head(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, 0.17, -0.01), Vector3(0.098, 0.19, 0.125))
	d = S.blend(d, S.ball(p, Vector3(0, 0.02, 0.04), Vector3(0.062, 0.09, 0.065)), 0.05)
	d = S.blend(d, S.limb(p, Vector3(0, -0.16, -0.02), Vector3(0, 0.02, -0.01), 0.045, 0.05), 0.03)
	d = S.blend(d, S.limb(p, Vector3(0, 0.17, 0.11), Vector3(0, 0.075, 0.125), 0.013, 0.02), 0.02)
	for side: float in [-1.0, 1.0]:
		d = S.carve(d, S.ball(p, Vector3(side * 0.043, 0.16, 0.115), Vector3(0.03, 0.018, 0.02)))
	return d


func _singer_face(p: Vector3, n: Vector3) -> Color:
	var lid := absf(p.y - 0.153 + 6.0 * pow(absf(p.x) - 0.043, 2.0))
	return VOID if lid < 0.0045 and absf(absf(p.x) - 0.043) < 0.027 and p.z > 0.06 else _pale(p, n)


## Túnica até o chão, em pregas, rasgada na barra.
func _robe(p: Vector3) -> float:
	var a := atan2(p.x, p.z)
	var down := clampf(-p.y, 0.0, 1.0)
	var r := 0.14 + 0.26 * pow(down, 1.3) + (0.012 + 0.022 * down) * sin(a * 11.0 + p.y * 2.0)
	var tube := S.shell(Vector2(p.x, p.z).length() - r, 0.017)
	return S.between(tube, p.y, -0.9 + 0.07 * sin(a * 5.0) + 0.03 * sin(a * 17.0), 0.05) * 0.7


## Mão com dedos longos demais.
func _long_hand(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, -0.5, 0.005), Vector3(0.036, 0.05, 0.02))
	for i in 4:
		var x := (i - 1.5) * 0.021
		var long := 0.36 - 0.05 * absf(i - 1.6)
		var knee := Vector3(x * 1.9, -0.54 - long * 0.5, 0.05)
		d = minf(d, S.limb(p, Vector3(x, -0.53, 0.005), knee, 0.011, 0.01))
		d = minf(d, S.limb(p, knee, Vector3(x * 2.2, -0.54 - long, 0.03), 0.01, 0.004))
	return minf(d, S.limb(p, Vector3(0.03, -0.49, 0.01), Vector3(0.09, -0.62, 0.07), 0.011, 0.004))
