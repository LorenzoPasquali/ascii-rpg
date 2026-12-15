extends RefCounted
## Inimigos comuns: gente que se perdeu quando o mundo escureceu. Cada parte
## nasce com a origem na sua junta, de frente para +Z.
##
## lost_1, o arrastado: curvado em trapos. lost_2, o ligeiro: magro e
## comprido, feito para andar quase de quatro. lost_3, o pesado: um bloco
## com restos de armadura.

const OUT := "res://enemies/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

## Menor parte dos triângulos originais que ainda serve.
const KEEP_PART := 0.2

const SKIN := Color("#bcb8ae")
const SKIN_DARK := Color("#85858a")
const RAG := Color("#969ba2")
const RAG_DARK := Color("#646b75")
const BAND := Color("#c4c1b5")
const ROPE := Color("#4a463f")
const WOOD := Color("#857c70")
const IRON := Color("#8d98a6")
const IRON_DARK := Color("#555f6d")
const BONE := Color("#d6d4ca")
const HAIR := Color("#3c424c")
const VOID := Color("#05060a")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("lost_1_torso", _hunched_torso(), _box(-0.36, -0.12, -0.32, 0.36, 0.64, 0.3), 0.019)
	_save("lost_1_head", _wrapped_head(), _box(-0.18, -0.12, -0.18, 0.18, 0.34, 0.22), 0.0145)
	_save("lost_1_rags", _rags(0.17, 0.5), _box(-0.36, -0.62, -0.34, 0.36, 0.06, 0.34), 0.019)
	_save("lost_1_arm", _upper_arm(0.3, 0.05, RAG), _box(-0.14, -0.38, -0.14, 0.14, 0.12, 0.14), 0.0165)
	_save("lost_1_forearm", _forearm(0.3, 0.036, 0.09), _box(-0.12, -0.5, -0.12, 0.12, 0.08, 0.14), 0.0145)
	_save("lost_1_thigh", _thigh(0.42, 0.07, RAG_DARK), _box(-0.15, -0.5, -0.15, 0.15, 0.12, 0.15), 0.018)
	_save("lost_1_shin", _shin(0.38, 0.048, true), _box(-0.13, -0.48, -0.13, 0.13, 0.1, 0.24), 0.0165)
	_save("lost_1_weapon", _club(), _box(-0.13, -0.13, -0.2, 0.13, 0.13, 1.0), 0.0165)

	_save("lost_2_torso", _starved_torso(), _box(-0.26, -0.12, -0.24, 0.26, 0.66, 0.22), 0.0165)
	_save("lost_2_head", _haired_head(), _box(-0.2, -0.3, -0.22, 0.2, 0.3, 0.24), 0.0145)
	_save("lost_2_arm", _upper_arm(0.34, 0.036, SKIN_DARK), _box(-0.12, -0.42, -0.12, 0.12, 0.1, 0.12), 0.0145)
	_save("lost_2_forearm", _forearm(0.36, 0.03, 0.2), _box(-0.16, -0.68, -0.12, 0.16, 0.08, 0.2), 0.0135)
	_save("lost_2_thigh", _thigh(0.4, 0.052, SKIN_DARK), _box(-0.13, -0.48, -0.13, 0.13, 0.1, 0.13), 0.0165)
	_save("lost_2_shin", _shin(0.4, 0.036, false), _box(-0.11, -0.5, -0.12, 0.11, 0.08, 0.26), 0.0145)

	_save("lost_3_torso", _armored_torso(), _box(-0.62, -0.16, -0.42, 0.62, 0.84, 0.44), 0.027)
	_save("lost_3_head", _riveted_helm(), _box(-0.2, -0.12, -0.2, 0.2, 0.36, 0.24), 0.0165)
	_save("lost_3_rags", _rags(0.27, 0.55), _box(-0.48, -0.68, -0.46, 0.48, 0.08, 0.46), 0.024)
	_save("lost_3_arm", _upper_arm(0.35, 0.1, RAG_DARK), _box(-0.2, -0.5, -0.2, 0.2, 0.16, 0.2), 0.021)
	_save("lost_3_forearm", _heavy_forearm(), _box(-0.17, -0.52, -0.17, 0.17, 0.12, 0.19), 0.0185)
	_save("lost_3_thigh", _thigh(0.42, 0.12, RAG_DARK), _box(-0.2, -0.52, -0.2, 0.2, 0.16, 0.2), 0.022)
	_save("lost_3_shin", _heavy_shin(), _box(-0.17, -0.54, -0.18, 0.17, 0.12, 0.28), 0.0205)
	_save("lost_3_weapon", _hammer(), _box(-0.27, -0.2, -0.5, 0.27, 0.2, 1.3), 0.021)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _save(name: String, layers: Array, bounds: AABB, cell: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = SKIN
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, 0.45)
	mesh = _simplified(mesh)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Menos triângulos com a mesma forma: usa o simplificador que a Godot tem
