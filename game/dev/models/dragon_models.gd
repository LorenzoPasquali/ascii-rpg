extends RefCounted
## O dragão do portão. Desenho nosso: corpo baixo e comprido de ardósia, placas
## nas costas, barriga e chifres cor de osso, asas rasgadas e um rabo que
## termina em machado. Cada parte nasce com a origem na sua junta: pescoço e
## cabeça crescem para +Z, rabo para -Z, pernas para baixo.

const OUT := "res://bosses/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const HERO := preload("res://dev/models/hero_models.gd")

const HIDE := Color("#687384")
const HIDE_DARK := Color("#373f4b")
const PLATE := Color("#77818f")
const BELLY := Color("#aaa79d")
const BONE := Color("#d2cfc4")
const CLAW := Color("#e4e6e6")
const WEB := Color("#6d6a70")
const WEB_DARK := Color("#3d3d46")
const VOID := Color("#06070b")
const GUM := Color("#4a4148")
const PALE := Color("#eef4fa")
const SKIN := Color("#c9b9ac")
const ROPE := Color("#4a463f")

const NECK_M := 0.5
const TAIL_M := 0.95

var _hero := HERO.new()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("dragon_chest", _chest(), _box(-1.0, -1.05, -1.65, 1.0, 1.2, 0.95), 0.05, 0.17)
	_save("dragon_rump", _rump(), _box(-0.85, -0.85, -1.6, 0.85, 1.05, 0.5), 0.05, 0.14)
	_save("dragon_neck", _neck(), _box(-0.5, -0.5, -0.22, 0.5, 0.8, 0.75), 0.038, 0.12)
	_save("dragon_head", _head(), _box(-0.75, -0.4, -1.05, 0.75, 0.85, 1.15), 0.03, 0.2)
	_save("dragon_jaw", _jaw(), _box(-0.3, -0.32, -0.15, 0.3, 0.2, 0.95), 0.026, 0.14)
	_save("dragon_tail", _tail(), _box(-0.6, -0.55, -1.2, 0.6, 1.0, 0.3), 0.046, 0.08)
	_save("dragon_tail_end", _tail_end(), _box(-1.3, -0.5, -2.1, 1.3, 1.1, 0.35), 0.058, 0.18)
	_save("dragon_arm", _arm(), _box(-0.5, -1.15, -0.5, 0.5, 0.45, 0.5), 0.042, 0.13)
	_save("dragon_forearm", _forearm(), _box(-0.35, -1.1, -0.75, 0.35, 0.3, 0.4), 0.036, 0.15)
	_save("dragon_paw", _paw(1.0), _box(-0.45, -0.25, -0.4, 0.45, 0.28, 0.85), 0.032, 0.13)
	_save("dragon_thigh", _thigh(), _box(-0.55, -1.15, -0.65, 0.55, 0.55, 0.6), 0.046, 0.13)
	_save("dragon_shin", _shin(), _box(-0.35, -1.0, -0.4, 0.35, 0.35, 0.4), 0.038, 0.15)
	_save("dragon_hock", _hock(), _box(-0.3, -0.8, -0.5, 0.3, 0.3, 0.3), 0.036, 0.2)
	_save("dragon_knee", _borrowed_knee(), _box(-0.42, -0.42, -0.35, 0.42, 0.42, 0.5), 0.032, 0.1)
	_save("dragon_wing_arm", _wing_arm(), _box(-0.3, -0.3, -0.35, 1.95, 0.4, 0.35), 0.036, 0.12)
	_save("dragon_wing_hand", _wing_hand(), _box(-0.3, -0.3, -2.9, 2.7, 0.35, 0.55), 0.042, 0.09)
	_save_mesh("dragon_web_arm", _web_arm())
	_save_mesh("dragon_web_hand", _web_hand())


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
		var color: Variant = HIDE
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	_save_mesh(name, S.simplified(S.build(sdf, bounds, cell, paint, 0.5), keep))


