extends RefCounted
## A donzela adormecida, na laje dela. Deitada ao longo de X, a cabeça em -X.

const OUT := "res://world/kit/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const KEEP := 0.14

const SKIN := Color("#d6c9c2")
## Dourado pálido: só ela no jogo inteiro tem esta cor.
const HAIR := Color("#f0dc98")
const GOWN := Color("#c3cad6")
const GOWN_DEEP := Color("#8f99ab")
const STONE := Color("#9aa0ad")
const MOSS := Color("#6c7268")
const SHADE := Color("#4a4346")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("maiden", [
		[_gown, func(p: Vector3, _n: Vector3) -> Color:
			return GOWN_DEEP.lerp(GOWN, 0.5 + 0.5 * sin(p.z * 46.0 + sin(p.x * 5.0) * 2.0))],
		[_skin, func(p: Vector3, _n: Vector3) -> Color:
			# Olhos fechados: dois riscos de sombra.
			var lash := absf(p.x + 0.772) < 0.008 and absf(absf(p.z) - 0.034) < 0.02 and p.y > 0.9
			return SHADE if lash else SKIN],
		[_hair, func(p: Vector3, _n: Vector3) -> Color:
			return HAIR.darkened(0.22 + 0.22 * sin(p.z * 90.0 + p.x * 34.0))],
	], AABB(Vector3(-1.12, 0.58, -0.5), Vector3(2.2, 0.55, 1.0)), 0.017)
	_save("maiden_slab", [[_slab, func(p: Vector3, n: Vector3) -> Color:
		return STONE.darkened(0.15 + 0.1 * sin(p.x * 9.0 + p.y * 17.0)).lerp(MOSS, 0.6 * smoothstep(0.35, 0.0, p.y + n.y * 0.1))]],
			AABB(Vector3(-1.45, -0.05, -0.75), Vector3(2.9, 0.8, 1.5)), 0.05)


func _save(name: String, layers: Array, bounds: AABB, cell: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var brush: Callable
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				brush = layer[1]
		return brush.call(p, n)
	var mesh := S.simplified(S.build(sdf, bounds, cell, paint), KEEP)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Vestido comprido, de mangas longas, que cobre até os pés e cai na laje.
func _gown(p: Vector3) -> float:
	var d := S.limb(p, Vector3(-0.5, 0.76, 0), Vector3(-0.2, 0.75, 0), 0.135, 0.12)
	d = S.blend(d, S.limb(p, Vector3(-0.15, 0.75, 0), Vector3(0.75, 0.73, 0), 0.15, 0.13), 0.1)
	for side: float in [-1.0, 1.0]:
		d = S.blend(d, S.limb(p, Vector3(-0.54, 0.76, side * 0.15), Vector3(-0.32, 0.72, side * 0.26), 0.062, 0.055), 0.04)
		d = S.blend(d, S.limb(p, Vector3(-0.32, 0.72, side * 0.26), Vector3(-0.2, 0.87, side * 0.07), 0.055, 0.05), 0.02)
	# A barra se abre e escorre pela laje.
	var skirt := S.box(p, Vector3(0.42, 0.665, 0), Vector3(0.56, 0.035, 0.2 + 0.16 * smoothstep(-0.1, 0.9, p.x)), 0.03)
	d = S.blend(d, skirt, 0.09)
	return d + 0.007 * sin(p.z * 46.0 + sin(p.x * 5.0) * 2.0) * smoothstep(-0.25, 0.1, p.x)


func _skin(p: Vector3) -> float:
	var d := S.ball(p, Vector3(-0.76, 0.82, 0), Vector3(0.118, 0.1, 0.088))
	d = S.blend(d, S.limb(p, Vector3(-0.7, 0.79, 0), Vector3(-0.56, 0.78, 0), 0.05, 0.05), 0.03)
	# Nariz e queixo, que dão o perfil de quem dorme de rosto para o céu.
	d = S.blend(d, S.limb(p, Vector3(-0.765, 0.915, 0), Vector3(-0.735, 0.932, 0), 0.011, 0.014), 0.018)
	d = S.blend(d, S.ball(p, Vector3(-0.67, 0.875, 0), Vector3(0.03, 0.03, 0.034)), 0.03)
	# Mãos juntas sobre o peito.
	for side: float in [-1.0, 1.0]:
		d = minf(d, S.limb(p, Vector3(-0.21, 0.885, side * 0.065), Vector3(-0.3, 0.915, side * -0.015), 0.034, 0.026))
	return d


## Cabelo solto, aberto em volta da cabeça e dos ombros.
func _hair(p: Vector3) -> float:
	var d := S.ball(p, Vector3(-0.815, 0.785, 0), Vector3(0.115, 0.1, 0.122))
	for i in 11:
		var a := lerpf(-1.9, 1.9, i / 10.0)
		var from := Vector3(-0.83, 0.75, sin(a) * 0.09)
		var middle := Vector3(-0.83 - cos(a) * 0.19, 0.68, sin(a) * 0.26)
		var tip := middle + Vector3(0.1 + 0.14 * absf(sin(a)), -0.012, sin(a) * 0.1 + 0.03 * sin(i * 2.3))
		d = S.blend(d, S.limb(p, from, middle, 0.05, 0.036), 0.03)
		d = S.blend(d, S.limb(p, middle, tip, 0.036, 0.012), 0.02)
	return d + 0.004 * sin(p.z * 90.0 + p.x * 34.0)


func _slab(p: Vector3) -> float:
	var d := S.box(p, Vector3(0, 0.56, 0), Vector3(1.3, 0.085, 0.6), 0.03)
	d = minf(d, S.box(p, Vector3(0, 0.26, 0), Vector3(1.1, 0.26, 0.44), 0.04))
	d = minf(d, S.box(p, Vector3(0, 0.05, 0), Vector3(1.36, 0.08, 0.66), 0.03))
	return d + 0.01 * sin(p.x * 11.0) * sin(p.y * 13.0 + p.z * 9.0)