## para objetos distantes e guarda a versão de cerca de um terço.
func _simplified(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var full: int = arrays[Mesh.ARRAY_INDEX].size()
	var source := ImporterMesh.new()
	source.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	source.generate_lods(60.0, 0.0, [])
	var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in source.get_surface_lod_count(0):
		var lod := source.get_surface_lod_indices(0, i)
		if lod.size() >= full * KEEP_PART:
			best = lod
	# Só os vértices que sobraram.
	var tool := SurfaceTool.new()
	arrays[Mesh.ARRAY_INDEX] = best
	tool.create_from_arrays(arrays)
	tool.deindex()
	tool.index()
	return tool.commit()


# --- Tintas ---

## Pele suja: manchas largas e mais escura embaixo.
func _skin(p: Vector3, n: Vector3) -> Color:
	var stain := sin(p.x * 31.0 + sin(p.y * 23.0) * 2.0) * sin(p.y * 17.0 + p.z * 29.0)
	return SKIN.darkened(0.18 + 0.16 * stain - 0.12 * n.y)


func _iron(p: Vector3, _n: Vector3) -> Color:
	return IRON.darkened(0.14 + 0.16 * sin(p.y * 43.0 + p.x * 27.0) * sin(p.z * 39.0 + 1.0))


func _grain(p: Vector3, _n: Vector3) -> Color:
	return WOOD.darkened(0.2 + 0.2 * sin(p.z * 11.0 + sin(p.x * 60.0 + p.y * 50.0) * 1.5))


func _folds(p: Vector3, depth: float) -> float:
	return depth * sin(p.y * 38.0 + sin(atan2(p.x, p.z) * 3.0) * 2.0)


## Costelas marcadas sob a pele.
func _ribs(p: Vector3, low: float, high: float) -> float:
	var inside := smoothstep(low, low + 0.04, p.y) * smoothstep(high, high - 0.04, p.y)
	return 0.012 * inside * maxf(sin((p.y + absf(p.x) * 0.5) * 92.0), 0.0)


# --- Partes comuns ---

func _upper_arm(length: float, thick: float, sleeve: Color) -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), thick, thick * 0.76), _skin],
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var tube := S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), thick + 0.02, thick + 0.026), 0.012) + _folds(p, 0.005)
			return S.between(tube, p.y, -length * 0.66 + 0.05 * sin(a * 4.0), 0.1) * 0.8, sleeve],
	]