func _save_mesh(name: String, mesh: ArrayMesh) -> void:
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	var arrays := mesh.surface_get_arrays(0)
	var count: int = arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()
	print(name, ": ", count / 3, " triângulos")


# --- Couro ---

## Escamas em fileiras desencontradas, ao longo de Z.
func _scale(p: Vector3, size: float) -> float:
	var around := atan2(p.x, p.y) * 7.0
	var row := p.z / size
	return maxf(sin(row * PI) * cos(around + PI * 0.5 * floorf(row)), 0.0)


func _hide(p: Vector3, n: Vector3) -> Color:
	var tone := HIDE_DARK.lerp(HIDE, 0.55 + 0.45 * _scale(p, 0.13))
	var stain := sin(p.z * 5.0 + sin(p.x * 6.0) * 1.5) * sin(p.y * 7.0 + 1.0)
	return tone.darkened(0.12 + 0.1 * stain).lightened(maxf(n.y, 0.0) * 0.12)


## Couro das pernas: as escamas correm para baixo.
func _limb_hide(p: Vector3, n: Vector3) -> Color:
	return _hide(Vector3(p.x, p.z, p.y), Vector3(n.x, n.z, n.y)).lightened(maxf(n.y, 0.0) * 0.1)


func _band(p: Vector3, _n: Vector3) -> Color:
	return BELLY.darkened(0.12 + 0.34 * pow(absf(cos(p.z * 17.0)), 6.0))


func _plate(p: Vector3, n: Vector3) -> Color:
	return PLATE.darkened(0.22 * absf(sin(p.x * 23.0 + p.z * 9.0))).lightened(maxf(n.y, 0.0) * 0.18)


func _horn(p: Vector3, a: Vector3, b: Vector3, c: Vector3, thick: float) -> float:
	return _hero._horn(p, a, b, c, thick)


## Osso: escuro onde nasce do couro e claro na ponta.
func _bone(root: Vector3, reach: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var t := smoothstep(0.0, 1.0, p.distance_to(root) / reach)
		return HIDE_DARK.lerp(BONE, 0.25 + 0.75 * t).darkened(0.12 * absf(sin(p.distance_to(root) * 46.0)) * (1.0 - t))


## Placa em telha, deitada para trás, com quilha.
func _scute(p: Vector3, at: Vector3, width: float, length: float) -> float:
	var q := p - at
	q = q.rotated(Vector3.RIGHT, -0.26)
	var edge := width * sqrt(maxf(1.0 - pow(clampf(-q.z / length, 0.0, 1.0), 2.0), 0.0))
	# Grossa: mais fina que a malha, a placa sai esfarrapada.
	var arch := -q.x * q.x * 0.9 / maxf(width, 0.01) + 0.03
	return maxf(maxf(absf(q.y - arch) - 0.062, absf(q.x) - edge), maxf(q.z - 0.08, -q.z - length)) * 0.75


# --- Tronco ---

func _chest() -> Array:
	var body := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, -0.06, -0.05), Vector3(0.6, 0.74, 0.78))
		d = S.blend(d, S.limb(p, Vector3(0, 0.0, -0.4), Vector3(0, 0.02, -1.3), 0.56, 0.47), 0.2)
		d = S.blend(d, S.limb(p, Vector3(0, 0.1, 0.3), Vector3(0, 0.24, 0.62), 0.42, 0.33), 0.16)
		for side: float in [-1.0, 1.0]:
			d = S.blend(d, S.ball(p, Vector3(side * 0.5, 0.02, 0.02), Vector3(0.28, 0.46, 0.36)), 0.12)
			# Raiz da asa.
			d = S.blend(d, S.ball(p, Vector3(side * 0.34, 0.46, -0.34), Vector3(0.2, 0.2, 0.32)), 0.12)
		return d
	var layers := [
		[func(p: Vector3) -> float:
			# Costelas que empurram o couro.
			var ribs := 0.03 * smoothstep(0.1, -0.2, p.z) * smoothstep(0.55, 0.1, absf(p.y + 0.1)) * maxf(sin(p.z * 21.0 + p.y * 2.0), 0.0)
			return body.call(p) - ribs - 0.014 * _scale(p, 0.13), _hide],
		[func(p: Vector3) -> float:
			var wide := 0.34 - 0.1 * smoothstep(-0.5, -1.4, p.z)
			return maxf(maxf(body.call(p) - 0.035 - 0.016 * absf(sin(p.z * 8.5)), absf(p.x) - wide), p.y + 0.22 - 0.55 * smoothstep(0.1, 0.7, p.z)), _band],
	]
	for i in 5:
		var z := 0.42 - i * 0.36
		layers.append([func(p: Vector3) -> float: return _scute(p, Vector3(0, 0.69 + 0.06 * sin(i * 1.0) - i * 0.03, z), 0.27, 0.5), _plate])
	for i in 4:
		var z := 0.3 - i * 0.4
		var root := Vector3(0, 0.72 - i * 0.03, z)
		var tall := 0.34 + 0.06 * sin(i * 1.4)
		layers.append([func(p: Vector3) -> float: return _horn(p, root, root + Vector3(0, tall * 0.7, -0.08), root + Vector3(0, tall, -0.36), 0.085), _bone(root, tall)])
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var root := Vector3(side * (0.7 - i * 0.02), 0.22 - i * 0.2, 0.06 - i * 0.05)
			layers.append([func(p: Vector3) -> float: return _horn(p, root, root + Vector3(side * 0.14, 0.05, -0.06), root + Vector3(side * 0.2, 0.06, -0.28), 0.065), _bone(root, 0.3)])
	return layers


