extends RefCounted
## Bonecos de treino: espantalho com elmo e o poste que bate de volta.

const OUT := "res://world/training/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

const WOOD := Color("#8d8274")
const SACK := Color("#8f8a7c")
const STRAW := Color("#b3aa8c")
const ROPE := Color("#4b443b")
const IRON := Color("#98a3b2")
const VOID := Color("#05060a")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("dummy", _dummy(), AABB(Vector3(-0.8, -0.04, -0.42), Vector3(1.6, 1.98, 0.84)), 0.019)
	_save("striker_post", _post(), AABB(Vector3(-0.5, -0.04, -0.5), Vector3(1.0, 1.84, 1.0)), 0.019)
	_save("striker_arm", _arm(), AABB(Vector3(-0.3, -0.34, -0.86), Vector3(0.6, 0.64, 2.72)), 0.019)


func _save(name: String, layers: Array, bounds: AABB, cell: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = WOOD
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, 0.4)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


func _grain(p: Vector3, _n: Vector3) -> Color:
	return WOOD.darkened(0.2 + 0.2 * sin(p.y * 9.0 + sin(p.x * 60.0 + p.z * 50.0) * 1.5))


## Tufo de palha: riscos grossos que abrem para `out`.
func _straw(p: Vector3, at: Vector3, out: Vector3, length: float) -> float:
	var d := INF
	for i in 7:
		var side := Vector3(sin(i * 2.4), cos(i * 2.4), sin(i * 4.1)) * 0.45
		d = minf(d, S.limb(p, at + side * 0.08, at + (out + side).normalized() * length * (0.75 + 0.25 * sin(i * 3.0)), 0.026, 0.012))
	return d


func _dummy() -> Array:
	var helm := func(p: Vector3) -> float:
		var q := (p - Vector3(0.02, 1.62, 0.02)).rotated(Vector3.BACK, 0.14)
		var d := S.ball(q, Vector3(0, 0.02, 0), Vector3(0.15, 0.19, 0.175))
		d = maxf(d, -0.15 - q.y)
		# Quilha no alto e um amassado do lado.
		d -= 0.022 * maxf(1.0 - absf(q.x) / 0.03, 0.0) * smoothstep(-0.05, 0.1, q.y)
		return S.carve(d, S.ball(q, Vector3(-0.19, 0.08, 0.05), Vector3(0.09, 0.1, 0.1)))
	var slit := func(p: Vector3) -> float:
		var q := (p - Vector3(0.02, 1.62, 0.02)).rotated(Vector3.BACK, 0.14)
		return minf(S.box(q, Vector3(0, 0.02, 0.17), Vector3(0.1, 0.016, 0.06), 0.004), S.box(q, Vector3(0, -0.07, 0.17), Vector3(0.014, 0.08, 0.06), 0.004))
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3(0, 0, 0), Vector3(0.03, 1.55, 0.0), 0.062, 0.05)
			# Pés cruzados e a travessa dos braços.
			d = minf(d, S.box(p, Vector3(0, 0.04, 0), Vector3(0.4, 0.045, 0.05), 0.01))
			d = minf(d, S.box(p, Vector3(0, 0.05, 0), Vector3(0.05, 0.045, 0.36), 0.01))
			return minf(d, S.limb(p, Vector3(-0.6, 1.24, 0), Vector3(0.6, 1.33, 0), 0.042, 0.038)), _grain],
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 1.05, 0), Vector3(0.25, 0.36, 0.2))
			d = S.blend(d, S.limb(p, Vector3(-0.2, 1.27, 0), Vector3(0.2, 1.3, 0), 0.12, 0.12), 0.08)
			for side: float in [-1.0, 1.0]:
				d = S.blend(d, S.limb(p, Vector3(side * 0.2, 1.28 + side * 0.02, 0), Vector3(side * 0.48, 1.28 + side * 0.04, 0), 0.1, 0.07), 0.05)
			# Costura remendada na barriga.
			d += 0.016 * maxf(1.0 - absf(p.x - 0.06 - 0.03 * sin(p.y * 40.0)) / 0.02, 0.0)
			return d + 0.012 * sin(p.y * 21.0 + p.x * 9.0), SACK],
		[func(p: Vector3) -> float:
			var d := INF
			for y: float in [0.86, 1.12]:
				d = minf(d, S.ring(Vector3(p.x, p.y - p.x * 0.15, p.z * 1.22), Vector3(0, y, 0), 0.215 if y < 1.0 else 0.245, 0.024))
			for side: float in [-1.0, 1.0]:
				d = minf(d, Vector2(Vector2(p.y - 1.28 - side * 0.035, p.z).length() - 0.082, p.x - side * 0.42).length() - 0.02)
			return d, ROPE],
		[func(p: Vector3) -> float:
			var d := _straw(p, Vector3(-0.48, 1.25, 0), Vector3.LEFT, 0.0)
			for side: float in [-1.0, 1.0]:
				d = minf(d, _straw(p - Vector3(side * 0.47, 1.28 + side * 0.04, 0), Vector3.ZERO, Vector3(side, -0.2, 0), 0.24))
			return minf(d, _straw(p - Vector3(0, 0.74, 0), Vector3.ZERO, Vector3.DOWN, 0.26)), STRAW],
		[helm, func(p: Vector3, _n: Vector3) -> Color: return VOID if slit.call(p) < 0.004 else IRON.darkened(0.12 + 0.12 * sin(p.y * 37.0 + p.x * 23.0))],
	]


func _post() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, Vector3(0, 1.62, 0), 0.12, 0.09)
			d -= 0.008 * absf(sin(atan2(p.x, p.z) * 3.0))
			for i in 4:
				var out := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
				d = minf(d, S.limb(p, out * 0.42 + Vector3(0, 0.02, 0), Vector3(0, 0.5, 0), 0.045, 0.04))
			return d, _grain],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, 0.82, 0), 0.115, 0.03), minf(S.ring(p, Vector3(0, 1.28, 0), 0.105, 0.03), S.limb(p, Vector3(0, 1.6, 0), Vector3(0, 1.74, 0), 0.1, 0.012))), IRON],
	]


## Gira em volta do poste: saco com pregos numa ponta, contrapeso na outra.
func _arm() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.6), Vector3(0, 0, 1.45), 0.06, 0.05), func(p: Vector3, _n: Vector3) -> Color: return WOOD.darkened(0.2 + 0.2 * sin(p.z * 9.0))],
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0, 1.52), Vector3(0.17, 0.17, 0.2)) + 0.01 * sin(p.z * 40.0), SACK],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 8:
				var out := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0.35 * (1 if i % 2 == 0 else -1)).normalized()
				d = minf(d, S.limb(p, Vector3(0, 0, 1.52) + out * 0.14, Vector3(0, 0, 1.52) + out * 0.25, 0.024, 0.01))
			return d, IRON],
		[func(p: Vector3) -> float: return S.box(p, Vector3(0, -0.02, -0.66), Vector3(0.14, 0.16, 0.12), 0.03), Color("#8a909c")],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3.ZERO, 0.125, 0.034), absf(Vector2(p.x, p.y).length() - 0.065) - 0.014 if absf(p.z - 1.28) < 0.05 else 1.0), ROPE],
	]