## Antebraço com faixas; `fingers` é o comprimento dos dedos.
func _forearm(length: float, thick: float, fingers: float) -> Array:
	var wrist := Vector3(0, -length + 0.04, 0.005)
	var palm := Vector3(0, -length - 0.02, 0.015)
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, wrist, thick * 1.15, thick * 0.8)
			d = S.blend(d, S.ball(p, Vector3(0, 0, -0.01), Vector3.ONE * thick * 1.3), 0.02)
			d = S.blend(d, S.ball(p, palm, Vector3(0.04, 0.046, 0.026)), 0.02)
			for finger in 4:
				var x := (finger - 1.5) * 0.021
				var knuckle := palm + Vector3(x * 1.5, -0.03 - fingers * 0.5, 0.02 + fingers * 0.16)
				d = S.blend(d, S.limb(p, palm + Vector3(x, -0.025, 0), knuckle, 0.0145, 0.0125), 0.008)
				d = S.blend(d, S.limb(p, knuckle, knuckle + Vector3(x * 0.3, -fingers * 0.5, 0.0), 0.0125, 0.0075), 0.004)
			return d, func(p: Vector3, n: Vector3) -> Color: return BONE if p.y < palm.y - 0.03 - fingers * 0.62 else _skin(p, n)],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 3:
				d = minf(d, S.ring(Vector3(p.x, p.y + p.x * 0.3, p.z), Vector3(0, -length * (0.34 + i * 0.16), 0.002), thick * 1.05, 0.012))
			return d, BAND],
	]


func _thigh(length: float, thick: float, cloth: Color) -> Array:
	return [[func(p: Vector3) -> float:
		return S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), thick, thick * 0.72) + _folds(p, 0.007),
		func(p: Vector3, _n: Vector3) -> Color: return cloth.darkened(0.12 + 0.12 * sin(p.y * 24.0 + p.x * 30.0))]]


## Canela e pé descalço numa peça só; com `wrapped`, enfaixada.
func _shin(length: float, thick: float, wrapped: bool) -> Array:
	var layers := [[func(p: Vector3) -> float:
		var d := S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), thick, thick * 0.66)
		d = S.blend(d, S.ball(p, Vector3(0, 0, 0.012), Vector3.ONE * thick * 1.15), 0.02)
		d = S.blend(d, S.limb(p, Vector3(0, -length - 0.025, -0.02), Vector3(0, -length - 0.04, 0.12), 0.034, 0.028), 0.02)
		for toe in 3:
			d = S.blend(d, S.limb(p, Vector3((toe - 1) * 0.022, -length - 0.042, 0.12), Vector3((toe - 1) * 0.032, -length - 0.05, 0.185), 0.016, 0.01), 0.008)
		return maxf(d, -length - 0.07 - p.y), _skin]]
	if wrapped:
		layers.append([func(p: Vector3) -> float:
			var d := INF
			for i in 5:
				d = minf(d, S.ring(Vector3(p.x, p.y + p.z * (0.3 if i % 2 == 0 else -0.25), p.z), Vector3(0, -0.1 - i * 0.06, 0), lerpf(thick, thick * 0.74, i / 4.0), 0.0145))
			return d, BAND])
	return layers


## Trapos na cintura, em tiras de tamanhos diferentes.
func _rags(radius: float, length: float) -> Array:
	return [
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var down := clampf(-p.y / length, 0.0, 1.0)
			var r := lerpf(radius, radius * 1.5, down) + 0.022 * down * sin(a * 8.0)
			var hem := -length + 0.2 * pow(absf(sin(a * 3.0 + 0.7)), 3.0) + 0.07 * absf(sin(a * 9.0))
			return S.between(S.shell(Vector2(p.x, p.z * 1.12).length() - r, 0.021 if radius < 0.2 else 0.027), p.y, hem, 0.03) * 0.7,
			func(p: Vector3, _n: Vector3) -> Color:
				var down := clampf(-p.y / length, 0.0, 1.0)
				return Color(RAG.darkened(0.25 + 0.2 * sin(atan2(p.x, p.z) * 8.0)), 1.0 - 0.5 * down)],
		[func(p: Vector3) -> float: return S.ring(Vector3(p.x, p.y, p.z * 1.12), Vector3(0, 0.005, 0), radius + 0.012, 0.022), ROPE],
	]


# --- lost_1, o arrastado ---

