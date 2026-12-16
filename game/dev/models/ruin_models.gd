extends RefCounted
## As Ruínas: arco, entulho, sino caído e altar; o sentinela de pedra, que é
## também a estátua de enfeite; e o cavaleiro sem cabeça, com o sino.

const OUT := "res://world/ruins/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const ENEMY := preload("res://dev/models/enemy_models.gd")
const WEAPON := preload("res://dev/models/weapon_models.gd")

const STONE := Color("#b3b7bc")
const STONE_DARK := Color("#6d7178")
const MOSS := Color("#6f7566")
const BRONZE := Color("#8f8a72")
const BRONZE_DARK := Color("#4d4b40")
const PLATE := Color("#8a929e")
const PLATE_DARK := Color("#4a505b")
const CLOTH := Color("#565a63")
const CLOTH_DARK := Color("#33363d")
const VOID := Color("#05060a")

var _enemy := ENEMY.new()
var _weapon := WEAPON.new()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# Cenário.
	_save("arch_broken", [[_arch, _stone]], _box(-4.2, -0.3, -0.9, 4.2, 6.9, 0.9), 0.085, 0.3)
	_save("rubble", [[_rubble, _stone]], _box(-1.5, -0.2, -1.3, 1.5, 1.1, 1.3), 0.05, 0.3)
	_save("bell_fallen", [[func(p: Vector3) -> float: return _bell((p - Vector3(0, 0.75, 0)).rotated(Vector3.RIGHT, 1.25), 1.15), _bronze]], _box(-1.5, -0.3, -1.6, 1.5, 2.1, 1.6), 0.05, 0.12)
	_save("altar_stone", [[_altar, _stone]], _box(-1.3, -0.1, -0.8, 1.3, 1.2, 0.8), 0.045, 0.3)
	_save("pedestal", [[_pedestal, _stone]], _box(-0.8, -0.1, -0.8, 0.8, 0.6, 0.8), 0.04, 0.3)
	# Sentinela (e a estátua): o esqueleto do inimigo pesado.
	_save("sentinel_torso", _sentinel_torso(), _box(-0.62, -0.16, -0.46, 0.62, 0.86, 0.44), 0.026, 0.12)
	_save("sentinel_head", _sentinel_head(), _box(-0.22, -0.14, -0.26, 0.22, 0.5, 0.24), 0.017, 0.25)
	_save("sentinel_rags", _stoned(_enemy._rags(0.25, 0.6)), _box(-0.48, -0.74, -0.46, 0.48, 0.08, 0.46), 0.024, 0.2)
	_save("sentinel_arm", _stoned(_enemy._upper_arm(0.35, 0.1, STONE)), _box(-0.2, -0.5, -0.2, 0.2, 0.16, 0.2), 0.021, 0.2)
	_save("sentinel_forearm", _stoned(_enemy._heavy_forearm()), _box(-0.17, -0.52, -0.17, 0.17, 0.12, 0.19), 0.0185, 0.2)
	_save("sentinel_thigh", _stoned(_enemy._thigh(0.42, 0.12, STONE)), _box(-0.2, -0.52, -0.2, 0.2, 0.16, 0.2), 0.022, 0.2)
	_save("sentinel_shin", _stoned(_enemy._heavy_shin()), _box(-0.17, -0.54, -0.18, 0.17, 0.12, 0.28), 0.0205, 0.2)
	_save("sentinel_weapon", [[_halberd, _stone]], _box(-0.4, -0.1, -0.7, 0.4, 0.1, 1.75), 0.018, 0.12)
	# Cavaleiro.
	_save("knight_torso", _knight_torso(), _box(-0.72, -0.2, -0.46, 0.72, 0.95, 0.5), 0.024, 0.15)
	_save("knight_bell", [[func(p: Vector3) -> float: return _bell(p, 0.42), _bronze], [_cracked_lip, BRONZE_DARK]], _box(-0.42, -0.5, -0.42, 0.42, 0.5, 0.42), 0.017, 0.12)
	_save("knight_tabard", _tabard(), _box(-0.55, -0.95, -0.62, 0.55, 0.1, 0.62), 0.024, 0.12)
	_save("knight_arm", _steeled(_enemy._upper_arm(0.35, 0.1, CLOTH_DARK)), _box(-0.22, -0.5, -0.22, 0.22, 0.18, 0.22), 0.02, 0.25)
	_save("knight_forearm", _steeled(_enemy._heavy_forearm()), _box(-0.17, -0.52, -0.17, 0.17, 0.12, 0.19), 0.018, 0.25)
	_save("knight_thigh", _steeled(_enemy._thigh(0.42, 0.12, CLOTH_DARK)), _box(-0.2, -0.52, -0.2, 0.2, 0.16, 0.2), 0.021, 0.25)
	_save("knight_shin", _steeled(_enemy._heavy_shin()), _box(-0.17, -0.54, -0.18, 0.17, 0.12, 0.28), 0.02, 0.25)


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
		var color: Variant = STONE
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