func _rump() -> Array:
	var body := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3(0, 0.02, 0.12), Vector3(0, 0.0, -0.5), 0.47, 0.54)
		d = S.blend(d, S.limb(p, Vector3(0, 0.0, -0.5), Vector3(0, 0.0, -1.2), 0.5, 0.4), 0.15)
		for side: float in [-1.0, 1.0]:
			d = S.blend(d, S.ball(p, Vector3(side * 0.42, -0.06, -0.55), Vector3(0.26, 0.42, 0.42)), 0.12)
		return d
	var layers := [
		[func(p: Vector3) -> float: return body.call(p) - 0.014 * _scale(p, 0.13), _hide],
		[func(p: Vector3) -> float: return maxf(maxf(body.call(p) - 0.03 - 0.014 * absf(sin(p.z * 8.5)), absf(p.x) - 0.24), p.y + 0.24), _band],
	]
	for i in 4:
		var z := 0.1 - i * 0.36
		layers.append([func(p: Vector3) -> float: return _scute(p, Vector3(0, 0.53 - i * 0.025, z), 0.25, 0.48), _plate])
		var root := Vector3(0, 0.54 - i * 0.03, z - 0.14)
		layers.append([func(p: Vector3) -> float: return _horn(p, root, root + Vector3(0, 0.24, -0.06), root + Vector3(0, 0.32, -0.3), 0.075), _bone(root, 0.34)])
	return layers


## Um elo do pescoço, repetido quatro vezes, cada um menor.
func _neck() -> Array:
	var body := func(p: Vector3) -> float:
		return S.limb(p, Vector3.ZERO, Vector3(0, 0, NECK_M), 0.34, 0.315)
	var root := Vector3(0, 0.32, 0.2)
	return [
		[func(p: Vector3) -> float: return body.call(p) - 0.014 * _scale(p, 0.125), _hide],
		[func(p: Vector3) -> float: return maxf(maxf(body.call(p) - 0.03 - 0.014 * absf(sin(p.z * 12.5)), absf(p.x) - 0.2), p.y + 0.1), _band],
		[func(p: Vector3) -> float: return _scute(p, Vector3(0, 0.36, 0.5), 0.2, 0.46), _plate],
		[func(p: Vector3) -> float: return _horn(p, root, root + Vector3(0, 0.24, -0.06), root + Vector3(0, 0.34, -0.28), 0.06), _bone(root, 0.34)],
	]