## Costas em corcova, peito fundo e um xale rasgado.
func _hunched_torso() -> Array:
	var body := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3(0, -0.02, 0), Vector3(0, 0.22, -0.03), 0.13, 0.14)
		d = S.blend(d, S.ball(p, Vector3(0, 0.36, -0.05), Vector3(0.19, 0.18, 0.155)), 0.08)
		return S.blend(d, S.limb(p, Vector3(-0.2, 0.43, -0.01), Vector3(0.2, 0.43, -0.01), 0.07, 0.07), 0.06)
	return [
		[func(p: Vector3) -> float: return body.call(p) - _ribs(p, 0.14, 0.4), _skin],
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var hem := 0.2 + 0.13 * sin(a * 2.0 + 0.6) + 0.05 * absf(sin(a * 7.0))
			return S.between(S.shell(body.call(p) - 0.03 + 0.011 * sin(a * 11.0 + p.y * 9.0), 0.021), p.y, hem, 0.56) * 0.7,
			func(p: Vector3, _n: Vector3) -> Color: return RAG.darkened(0.2 + 0.22 * sin(atan2(p.x, p.z) * 11.0 + p.y * 9.0))],
		[func(p: Vector3) -> float: return S.ring(Vector3(p.x * 0.85, p.y - p.x * 0.2, p.z), Vector3(0, 0.1, -0.015), 0.15, 0.019), ROPE],
		# Vértebras que furam o xale.
		[func(p: Vector3) -> float:
			var d := INF
			for i in 5:
				d = minf(d, S.ball(p, Vector3(0, 0.2 + i * 0.075, -0.19 - 0.035 * sin(i * 0.8)), Vector3(0.023, 0.026, 0.04)))
			return d, BONE],
	]


## Cabeça enrolada em pano, com uma fresta escura onde era o rosto.
func _wrapped_head() -> Array:
	var skull := func(p: Vector3) -> float:
		return S.blend(S.ball(p, Vector3(0, 0.13, 0.0), Vector3(0.105, 0.13, 0.125)), S.ball(p, Vector3(0, 0.04, 0.05), Vector3(0.066, 0.075, 0.07)), 0.05)
	return [
		[func(p: Vector3) -> float:
			var turn := p.y * 1.0 + p.x * 0.35 * sin(p.y * 13.0)
			var d: float = skull.call(p) - 0.008 * absf(sin(turn * 52.0))
			return S.carve(d, S.box(p, Vector3(0.005, 0.125, 0.13), Vector3(0.075, 0.02, 0.06), 0.008)),
			func(p: Vector3, n: Vector3) -> Color:
				if absf(p.y - 0.125) < 0.024 and n.z > -0.2 and p.z > 0.05 and absf(p.x) < 0.08:
					return VOID
				return BAND.darkened(0.12 + 0.3 * pow(absf(cos((p.y + p.x * 0.35 * sin(p.y * 13.0)) * 52.0)), 4.0))],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, -0.07, -0.02), Vector3(0, 0.05, 0.0), 0.05, 0.05), _skin],
		# Ponta solta da faixa.
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0.06, 0.1, -0.11), Vector3(0.1, -0.09, -0.15), 0.019, 0.01), BAND],
	]


## Pedaço de viga com pregos.
func _club() -> Array:
	return [
		[func(p: Vector3) -> float:
			var t := clampf((p.z + 0.16) / 1.1, 0.0, 1.0)
			var d := S.box(p, Vector3(0.01 * sin(p.z * 7.0), 0, 0.38), Vector3(0.026 + 0.04 * t, 0.022 + 0.028 * t, 0.53), 0.012)
			return (d + 0.012 * maxf(sin(p.z * 60.0 + p.x * 90.0), 0.0) * smoothstep(0.82, 0.92, p.z)) * 0.85, _grain],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 4:
				var side := 1.0 if i % 2 == 0 else -1.0
				d = minf(d, S.limb(p, Vector3(0, 0, 0.56 + i * 0.09), Vector3(side * 0.105, 0.03, 0.58 + i * 0.09), 0.0135, 0.008))
			return d, IRON],
		[func(p: Vector3) -> float: return S.between(Vector2(p.x, p.y).length() - 0.042, p.z, -0.07, 0.08), ROPE],
	]