## Pedra velha: veios, rachaduras escuras e musgo onde a chuva para.
func _stone(p: Vector3, n: Vector3) -> Color:
	var vein := absf(sin(p.x * 5.0 + sin(p.y * 4.0 + p.z * 3.0) * 1.8))
	var crack := smoothstep(0.04, 0.0, absf(sin(p.x * 3.1 + p.y * 2.3 + sin(p.z * 2.7) * 1.4)) * 0.6)
	var tone := STONE.darkened(0.12 * vein).lerp(STONE_DARK, 0.7 * crack)
	return tone.lerp(MOSS, 0.45 * smoothstep(0.55, 0.95, n.y) * (0.5 + 0.5 * sin(p.x * 7.0 + p.z * 5.0)))


func _bronze(p: Vector3, n: Vector3) -> Color:
	var run := 0.5 + 0.5 * sin(atan2(p.x, p.z) * 11.0 + p.y * 2.0)
	return BRONZE.lerp(BRONZE_DARK, 0.25 + 0.35 * run).lightened(maxf(n.y, 0.0) * 0.12)


func _plate(p: Vector3, n: Vector3) -> Color:
	var scratch := 0.14 * pow(absf(sin(p.x * 47.0 + p.y * 31.0 + sin(p.z * 19.0))), 10.0)
	return PLATE.lerp(PLATE_DARK, clampf(0.3 - n.y * 0.3, 0.0, 0.6)).lightened(scratch)


func _stoned(layers: Array) -> Array:
	return layers.map(func(layer: Array) -> Array: return [layer[0], _stone])


## Ferro vira placa escura; o resto continua.
func _steeled(layers: Array) -> Array:
	var made := []
	for i in layers.size():
		made.append([layers[i][0], _plate if i > 0 else CLOTH_DARK])
	return made


# --- Cenário ---

## Arco enorme de um templo: um lado inteiro, o outro caído.
func _arch(p: Vector3) -> float:
	var legs := INF
	for side: float in [-1.0, 1.0]:
		var tall := 3.3 if side < 0.0 else 1.9
		legs = minf(legs, S.box(p, Vector3(side * 2.95, tall * 0.5 - 0.1, 0), Vector3(0.75, tall * 0.5 + 0.1, 0.6), 0.06))
	var ring := absf(Vector2(p.x, p.y - 3.1).length() - 2.95) - 0.6
	ring = maxf(maxf(ring, absf(p.z) - 0.6), 3.1 - p.y)
	# Quebrado depois do alto: a ponta parou no ar.
	ring = maxf(ring, p.x - 1.1 - 0.35 * sin(p.y * 4.0 + p.z * 3.0))
	var d := minf(legs, ring)
	d += 0.035 * sin(p.y * 2.6) * sin(p.x * 2.2 + p.z * 3.1)
	return maxf(d, -S.ball(p, Vector3(2.9, 2.1, 0), Vector3(0.9, 0.5, 0.9)))