## Um elo do rabo: igual para todos, cada um menor que o anterior.
func _tail() -> Array:
	var body := func(p: Vector3) -> float:
		return S.limb(p, Vector3.ZERO, Vector3(0, 0, -TAIL_M), 0.4, 0.355)
	var layers := [
		[func(p: Vector3) -> float: return body.call(p) - 0.016 * _scale(p, 0.16), _hide],
		[func(p: Vector3) -> float: return maxf(maxf(body.call(p) - 0.03 - 0.016 * absf(sin(p.z * 9.9)), absf(p.x) - 0.2), p.y + 0.14), _band],
	]
	for i in 2:
		var z := -0.02 - i * 0.48
		var root := Vector3(0, 0.38, z - 0.12)
		layers.append([func(p: Vector3) -> float: return _scute(p, Vector3(0, 0.42, z + 0.06), 0.22, 0.52), _plate])
		layers.append([func(p: Vector3) -> float: return _horn(p, root, root + Vector3(0, 0.3, -0.06), root + Vector3(0, 0.46, -0.34), 0.075), _bone(root, 0.45)])
	return layers


## Ponta do rabo: duas lâminas de osso abertas e um ferrão no meio.
func _tail_end() -> Array:
	var root := Vector3(0, 0, -0.5)
	var layers := [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, 0, -0.7), 0.38, 0.24) - 0.016 * _scale(p, 0.16), _hide],
		[func(p: Vector3) -> float: return _horn(p, Vector3(0, 0, -0.6), Vector3(0, 0.1, -1.3), Vector3(0, 0.32, -1.95), 0.2), _bone(root, 1.2)],
	]
	for side: float in [-1.0, 1.0]:
		# Lâmina chata, em meia-lua.
		layers.append([func(p: Vector3) -> float:
			var q := Vector3((p.x - side * 0.12) * side, p.y, p.z + 0.75)
			var outer := Vector2(q.x - 0.1, q.z + 0.1).length() - 0.92
			var inner := 0.66 - Vector2(q.x - 0.0, q.z + 0.62).length()
			return maxf(maxf(maxf(outer, inner), -q.x), absf(q.y) - 0.085 * clampf(1.0 - q.x * 0.8, 0.12, 1.0)) * 0.8,
			func(p: Vector3, _n: Vector3) -> Color: return HIDE_DARK.lerp(BONE, smoothstep(0.1, 0.7, absf(p.x))).darkened(0.14 * absf(sin(p.x * 24.0 + p.z * 13.0)))])
		for i in 2:
			var at := Vector3(side * 0.25, 0.12, -0.2 - i * 0.26)
			layers.append([func(p: Vector3) -> float: return _horn(p, at, at + Vector3(side * 0.2, 0.14, -0.06), at + Vector3(side * 0.3, 0.2, -0.36), 0.07), _bone(at, 0.4)])
	return layers


# --- Cabeça ---