# --- lost_2, o ligeiro ---

## Só costela e espinha, com a barriga funda.
func _starved_torso() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0.0, 0), Vector3(0.12, 0.085, 0.095))
			d = S.blend(d, S.limb(p, Vector3(0, 0.02, -0.02), Vector3(0, 0.26, -0.04), 0.06, 0.07), 0.05)
			d = S.blend(d, S.ball(p, Vector3(0, 0.38, -0.01), Vector3(0.145, 0.17, 0.115)), 0.06)
			d = S.blend(d, S.limb(p, Vector3(-0.18, 0.49, 0), Vector3(0.18, 0.49, 0), 0.042, 0.042), 0.04)
			return d - _ribs(p, 0.22, 0.48) * 1.25, _skin],
		# Espinha em serra, a marca deste tipo visto de cima.
		[func(p: Vector3) -> float:
			var d := INF
			for i in 8:
				var at := Vector3(0, 0.05 + i * 0.066, -0.07 - 0.045 * sin(i * 0.45))
				d = minf(d, S.limb(p, at, at + Vector3(0, 0.02, -0.065 - 0.02 * sin(i * 0.5)), 0.022, 0.009))
			return d, BONE],
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var tube := S.shell(Vector2(p.x * 0.8, p.z).length() - 0.108, 0.0145) + 0.005 * sin(a * 9.0)
			return S.between(tube, p.y, -0.1 + 0.05 * sin(a * 5.0), 0.035) * 0.75, RAG_DARK],
	]


## Crânio comprido, boca aberta e cabelo escorrido sobre o rosto.
func _haired_head() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.blend(S.ball(p, Vector3(0, 0.11, -0.01), Vector3(0.088, 0.115, 0.115)), S.ball(p, Vector3(0, 0.02, 0.06), Vector3(0.056, 0.085, 0.066)), 0.05)
			for side: float in [-1.0, 1.0]:
				d = S.carve(d, S.ball(p, Vector3(side * 0.036, 0.095, 0.105), Vector3(0.024, 0.022, 0.03)))
			d = S.carve(d, S.ball(p, Vector3(0, -0.005, 0.125), Vector3(0.03, 0.042, 0.04)))
			return S.blend(d, S.limb(p, Vector3(0, -0.08, -0.03), Vector3(0, 0.04, -0.02), 0.036, 0.04), 0.03),
			func(p: Vector3, n: Vector3) -> Color:
				var hole := minf(Vector2(absf(p.x) - 0.036, p.y - 0.095).length() - 0.023, Vector2(p.x, (p.y + 0.005) * 0.7).length() - 0.029)
				return VOID if hole < 0.0 and p.z > 0.06 else _skin(p, n).lightened(0.12)],
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0.14, -0.03), Vector3(0.098, 0.1, 0.115))
			d = maxf(d, 0.1 - p.y + p.z * 0.5)
			for i in 9:
				var a := lerpf(-2.6, 2.6, i / 8.0)
				var root := Vector3(sin(a) * 0.085, 0.15, -cos(a) * 0.1 - 0.02)
				var drop := 0.26 + 0.08 * sin(i * 2.3)
				d = minf(d, S.limb(p, root, root + Vector3(sin(a) * 0.05, -drop, -cos(a) * 0.04), 0.024, 0.007))
			return d, func(p: Vector3, _n: Vector3) -> Color: return Color(HAIR.lightened(0.16 * maxf(sin(p.x * 120.0 + p.z * 90.0), 0.0)), 1.0 - 0.6 * clampf(0.1 - p.y, 0.0, 0.3) / 0.3)],
	]


# --- lost_3, o pesado ---

