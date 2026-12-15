extends RefCounted
## O ponto de descanso (duas mãos de pedra em concha, saindo do chão, com a
## chama entre elas) e o frasco de cura.

const OUT_REST := "res://world/interact/meshes/"
const OUT_PARTS := "res://player/rig/parts/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
## Quanto da malha fica depois de simplificar.
const KEEP_PART := 0.25

const STONE := Color("#a3a7ad")
const MOSS := Color("#6f7a68")
const CRACK := Color("#3a3d42")
const DIRT := Color("#6b645a")
const ASH := Color("#2a2828")
const GLASS := Color("#a9c3d6")
const CORK := Color("#cfc6ad")


func build() -> void:
	for folder: String in [OUT_REST, OUT_PARTS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_save(OUT_REST + "rest_hands", _hands(), AABB(Vector3(-0.86, -0.06, -0.62), Vector3(1.72, 1.3, 1.24)), 0.022)
	_save(OUT_PARTS + "flask", _flask(), AABB(Vector3(-0.1, -0.12, -0.1), Vector3(0.2, 0.34, 0.2)), 0.011)


func _save(path: String, layers: Array, bounds: AABB, cell: float) -> void:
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
	var mesh := S.simplified(S.build(sdf, bounds, cell, paint, 0.45), KEEP_PART)
	ResourceSaver.save(mesh, path + ".res", ResourceSaver.FLAG_COMPRESS)
	print(path.get_file(), ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Musgo no que olha para cima perto do chão, e veios escuros.
func _stone(p: Vector3, n: Vector3) -> Color:
	var vein := absf(sin(p.x * 13.0 + sin(p.y * 9.0) * 1.7 + p.z * 7.0))
	var color := STONE.darkened(0.1 + 0.14 * sin(p.y * 21.0 + p.z * 17.0) * sin(p.x * 19.0))
	if vein < 0.07:
		color = CRACK
	return color.lerp(MOSS, 0.75 * smoothstep(0.1, 0.7, n.y + 0.3 - p.y * 0.8))


func _hands() -> Array:
	return [
		[func(p: Vector3) -> float: return minf(_hand(p, 1.0), _hand(p, -1.0)), _stone],
		[_mound, func(p: Vector3, _n: Vector3) -> Color: return DIRT.darkened(0.15 + 0.15 * sin(p.x * 31.0 + p.z * 27.0))],
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0.17, 0), Vector3(0.26, 0.12, 0.24)), ASH],
	]


## Uma mão: pulso no chão, palma de pé virada para o fogo, dedos que fecham
## por cima. `side` = 1 é a da direita; a outra tem um dedo quebrado.
func _hand(p: Vector3, side: float) -> float:
	var q := Vector3(p.x * side, p.y, p.z)
	if q.x < -0.12:
		return q.length()
	var d := S.limb(q, Vector3(0.36, -0.1, 0.0), Vector3(0.4, 0.2, 0.0), 0.15, 0.135)
	d = S.blend(d, S.ball(q, Vector3(0.44, 0.38, 0.0), Vector3(0.115, 0.25, 0.24)), 0.06)
	var lengths: Array[float] = [0.8, 1.0, 1.06, 0.92]
	for finger in 4:
		var z := (finger - 1.5) * 0.125
		var size := lengths[finger]
		var root := Vector3(0.48, 0.54, z)
		var knuckle := Vector3(0.6, 0.54 + 0.24 * size, z * 1.2)
		var joint := Vector3(0.53, 0.54 + 0.44 * size, z * 1.22)
		var tip := Vector3(0.35, 0.54 + 0.56 * size, z * 1.1)
		d = S.blend(d, S.limb(q, root, knuckle, 0.068, 0.064), 0.03)
		d = S.blend(d, S.ball(q, knuckle, Vector3.ONE * 0.071), 0.012)
		if side < 0.0 and finger == 2:
			# Quebrado logo depois do nó, com a ponta torta.
			d = minf(d, maxf(S.limb(q, knuckle, joint, 0.062, 0.058), (q - knuckle).dot(Vector3(0.2, 1.0, 0.5).normalized()) - 0.07))
			continue
		d = S.blend(d, S.limb(q, knuckle, joint, 0.062, 0.055), 0.01)
		d = S.blend(d, S.limb(q, joint, tip, 0.056, 0.038), 0.008)
	# Polegar na frente, deitado para dentro.
	d = S.blend(d, S.limb(q, Vector3(0.42, 0.26, 0.2), Vector3(0.44, 0.46, 0.37), 0.075, 0.066), 0.04)
	d = S.blend(d, S.limb(q, Vector3(0.44, 0.46, 0.37), Vector3(0.31, 0.64, 0.38), 0.062, 0.042), 0.01)
	# Rachaduras fundas e a pele gasta da pedra.
	var crack := absf(q.z - 0.06 + 0.05 * sin(q.y * 23.0)) if q.y < 0.5 else 1.0
	d += 0.03 * maxf(1.0 - crack / 0.022, 0.0)
	return d + 0.006 * sin(q.y * 41.0 + q.z * 13.0) * sin(q.z * 37.0 + q.x * 29.0)


## Terra erguida e lascas em volta dos pulsos.
func _mound(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, -0.06, 0), Vector3(0.7, 0.13, 0.5))
	for i in 9:
		var angle := i * 2.4
		var at := Vector3(cos(angle) * (0.5 + 0.1 * sin(i * 3.0)), 0.04, sin(angle) * (0.38 + 0.06 * cos(i * 2.0)))
		d = minf(d, S.box((p - at).rotated(Vector3(0.6, 0.7, 0.3).normalized(), i * 1.3), Vector3.ZERO, Vector3(0.07, 0.04, 0.055), 0.012))
	return d


## O gargalo aponta para +Y; a mão segura pelo meio do bojo.
func _flask() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, -0.02, 0), Vector3(0.07, 0.078, 0.07))
			return S.blend(d, S.limb(p, Vector3(0, 0.04, 0), Vector3(0, 0.14, 0), 0.028, 0.026), 0.03),
			func(p: Vector3, _n: Vector3) -> Color: return GLASS if p.y < 0.0 else GLASS.lightened(0.35)],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, 0.135, 0), 0.028, 0.012), S.ring(p, Vector3(0, 0.05, 0), 0.034, 0.012)), CORK],
	]