func _head() -> Array:
	var skull := func(p: Vector3) -> float:
		var d := S.blend(S.ball(p, Vector3(0, 0.05, 0.1), Vector3(0.29, 0.25, 0.36)), S.limb(p * Vector3(0.92, 1.25, 1.0), Vector3(0, 0.05, 0.2), Vector3(0, -0.02, 0.86), 0.23, 0.145), 0.12)
		# Focinho: crista no meio e ponta arrebitada, onde ficam as ventas.
		d = S.blend(d, S.limb(p, Vector3(0, 0.2, 0.2), Vector3(0, 0.1, 0.84), 0.07, 0.045), 0.06)
		d = S.blend(d, S.ball(p, Vector3(0, 0.04, 0.92), Vector3(0.14, 0.09, 0.1)), 0.05)
		for side: float in [-1.0, 1.0]:
			# Sobrancelha de osso e maçã do rosto.
			d = S.blend(d, S.limb(p, Vector3(side * 0.2, 0.21, 0.06), Vector3(side * 0.17, 0.17, 0.46), 0.085, 0.05), 0.04)
			d = S.blend(d, S.ball(p, Vector3(side * 0.25, -0.04, 0.12), Vector3(0.1, 0.14, 0.22)), 0.06)
			d = S.carve(d, S.ball(p, Vector3(side * 0.225, 0.1, 0.36), Vector3(0.07, 0.055, 0.1)))
			d = S.carve(d, S.ball(p, Vector3(side * 0.07, 0.09, 0.99), Vector3(0.028, 0.024, 0.05)))
		return maxf(d, -p.y - 0.13 + 0.05 * smoothstep(0.5, 0.9, p.z))
	var layers := [
		[func(p: Vector3) -> float: return skull.call(p) - 0.01 * _scale(p, 0.085),
			func(p: Vector3, n: Vector3) -> Color:
				for side: float in [-1.0, 1.0]:
					if p.distance_to(Vector3(side * 0.22, 0.1, 0.36)) < 0.085 or p.distance_to(Vector3(side * 0.07, 0.09, 0.98)) < 0.04:
						return VOID
				if n.y < -0.6:
					return GUM
				return _hide(p, n).lerp(BONE.darkened(0.2), 0.45 * smoothstep(0.35, 0.95, p.z))],
		# Olhos frios: sem cor, para não brigar com o fogo.
		[func(p: Vector3) -> float: return minf(S.ball(p, Vector3(-0.205, 0.1, 0.37), Vector3(0.035, 0.032, 0.05)), S.ball(p, Vector3(0.205, 0.1, 0.37), Vector3(0.035, 0.032, 0.05))), PALE],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 7:
				var z := 0.3 + i * 0.095
				var x := lerpf(0.185, 0.1, i / 6.0)
				var long := 0.1 + (0.1 if i == 5 else 0.03 * (i % 2))
				for side: float in [-1.0, 1.0]:
					d = minf(d, S.limb(p, Vector3(side * x, -0.08, z), Vector3(side * x * 1.02, -0.1 - long, z - 0.02), 0.026, 0.006))
			return d, CLAW],
	]
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * 0.18, 0.22, -0.04)
		layers.append([func(p: Vector3) -> float: return _horn(p, root, root + Vector3(side * 0.22, 0.3, -0.42), root + Vector3(side * 0.16, 0.22, -0.95), 0.1), _bone(root, 0.95)])
		# Espinhos da bochecha, em leque para trás.
		for i in 3:
			var at := Vector3(side * 0.28, 0.06 - i * 0.07, 0.0 + i * 0.05)
			layers.append([func(p: Vector3) -> float: return _horn(p, at, at + Vector3(side * 0.17, 0.02 - i * 0.04, -0.14), at + Vector3(side * 0.22, 0.02 - i * 0.07, -0.42 + i * 0.06), 0.05), _bone(at, 0.4)])
	var crest := Vector3(0, 0.26, 0.02)
	layers.append([func(p: Vector3) -> float: return _horn(p, crest, crest + Vector3(0, 0.2, -0.12), crest + Vector3(0, 0.24, -0.42), 0.06), _bone(crest, 0.4)])
	return layers


func _jaw() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p * Vector3(0.8, 1.35, 1.0), Vector3(0, -0.06, 0.04), Vector3(0, -0.04, 0.74), 0.17, 0.085)
			return maxf(d, p.y + 0.015),
			func(p: Vector3, n: Vector3) -> Color: return GUM if n.y > 0.55 else _hide(p, n).lerp(BELLY, 0.5 * smoothstep(-0.2, -0.9, n.y))],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 6:
				var z := 0.22 + i * 0.1
				var x := lerpf(0.16, 0.07, i / 5.0)
				var long := 0.09 + (0.07 if i == 4 else 0.02 * (i % 2))
				for side: float in [-1.0, 1.0]:
					d = minf(d, S.limb(p, Vector3(side * x, -0.03, z), Vector3(side * x * 1.05, long, z), 0.024, 0.006))
			return d, CLAW],
		[func(p: Vector3) -> float: return S.limb(p * Vector3(0.7, 1.4, 1.0), Vector3(0, 0.0, 0.1), Vector3(0, 0.02, 0.56), 0.055, 0.03), GUM.lightened(0.15)],
		[func(p: Vector3) -> float:
			return _horn(p, Vector3(0, -0.1, 0.62), Vector3(0, -0.2, 0.62), Vector3(0, -0.28, 0.5), 0.04), _bone(Vector3(0, -0.1, 0.62), 0.2)],
	]