func _rubble(p: Vector3) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var d := INF
	for i in 14:
		var at := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-0.9, 0.9))
		at.y = 0.35 * maxf(1.0 - Vector2(at.x, at.z).length(), 0.0) + 0.1
		var half := Vector3(rng.randf_range(0.15, 0.4), rng.randf_range(0.1, 0.25), rng.randf_range(0.15, 0.35))
		var q := (p - at).rotated(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
		d = minf(d, S.box(q, Vector3.ZERO, half, 0.03))
	return d


## Sino oco, de boca para baixo; a origem é o meio, `r` o raio da boca.
func _bell(p: Vector3, r: float) -> float:
	var y := p.y / r
	var wide := r * (0.52 + 0.1 * smoothstep(0.9, -0.3, y) + 0.4 * pow(clampf(0.35 - y, 0.0, 1.3) / 1.3, 2.4))
	var around := Vector2(p.x, p.z).length()
	var d := S.between(S.shell(around - wide, r * 0.05), p.y, -r * 0.95, r * 0.82)
	d = minf(d, S.ball(p, Vector3(0, r * 0.82, 0), Vector3(r * 0.5, r * 0.22, r * 0.5)))
	d = minf(d, S.ring(p, Vector3(0, r * 1.02, 0), r * 0.13, r * 0.05))
	# Friso e rachadura.
	d = minf(d, S.ring(p, Vector3(0, -r * 0.55, 0), r * 0.78, r * 0.035))
	return maxf(d * 0.85, -S.box(p, Vector3(r * 0.3, -r * 0.8, r * 0.8), Vector3(r * 0.03, r * 0.35, r * 0.3), 0.005))


func _altar(p: Vector3) -> float:
	var d := S.box(p, Vector3(0, 0.45, 0), Vector3(0.95, 0.45, 0.48), 0.04)
	d = minf(d, S.box(p, Vector3(0, 0.95, 0), Vector3(1.15, 0.1, 0.62), 0.03))
	d = maxf(d, -S.ball(p, Vector3(0.95, 1.0, 0.5), Vector3(0.4, 0.35, 0.4)))
	return d + 0.012 * sin(p.x * 9.0) * sin(p.y * 11.0 + p.z * 5.0)


func _pedestal(p: Vector3) -> float:
	var d := S.box(p, Vector3(0, 0.12, 0), Vector3(0.68, 0.12, 0.68), 0.03)
	return minf(d, S.box(p, Vector3(0, 0.33, 0), Vector3(0.55, 0.12, 0.55), 0.03)) + 0.01 * sin(p.x * 13.0 + p.z * 9.0)


# --- Sentinela ---

## Guarda de pedra: peitoral liso, gola alta e uma capa esculpida.
func _sentinel_torso() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0.12, 0), Vector3(0.25, 0.22, 0.2))
			d = S.blend(d, S.ball(p, Vector3(0, 0.42, 0), Vector3(0.33, 0.27, 0.23)), 0.1)
			d -= 0.025 * maxf(1.0 - absf(p.x) / 0.04, 0.0) * smoothstep(0.0, 0.1, p.z)
			return S.blend(d, S.limb(p, Vector3(-0.34, 0.56, 0), Vector3(0.34, 0.56, 0), 0.12, 0.12), 0.06), _stone],
		[func(p: Vector3) -> float:
			var d := INF
			for side: float in [-1.0, 1.0]:
				for i in 2:
					var at := Vector3(side * (0.4 + i * 0.03), 0.62 - i * 0.1, 0)
					d = minf(d, S.between(S.ball(p, at, Vector3(0.19, 0.14, 0.2)), p.y, at.y - 0.04, at.y + 0.2))
			return d, _stone],
		[func(p: Vector3) -> float: return S.between(S.shell(Vector2(p.x, p.z * 1.1).length() - 0.17 - (0.82 - p.y) * 0.3, 0.02), p.y, 0.62, 0.82), _stone],
		# Capa, dura, com dobras.
		[func(p: Vector3) -> float:
			var back := -0.26 - 0.08 * (0.6 - p.y) - 0.03 * sin(p.x * 16.0)
			return maxf(maxf(absf(p.z - back) - 0.03, absf(p.x) - 0.36 - 0.1 * (0.6 - p.y)), maxf(p.y - 0.68, -0.14 - p.y)) * 0.8, _stone],
	]


## Elmo com crista, rosto liso: duas fendas no lugar dos olhos.
func _sentinel_head() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0.12, 0), Vector3(0.15, 0.2, 0.17))
			d = S.blend(d, S.limb(p, Vector3(0, -0.08, 0), Vector3(0, 0.04, 0), 0.1, 0.1), 0.04)
			# Crista que corre da testa à nuca.
			d = minf(d, maxf(absf(p.x) - 0.022, Vector2(p.y - 0.14, p.z + 0.02).length() - 0.28 + 0.05 * sin(atan2(p.y - 0.14, p.z) * 14.0)))
			for side: float in [-1.0, 1.0]:
				d = S.carve(d, S.box(p, Vector3(side * 0.06, 0.14, 0.16), Vector3(0.034, 0.011, 0.05), 0.004))
			return d,
			func(p: Vector3, n: Vector3) -> Color:
				return VOID if absf(p.y - 0.14) < 0.016 and p.z > 0.1 and absf(absf(p.x) - 0.06) < 0.038 else _stone(p, n)],
	]


