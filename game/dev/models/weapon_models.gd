extends RefCounted
## Armas especiais. O punho fica na origem e a arma corre em +Z, como a
## espada de `hero_models.gd`.

const OUT := "res://player/rig/parts/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const HERO := preload("res://dev/models/hero_models.gd")

const SHAFT := Color("#8a7766")
const STEEL := Color("#b9c3cf")
const STEEL_DARK := Color("#6f7884")


func build() -> void:
	_save("spear", _spear(), _box(-0.09, -0.07, -0.72, 0.09, 0.07, 2.02), 0.011, 0.2)
	_save("greatsword", _greatsword(), _box(-0.24, -0.08, -0.42, 0.24, 0.08, 1.66), 0.012, 0.25)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _save(name: String, layers: Array, bounds: AABB, cell: float, wear: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = STEEL
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, wear)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Haste de madeira escura com tiras de couro, anel e ponta em folha.
func _spear() -> Array:
	var wood := func(p: Vector3, _n: Vector3) -> Color:
		return SHAFT.darkened(0.15 * (0.5 + 0.5 * sin(p.z * 40.0 + sin(atan2(p.x, p.y) * 3.0) * 2.0)))
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.68), Vector3(0, 0, 1.6), 0.032, 0.028), wood],
		[func(p: Vector3) -> float:
			var d := INF
			for z: float in [-0.1, 0.05, 0.2]:
				d = minf(d, S.ring(Vector3(p.x, p.z, p.y), Vector3(0, z, 0), 0.034, 0.009))
			return d, HERO.LEATHER_DARK],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.72), Vector3(0, 0, -0.6), 0.03, 0.026), STEEL_DARK],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, 1.55), Vector3(0, 0, 1.64), 0.032, 0.028), STEEL_DARK],
		[func(p: Vector3) -> float:
			var along := clampf((p.z - 1.62) / 0.36, 0.0, 1.0)
			var half := 0.068 * sin(PI * pow(along, 0.7))
			var edge := absf(p.x) / maxf(half, 0.002) + absf(p.y) / 0.02 - 1.0
			return maxf(edge * 0.012, maxf(1.62 - p.z, p.z - 1.99)), STEEL],
	]


## Lâmina larga e gasta, guarda reta, cabo longo de duas mãos.
func _greatsword() -> Array:
	var worn := func(p: Vector3, n: Vector3) -> Color:
		var nicks := 0.12 * pow(absf(sin(p.z * 23.0 + p.x * 40.0)), 8.0)
		return STEEL.darkened(0.12 + nicks).lerp(STEEL_DARK, 0.3 * smoothstep(0.6, 1.5, p.z) * (0.5 + 0.5 * sin(p.z * 7.0)))
	return [
		[func(p: Vector3) -> float:
			var along := clampf((p.z - 0.14) / 1.44, 0.0, 1.0)
			var half := lerpf(0.075, 0.058, along) * (1.0 - smoothstep(0.9, 1.0, along) * 0.85)
			var edge := absf(p.x) / half + absf(p.y) / 0.024 - 1.0
			var d := maxf(edge * 0.02, maxf(0.12 - p.z, p.z - 1.6))
			# Sulco largo no meio.
			return maxf(d, -S.box(p, Vector3(0, 0.026, 0.62), Vector3(0.012, 0.012, 0.42), 0.004)), worn],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.36), Vector3(0, 0, 0.1), 0.022, 0.026), HERO.LEATHER_DARK],
		[func(p: Vector3) -> float:
			return minf(S.box(p, Vector3(0, 0, 0.11), Vector3(0.22, 0.026, 0.026), 0.01), S.ball(p, Vector3(0, 0, -0.39), Vector3(0.042, 0.042, 0.042))), STEEL_DARK],
	]