# --- Pernas ---

func _arm() -> Array:
	var layers := [[func(p: Vector3) -> float:
		var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.95, 0), 0.3, 0.16)
		d = S.blend(d, S.ball(p, Vector3(0, -0.3, 0.1), Vector3(0.22, 0.36, 0.2)), 0.1)
		d = S.blend(d, S.ball(p, Vector3(0, -0.45, -0.12), Vector3(0.18, 0.36, 0.16)), 0.1)
		return d - 0.012 * _scale(Vector3(p.x, p.z, p.y), 0.13), _limb_hide]]
	for i in 3:
		layers.append([func(p: Vector3) -> float:
			var q := p - Vector3(0, 0.06 - i * 0.2, 0)
			var d := S.shell(S.ball(q, Vector3.ZERO, Vector3(0.36 - i * 0.04, 0.3, 0.36 - i * 0.045)), 0.03)
			return maxf(S.between(d, q.y, -0.14 + absf(q.z) * 0.6, 0.16), 0.02 - absf(q.x)) * 0.8, _plate])
	return layers


func _forearm() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.92, 0), 0.175, 0.115)
			d = S.blend(d, S.ball(p, Vector3(0, -0.24, 0.04), Vector3(0.18, 0.3, 0.18)), 0.07)
			# Tendões do pulso.
			d -= 0.015 * smoothstep(-0.5, -0.85, p.y) * maxf(cos(atan2(p.x, p.z) * 5.0), 0.0)
			return d - 0.01 * _scale(Vector3(p.x, p.z, p.y), 0.11), _limb_hide],
		[func(p: Vector3) -> float: return _horn(p, Vector3(0, -0.04, -0.12), Vector3(0, 0.02, -0.4), Vector3(0, 0.2, -0.62), 0.09), _bone(Vector3(0, -0.04, -0.12), 0.5)],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 3:
				var at := Vector3(0, -0.28 - i * 0.19, 0.13 - i * 0.015)
				d = minf(d, _scute(Vector3(p.x, p.z, -p.y), Vector3(at.x, at.z, -at.y), 0.12, 0.22))
			return d, _plate],
	]


## Pata aberta, com a sola em y = -0,16 e quatro garras.
func _paw(size: float) -> Array:
	var root := func(i: int) -> Vector3: return Vector3((i - 1) * 0.15, -0.05, 0.14) * size
	var tip := func(i: int) -> Vector3: return Vector3((i - 1) * 0.25, -0.1, 0.44 - 0.05 * absf(i - 1)) * size
	return [
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, -0.03, 0.02) * size, Vector3(0.2, 0.13, 0.23) * size)
			d = S.blend(d, S.limb(p, Vector3(0, 0.12, -0.04) * size, Vector3(0, 0.0, 0), 0.12, 0.12), 0.06)
			for i in 3:
				var knuckle: Vector3 = root.call(i).lerp(tip.call(i), 0.5) + Vector3(0, 0.06, 0) * size
				d = S.blend(d, minf(S.limb(p, root.call(i), knuckle, 0.085 * size, 0.07 * size), S.limb(p, knuckle, tip.call(i), 0.07 * size, 0.055 * size)), 0.03)
			d = S.blend(d, S.limb(p, Vector3(0, -0.05, -0.1) * size, Vector3(0, -0.1, -0.24) * size, 0.07 * size, 0.05 * size), 0.04)
			return maxf(d, -0.16 * size - p.y), _limb_hide],
		[func(p: Vector3) -> float:
			var d := _horn(p, Vector3(0, -0.09, -0.24) * size, Vector3(0, -0.06, -0.34) * size, Vector3(0, -0.16, -0.38) * size, 0.045 * size)
			for i in 3:
				var at: Vector3 = tip.call(i)
				var out := Vector3((i - 1) * 0.06, 0, 0)
				d = minf(d, _horn(p, at, at + (out + Vector3(0, 0.07, 0.16)) * size, at + (out * 1.6 + Vector3(0, -0.06, 0.34)) * size, 0.058 * size))
			return d, CLAW],
	]