## Peitoral amassado sobre um corpo inchado, uma ombreira só e correntes.
func _armored_torso() -> Array:
	var body := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.1, 0.01), Vector3(0.27, 0.22, 0.24))
		d = S.blend(d, S.ball(p, Vector3(0, 0.42, -0.02), Vector3(0.34, 0.28, 0.25)), 0.12)
		return S.blend(d, S.limb(p, Vector3(-0.34, 0.56, 0), Vector3(0.34, 0.56, 0), 0.13, 0.13), 0.08)
	return [
		[body, _skin],
		[func(p: Vector3) -> float:
			var d := S.shell(body.call(p) - 0.03, 0.02)
			d = maxf(d, 0.02 - p.z)
			# Quilha no meio e um rombo na barriga.
			d -= 0.022 * maxf(1.0 - absf(p.x) / 0.035, 0.0)
			d = S.carve(d, S.ball(p, Vector3(0.15, 0.17, 0.24), Vector3(0.085, 0.07, 0.12)))
			return S.between(d, p.y, 0.08 + 0.05 * absf(p.x) * 3.0, 0.6) * 0.85, _iron],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 3:
				var at := Vector3(-0.4 - i * 0.02, 0.63 - i * 0.075, 0)
				d = minf(d, S.between(S.ball(p, at, Vector3(0.19 - i * 0.012, 0.14, 0.2 - i * 0.012)), p.y, at.y - 0.035, at.y + 0.2))
			return d, _iron],
		[func(p: Vector3) -> float:
			var d := INF
			for spike in 3:
				var z := (spike - 1) * 0.11
				d = minf(d, S.limb(p, Vector3(-0.42, 0.72, z), Vector3(-0.49, 0.83, z * 1.3), 0.034, 0.012))
			return d, IRON_DARK],
		# Corrente que cruza o peito, elo a elo.
		[func(p: Vector3) -> float:
			var along := (p.x * 0.8 + p.y * 0.6)
			var across := absf(p.x * 0.6 - p.y * 0.8 + 0.31) - 0.0
			var link := absf(fposmod(along, 0.075) - 0.0375) - 0.027
			return maxf(maxf(maxf(across - 0.03, link), absf(body.call(p) - 0.065) - 0.022), 0.04 - p.z) * 0.8, IRON_DARK],
		# Costas: correias que seguram o peitoral e ferros fincados na corcunda.
		[func(p: Vector3) -> float:
			var strap := minf(absf(p.x * 0.75 + p.y * 0.66 - 0.26), absf(p.x * -0.75 + p.y * 0.66 - 0.26)) - 0.032
			strap = minf(strap, absf(p.y - 0.14) - 0.035)
			return maxf(maxf(strap, absf(body.call(p) - 0.01) - 0.022), p.z - 0.03) * 0.85, ROPE],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 5:
				var at := Vector3(0.16 * sin(i * 2.4), 0.3 + i * 0.065, -0.2)
				d = minf(d, S.limb(p, at, at + Vector3(0.07 * sin(i * 1.9), 0.1, -0.17), 0.026, 0.012))
			return d, IRON_DARK],
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var fur := S.ring(Vector3(p.x * 0.8, p.y - 0.64, p.z), Vector3.ZERO, 0.22, 0.07)
			return (fur + 0.02 * sin(a * 17.0) * sin(p.y * 40.0 + a * 5.0)) * 0.7, RAG_DARK],
	]