func _halberd(p: Vector3) -> float:
	var d := S.limb(p, Vector3(0, 0, -0.66), Vector3(0, 0, 1.35), 0.034, 0.03)
	var blade := maxf(absf(p.y) - 0.028 * clampf(1.0 - (absf(p.x) - 0.1) * 2.0, 0.2, 1.0), Vector2(p.x + 0.06, p.z - 1.2).length() - 0.32)
	blade = maxf(blade, -(Vector2(p.x - 0.22, p.z - 1.2).length() - 0.26))
	d = minf(d, blade * 0.85)
	d = minf(d, S.limb(p, Vector3(0, 0, 1.35), Vector3(0, 0, 1.7), 0.04, 0.006))
	return minf(d, S.limb(p, Vector3(0.05, 0, 1.2), Vector3(0.3, 0, 1.12), 0.035, 0.008))


# --- Cavaleiro ---

## Armadura antiga e larga, ombreiras enormes em lâminas, correntes de onde
## o sino pende, e o vazio onde havia pescoço.
func _knight_torso() -> Array:
	var chest := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.4, 0.02), Vector3(0.36, 0.3, 0.25))
		d = S.blend(d, S.ball(p, Vector3(0, 0.1, 0.0), Vector3(0.26, 0.22, 0.2)), 0.08)
		return d - 0.03 * maxf(1.0 - absf(p.x) / 0.05, 0.0) * smoothstep(0.0, 0.1, p.z)
	return [
		[chest, _plate],
		[func(p: Vector3) -> float:
			var d := INF
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var at := Vector3(side * (0.44 + i * 0.035), 0.68 - i * 0.085, 0)
					d = minf(d, S.between(S.shell(S.ball(p, at, Vector3(0.24 - i * 0.012, 0.17, 0.25 - i * 0.012)), 0.018), p.y, at.y - 0.05, at.y + 0.2))
			return d * 0.85, _plate],
		# Gorjal aberto: lá dentro não há nada.
		[func(p: Vector3) -> float:
			var ring := S.between(S.shell(Vector2(p.x, p.z * 1.05).length() - 0.2 - (0.9 - p.y) * 0.25, 0.022), p.y, 0.64, 0.9)
			return ring, PLATE_DARK],
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0.7, 0), Vector3(0.17, 0.08, 0.17)), VOID],
		# Elos das correntes, dos ombros ao sino.
		[func(p: Vector3) -> float:
			var d := INF
			for side: float in [-1.0, 1.0]:
				var a := Vector3(side * 0.42, 0.8, 0)
				var b := Vector3(side * 0.12, 0.94, 0)
				for k in 5:
					var at := a.lerp(b, k / 4.0)
					d = minf(d, S.ring(p - at, Vector3.ZERO, 0.035, 0.012))
			return d, BRONZE_DARK],
		[func(p: Vector3) -> float: return S.between(S.shell(Vector2(p.x, p.z * 1.15).length() - 0.27, 0.02), p.y, -0.06, 0.03), CLOTH_DARK],
	]


func _cracked_lip(p: Vector3) -> float:
	return S.limb(p, Vector3(0, -0.1, 0), Vector3(0, -0.34, 0.02), 0.045, 0.06)


## Tabardo comprido e rasgado, na frente e atrás.
func _tabard() -> Array:
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var down := clampf(-p.y / 0.9, 0.0, 1.0)
		return Color(CLOTH.lerp(CLOTH_DARK, down), 1.0 - 0.5 * smoothstep(0.4, 1.0, down))
	return [[func(p: Vector3) -> float:
		var d := INF
		for face: float in [-1.0, 1.0]:
			var sheet := absf(p.z - face * (0.27 + 0.26 * clampf(-p.y, 0.0, 1.0)) - 0.025 * sin(p.x * 19.0)) - 0.018
			var hem := -0.85 + 0.14 * absf(sin(p.x * 12.0)) + 0.06 * sin(p.x * 29.0)
			d = minf(d, maxf(maxf(sheet, absf(p.x) - 0.3 - 0.06 * clampf(-p.y, 0.0, 1.0)), maxf(p.y - 0.04, hem - p.y)))
		return d * 0.75, paint]]