func _thigh() -> Array:
	var layers := [[func(p: Vector3) -> float:
		var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.9, 0), 0.38, 0.18)
		d = S.blend(d, S.ball(p, Vector3(0, -0.25, -0.08), Vector3(0.28, 0.46, 0.4)), 0.12)
		return d - 0.013 * _scale(Vector3(p.x, p.z, p.y), 0.14), _limb_hide]]
	for i in 2:
		layers.append([func(p: Vector3) -> float:
			var q := p - Vector3(0, 0.08 - i * 0.24, -0.02)
			var d := S.shell(S.ball(q, Vector3.ZERO, Vector3(0.42 - i * 0.05, 0.34, 0.46 - i * 0.05)), 0.032)
			return maxf(S.between(d, q.y, -0.14 + absf(q.z) * 0.5, 0.18), 0.02 - absf(q.x)) * 0.8, _plate])
	return layers


func _shin() -> Array:
	return [[func(p: Vector3) -> float:
		var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.8, 0), 0.19, 0.105)
		d = S.blend(d, S.ball(p, Vector3(0, -0.2, -0.1), Vector3(0.14, 0.28, 0.16)), 0.08)
		return d - 0.01 * _scale(Vector3(p.x, p.z, p.y), 0.11), _limb_hide],
		[func(p: Vector3) -> float: return _scute(Vector3(p.x, p.z, -p.y), Vector3(0, 0.16, 0.02), 0.14, 0.36), _plate]]


## Do calcanhar (que fica no ar) até a pata, com um esporão.
func _hock() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.6, 0), 0.115, 0.1) - 0.01 * _scale(Vector3(p.x, p.z, p.y), 0.1), _limb_hide],
		[func(p: Vector3) -> float: return _horn(p, Vector3(0, -0.02, -0.08), Vector3(0, 0.08, -0.26), Vector3(0, 0.24, -0.34), 0.06), _bone(Vector3(0, 0, -0.08), 0.32)],
	]


## O joelho que não é dele: pele de gente, pálida, amarrada na pata.
func _borrowed_knee() -> Array:
	return [
		[func(p: Vector3) -> float:
			# Fechado em cima e embaixo: a perna dobra por dentro dele.
			var d := S.ball(p, Vector3(0, 0.0, 0.0), Vector3(0.245, 0.31, 0.25))
			return S.blend(d, S.ball(p, Vector3(0, 0.02, 0.17), Vector3(0.14, 0.15, 0.12)), 0.07),
			func(p: Vector3, _n: Vector3) -> Color: return SKIN.darkened(0.08 + 0.2 * smoothstep(0.2, 0.32, absf(p.y)))],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 4:
				var y := (0.2 if i < 2 else -0.24) + (i % 2) * 0.07
				d = minf(d, S.ring(Vector3(p.x, p.y + p.x * 0.1, p.z), Vector3(0, y, 0), 0.25 * sqrt(1.0 - pow(y / 0.34, 2.0)), 0.028))
			return d, ROPE],
	]


# --- Asas (a esquerda, para +X; a direita é o espelho) ---

const WING_ARM_M := 1.6
## Pontas dos três dedos da asa aberta, no plano dela.
const FINGERS := [Vector3(2.45, 0, -0.35), Vector3(1.9, 0, -1.75), Vector3(0.75, 0, -2.5)]