## Elmo fechado a rebites, com grades no lugar dos olhos.
func _riveted_helm() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := maxf(Vector2(p.x, p.z * 0.92).length() - lerpf(0.15, 0.135, clampf(p.y / 0.28, 0.0, 1.0)), absf(p.y - 0.1) - 0.15)
			d = S.blend(d, S.ball(p, Vector3(0, 0.23, 0), Vector3(0.137, 0.075, 0.148)), 0.015)
			d = S.carve(d, S.box(p, Vector3(0, 0.14, 0.17), Vector3(0.095, 0.025, 0.07), 0.004))
			# Amassado de pancada.
			return S.carve(d, S.ball(p, Vector3(0.17, 0.24, 0.07), Vector3(0.08, 0.08, 0.09))) * 0.9,
			func(p: Vector3, n: Vector3) -> Color: return VOID if absf(p.y - 0.14) < 0.029 and p.z > 0.06 and absf(p.x) < 0.098 else _iron(p, n)],
		[func(p: Vector3) -> float:
			var d := S.box(p, Vector3(0, 0.09, 0.152), Vector3(0.016, 0.15, 0.014), 0.004)
			for side: float in [-1.0, 1.0]:
				d = minf(d, S.box(p, Vector3(side * 0.05, 0.14, 0.147), Vector3(0.0105, 0.035, 0.013), 0.003))
			return minf(d, S.ring(Vector3(p.x, p.y, p.z * 0.92), Vector3(0, -0.035, 0), 0.15, 0.019)), IRON_DARK],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 5:
				for side: float in [-1.0, 1.0]:
					d = minf(d, S.ball(p, Vector3(side * 0.1, -0.01 + (i % 3) * 0.045, 0.117 - 0.02 * (i / 3)), Vector3.ONE * 0.0155))
			return d, BONE],
	]


func _heavy_forearm() -> Array:
	var fist := Vector3(0, -0.4, 0.015)
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.34, 0), 0.092, 0.07), _skin],
		[func(p: Vector3) -> float:
			var d := S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -0.34, 0), 0.108, 0.084), 0.015)
			return S.between(d - 0.012 * maxf(1.0 - absf(p.x) / 0.025, 0.0), p.y, -0.31, -0.06), _iron],
		[func(p: Vector3) -> float:
			var d := S.ball(p, fist, Vector3(0.075, 0.08, 0.08))
			for finger in 4:
				var z := fist.z + (finger - 1.5) * 0.037
				d = S.blend(d, S.limb(p, Vector3(-0.065, -0.4, z), Vector3(0.045, -0.46, z), 0.025, 0.022), 0.01)
			return d, _skin],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, -0.06, 0), 0.108, 0.02), S.ring(p, Vector3(0, -0.31, 0), 0.088, 0.019)), IRON_DARK],
	]


func _heavy_shin() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.09, 0.07), RAG_DARK],
		[func(p: Vector3) -> float:
			var d := S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.106, 0.086), 0.016)
			d = maxf(d, -0.01 - p.z) - 0.02 * maxf(1.0 - absf(p.x) / 0.03, 0.0)
			return S.between(d, p.y, -0.38, -0.02), _iron],
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0.0, 0.04), Vector3(0.1, 0.105, 0.085)), _iron],
		[func(p: Vector3) -> float:
			var d := S.blend(S.ball(p, Vector3(0, -0.43, 0.0), Vector3(0.088, 0.07, 0.1)), S.ball(p, Vector3(0, -0.455, 0.12), Vector3(0.08, 0.05, 0.1)), 0.04)
			return maxf(d, -0.5 - p.y), IRON_DARK],
	]


## Marreta: bloco de pedra cintado de ferro num cabo comprido.
func _hammer() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.42), Vector3(0, 0, 1.2), 0.03, 0.034), _grain],
		[func(p: Vector3) -> float:
			var d := S.box(p, Vector3(0, 0, 1.06), Vector3(0.225, 0.135, 0.135), 0.03)
			return d + 0.013 * sin(p.x * 31.0 + p.y * 17.0) * sin(p.z * 27.0 + p.y * 23.0),
			func(p: Vector3, _n: Vector3) -> Color: return Color("#8b8f97").darkened(0.15 + 0.2 * sin(p.x * 31.0 + p.y * 17.0) * sin(p.z * 27.0))],
		[func(p: Vector3) -> float:
			var d := INF
			for x: float in [-0.13, 0.13]:
				d = minf(d, S.box(p, Vector3(x, 0, 1.06), Vector3(0.024, 0.15, 0.15), 0.008))
			return d, IRON_DARK],
		[func(p: Vector3) -> float: return S.between(Vector2(p.x, p.y).length() - 0.044, p.z, -0.12, 0.12), ROPE],
	]