func _wing_arm() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, Vector3(WING_ARM_M, 0, 0), 0.15, 0.085)
			return S.blend(d, S.ball(p, Vector3(0.3, 0, 0), Vector3(0.4, 0.15, 0.17)), 0.08), _hide],
		[func(p: Vector3) -> float: return _horn(p, Vector3(WING_ARM_M, 0.02, 0.06), Vector3(WING_ARM_M + 0.08, 0.1, 0.2), Vector3(WING_ARM_M + 0.24, 0.12, 0.3), 0.06), _bone(Vector3(WING_ARM_M, 0, 0), 0.4)],
	]


func _wing_hand() -> Array:
	var layers := []
	for i in 3:
		var tip: Vector3 = FINGERS[i]
		var middle := tip * 0.5 + Vector3(0, 0.1, 0) + tip.cross(Vector3.UP).normalized() * -0.1
		layers.append([func(p: Vector3) -> float: return _horn(p, Vector3.ZERO, middle, tip, 0.08), func(p: Vector3, _n: Vector3) -> Color:
			return HIDE.lerp(BONE, smoothstep(0.6, 1.0, p.length() / tip.length()))])
	return layers


## Pano de couro entre duas nervuras, com a barra comida. Feito de triângulos,
## dos dois lados: fino demais para o outro método.
func _web(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, sag: float, dice: int) -> Array[Vector3]:
	var made: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	const ALONG := 10
	const ACROSS := 6
	var hem := PackedFloat32Array()
	for j in ACROSS + 1:
		var t := j / float(ACROSS)
		# Arco entre as pontas, e rasgos.
		hem.append(1.0 - 0.3 * sin(PI * t) - (rng.randf() * 0.22 if j > 0 and j < ACROSS else 0.0))
	var at := func(i: int, j: int) -> Vector3:
		var t := j / float(ACROSS)
		var s := i / float(ALONG) * hem[j]
		return a0.lerp(a1, s).lerp(b0.lerp(b1, s), t) + Vector3.DOWN * sag * sin(PI * t) * s
	for i in ALONG:
		for j in ACROSS:
			if i > 3 and rng.randf() < 0.09:
				continue
			var q: Array[Vector3] = [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			made.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	return made


func _sheet(corners: Array[Vector3]) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for i in range(0, corners.size(), 3):
		var tri := [corners[i], corners[i + 1], corners[i + 2]]
		var normal: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if normal.length() < 0.00001:
			continue
		normal = normal.normalized()
		for face: Array in [[0, 1, 2, 1.0], [0, 2, 1, -1.0]]:
			for k in 3:
				var p: Vector3 = tri[face[k]]
				vertices.append(p + normal * 0.006 * face[3])
				normals.append(normal * face[3])
				var vein := absf(sin(p.x * 5.0 + sin(p.z * 4.0) * 1.3))
				colors.append(WEB.lerp(WEB_DARK, 0.25 + 0.5 * vein).darkened(0.1 if face[3] > 0.0 else 0.0))
	return S.make_mesh(vertices, normals, colors)


## Entre o corpo e o braço da asa.
func _web_arm() -> ArrayMesh:
	return _sheet(_web(Vector3(0.05, 0, -0.05), Vector3(0.1, -0.1, -1.7), Vector3(WING_ARM_M, 0, 0), Vector3(WING_ARM_M + 0.2, 0, -2.2), 0.16, 5))


func _web_hand() -> ArrayMesh:
	var corners: Array[Vector3] = []
	for i in 2:
		corners.append_array(_web(Vector3.ZERO, FINGERS[i], Vector3.ZERO, FINGERS[i + 1], 0.14, 11 + i))
	corners.append_array(_web(Vector3.ZERO, FINGERS[2], Vector3.ZERO, Vector3(0.1, 0, -2.2), 0.08, 21))
	return _sheet(corners)
