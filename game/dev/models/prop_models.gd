extends RefCounted
## Peças de cenário. A origem fica no chão, no meio da peça; a frente é +Z.

const OUT := "res://world/props/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

const STONE := Color("#b4b9c8")
const MOSS := Color("#6f8a72")
const ROCK := Color("#c3cad6")
const BARK := Color("#a3978a")
const LEAF := Color("#8fd0a4")
const LEAF_DEEP := Color("#4a8468")
## Quanto do balanço do vento as folhas pegam.
const LEAF_SWAY := 0.7
const MORTAR := Color("#16181f")

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Blocos da peça que está sendo montada.
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 3
	_noise.frequency = 1.0
	_rock("rock_a", 11, Vector3(1.0, 0.75, 0.85))
	_rock("rock_b", 23, Vector3(1.5, 1.2, 1.15))
	_rock("rock_c", 37, Vector3(0.6, 0.42, 0.5))
	_bush("bush_a", 5, 0.75)
	_bush("bush_b", 9, 0.5)
	_tree()
	_dead_tree()
	_stump()
	_column("column", 3.2, 3)
	_column("column_broken", 1.5, 8)
	_wall("wall_straight", 101, false)
	_wall("wall_broken", 202, true)
	_tower()
	_gate()


func _save(name: String, mesh: ArrayMesh) -> void:
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.get_faces().size() / 3, " triângulos")


func _grain(p: Vector3, scale: float) -> float:
	return _noise.get_noise_3dv(p * scale)


# --- Natureza ---

## Pedra lascada: bola cortada por planos e comida por ruído.
func _rock(name: String, rock_seed: int, size: Vector3) -> void:
	_rng.seed = rock_seed
	_noise.seed = rock_seed
	var cuts: Array[Plane] = []
	for i in 9:
		var n := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 1), _rng.randf_range(-1, 1)).normalized()
		cuts.append(Plane(n, _rng.randf_range(0.6, 0.86)))
	var shape := func(p: Vector3) -> float:
		var q := (p - Vector3(0, size.y * 0.35, 0)) / size
		var d := q.length() - 1.0
		for cut in cuts:
			d = -S.blend(-d, -cut.distance_to(q), 0.06)
		d += _grain(p, 1.4) * 0.09 + _grain(p, 4.0) * 0.035
		return maxf(d * size.y, -0.1 - p.y)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var tone := 0.8 + _grain(p, 2.6) * 0.7 + n.y * 0.2
		var crack := smoothstep(0.0, 0.09, absf(_grain(p + Vector3.ONE * 9.0, 1.1)))
		var mossy := smoothstep(0.1, 0.5, _grain(p, 1.0) + n.y * 0.35 - 0.1)
		return _tint(ROCK.lerp(MOSS, mossy * 0.6), tone * lerpf(0.45, 1.0, crack) * _foot(p.y))
	var half := size * 1.12
	_save(name, S.build(shape, AABB(Vector3(-half.x, -0.2, -half.z), Vector3(half.x * 2, half.y * 1.5 + 0.2, half.z * 2)), size.x * 0.075, paint))


## Escurece perto do chão, onde a luz do céu não chega.
func _foot(y: float) -> float:
	return lerpf(0.4, 1.0, smoothstep(-0.05, 0.55, y))


func _tint(color: Color, tone: float) -> Color:
	return Color(clampf(color.r * tone, 0, 1), clampf(color.g * tone, 0, 1), clampf(color.b * tone, 0, 1), color.a)


func _leaves(p: Vector3, blobs: Array[Vector4]) -> float:
	var d := 100.0
	for b in blobs:
		d = S.blend(d, p.distance_to(Vector3(b.x, b.y, b.z)) - b.w, 0.12)
	# Folhagem: ruído fundo e miúdo, com vãos.
	return (d + absf(_grain(p, 2.2)) * 0.3 + _grain(p, 6.0) * 0.12 - 0.08) * 0.6


func _paint_leaves(p: Vector3, n: Vector3) -> Color:
	var tone := 0.75 + _grain(p, 5.0) * 0.8 + maxf(n.y, 0.0) * 0.35
	var color := LEAF_DEEP.lerp(LEAF, clampf(n.y * 0.6 + 0.5 + _grain(p, 1.5) * 0.4, 0.0, 1.0))
	return _tint(Color(color, 1.0 - LEAF_SWAY), tone)


func _bush(name: String, bush_seed: int, radius: float) -> void:
	_rng.seed = bush_seed
	_noise.seed = bush_seed
	var blobs: Array[Vector4] = [Vector4(0, radius * 0.6, 0, radius * 0.75)]
	for i in 6:
		var a := TAU * i / 6.0 + _rng.randf()
		var r := radius * _rng.randf_range(0.4, 0.62)
		blobs.append(Vector4(cos(a) * radius * 0.75, r * _rng.randf_range(0.5, 1.0), sin(a) * radius * 0.65, r))
	var reach := radius * 1.6
	_save(name, S.build(func(p: Vector3) -> float: return maxf(_leaves(p, blobs), -p.y - 0.05),
			AABB(Vector3(-reach, -0.1, -reach), Vector3(reach * 2, radius * 1.8 + 0.1, reach * 2)), radius * 0.1,
			func(p: Vector3, n: Vector3) -> Color: return _tint(_paint_leaves(p, n), _foot(p.y))))


## Tronco torto: uma fila de galhos que afinam, com raízes abertas.
func _trunk(p: Vector3, limbs: Array) -> float:
	var d := 100.0
	for l: Array in limbs:
		d = S.blend(d, S.limb(p, l[0], l[1], l[2], l[3]), 0.1)
	# Casca: sulcos que acompanham a altura.
	return (d + 0.035 * absf(_grain(Vector3(p.x * 3.0, p.y * 0.6, p.z * 3.0), 1.6)) + _grain(p, 3.0) * 0.02) * 0.85


func _roots(limbs: Array, base: float, count: int) -> void:
	for i in count:
		var a := TAU * i / count + _rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		limbs.append([Vector3(0, 0.35, 0) + out * base * 0.5, out * base * _rng.randf_range(2.4, 3.4) - Vector3(0, 0.06, 0), base * 0.55, 0.05])


func _paint_bark(p: Vector3, n: Vector3) -> Color:
	var groove := smoothstep(0.0, 0.22, absf(_grain(Vector3(p.x * 3.0, p.y * 0.6, p.z * 3.0), 1.6)))
	var mossy := smoothstep(0.2, 0.6, _grain(p, 0.9) - p.y * 0.12 + n.y * 0.2)
	return _tint(BARK.lerp(MOSS, mossy * 0.5), (0.5 + groove * 0.6) * _foot(p.y + 0.1))


func _tree() -> void:
	_rng.seed = 41
	_noise.seed = 41
	var limbs := [
		[Vector3(0, -0.1, 0), Vector3(0.12, 1.3, 0.05), 0.34, 0.24],
		[Vector3(0.12, 1.3, 0.05), Vector3(-0.1, 2.7, -0.1), 0.24, 0.18],
		[Vector3(-0.1, 2.7, -0.1), Vector3(0.15, 4.0, -0.2), 0.18, 0.1],
		[Vector3(0.0, 2.2, 0.0), Vector3(1.2, 3.4, 0.3), 0.13, 0.06],
		[Vector3(-0.1, 2.7, -0.1), Vector3(-1.2, 3.7, -0.3), 0.13, 0.06],
	]
	_roots(limbs, 0.34, 6)
	_save("tree_a_trunk", S.build(func(p: Vector3) -> float: return maxf(_trunk(p, limbs), -p.y - 0.1),
			AABB(Vector3(-1.7, -0.15, -1.3), Vector3(3.4, 4.4, 2.6)), 0.085, _paint_bark))
	var blobs: Array[Vector4] = [
		Vector4(0.1, 4.3, -0.2, 0.95), Vector4(1.25, 3.7, 0.3, 0.7), Vector4(-1.25, 3.95, -0.3, 0.75),
		Vector4(0.5, 4.2, -1.0, 0.6), Vector4(-0.4, 4.1, 0.75, 0.6), Vector4(0.7, 4.8, 0.2, 0.55),
	]
	_save("tree_a_leaves", S.build(_leaves.bind(blobs), AABB(Vector3(-2.3, 2.7, -2.0), Vector3(4.6, 3.0, 4.0)), 0.125, _paint_leaves))


func _dead_tree() -> void:
	_rng.seed = 77
	_noise.seed = 77
	var limbs := [
		[Vector3(0, -0.1, 0), Vector3(-0.18, 1.1, 0.1), 0.32, 0.24],
		[Vector3(-0.18, 1.1, 0.1), Vector3(0.12, 2.2, -0.05), 0.24, 0.16],
		[Vector3(0.12, 2.2, -0.05), Vector3(0.0, 3.5, 0.25), 0.16, 0.05],
		[Vector3(-0.1, 1.4, 0.05), Vector3(-1.0, 2.3, 0.4), 0.13, 0.08],
		[Vector3(-1.0, 2.3, 0.4), Vector3(-1.25, 3.2, 0.1), 0.08, 0.025],
		[Vector3(-1.0, 2.3, 0.4), Vector3(-1.8, 2.5, 0.7), 0.06, 0.02],
		[Vector3(0.1, 2.1, 0.0), Vector3(1.0, 2.8, -0.4), 0.12, 0.07],
		[Vector3(1.0, 2.8, -0.4), Vector3(1.7, 2.75, -0.2), 0.06, 0.02],
		[Vector3(1.0, 2.8, -0.4), Vector3(1.2, 3.6, -0.7), 0.06, 0.02],
		[Vector3(0.05, 2.9, 0.1), Vector3(0.6, 3.7, 0.6), 0.07, 0.02],
	]
	_roots(limbs, 0.32, 5)
	_save("tree_dead", S.build(func(p: Vector3) -> float: return maxf(_trunk(p, limbs), -p.y - 0.1),
			AABB(Vector3(-2.0, -0.15, -1.3), Vector3(4.0, 4.1, 2.6)), 0.065, _paint_bark))


func _stump() -> void:
	_rng.seed = 13
	_noise.seed = 13
	var limbs := [[Vector3(0, -0.1, 0), Vector3(0.03, 0.8, 0), 0.4, 0.33]]
	_roots(limbs, 0.38, 6)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		if n.y > 0.75 and p.y > 0.4:
			var rings := 0.75 + 0.3 * sin(Vector2(p.x, p.z).length() * 55.0 + _grain(p, 3.0) * 4.0)
			return _tint(Color("#cfc3b0"), rings)
		return _paint_bark(p, n)
	_save("stump", S.build(func(p: Vector3) -> float: return maxf(_trunk(p, limbs), maxf(-p.y - 0.1, p.y - 0.52 - p.x * 0.16 - _grain(p, 2.0) * 0.06)),
			AABB(Vector3(-1.3, -0.15, -1.3), Vector3(2.6, 1.0, 2.6)), 0.06, paint))


# --- Construções ---

## Coluna em tambores, com caneluras; a quebrada termina em lasca.
func _column(name: String, height: float, column_seed: int) -> void:
	_noise.seed = column_seed
	var broken := name.ends_with("broken")
	var shape := func(p: Vector3) -> float:
		var round_part := Vector2(p.x, p.z).length()
		var flutes := 0.028 * absf(sin(atan2(p.x, p.z) * 7.0))
		var drum := absf(fposmod(p.y + 0.35, 0.8) - 0.4)
		var d := round_part - 0.36 + flutes + 0.025 * smoothstep(0.35, 0.4, drum) + _grain(p, 2.0) * 0.05
		d = minf(d, S.box(p, Vector3(0, 0.12, 0), Vector3(0.52, 0.14, 0.52), 0.04))
		if broken:
			return maxf(d, p.y - height - p.x * 0.5 - _grain(p, 1.5) * 0.35)
		d = minf(d, S.box(p, Vector3(0, height - 0.1, 0), Vector3(0.5, 0.12, 0.5), 0.04))
		return maxf(d, p.y - height)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var mossy := smoothstep(0.1, 0.5, _grain(p, 1.2) - p.y * 0.1)
		return _tint(STONE.lerp(MOSS, mossy * 0.6), (0.85 + _grain(p, 3.0) * 0.4 + n.y * 0.1) * _foot(p.y))
	_save(name, S.build(shape, AABB(Vector3(-0.62, -0.1, -0.62), Vector3(1.24, height + 0.5, 1.24)), 0.062, paint))


func _begin_blocks(block_seed: int) -> void:
	_rng.seed = block_seed
	_noise.seed = block_seed
	_vertices.clear()
	_normals.clear()
	_colors.clear()


func _end_blocks(name: String) -> void:
	_save(name, S.make_mesh(_vertices, _normals, _colors))


## Um bloco de pedra: caixa com cantos um pouco tortos e tom próprio.
func _block(place: Transform3D, size: Vector3, color := STONE) -> void:
	var tone := _rng.randf_range(0.62, 1.08)
	var corner := func(x: int, y: int, z: int) -> Vector3:
		return place * (Vector3(x - 0.5, y - 0.5, z - 0.5) * size)
	var corners: Array[Vector3] = []
	for i in 8:
		var wobble := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 0.018
		corners.append(corner.call(i & 1, (i >> 1) & 1, (i >> 2) & 1) + wobble)
	var mossy := smoothstep(0.15, 0.5, _grain(place.origin, 0.6) + 0.25 - place.origin.y * 0.12)
	var tinted := color.lerp(MOSS, mossy * 0.55)
	for face: Array in [[0, 4, 6, 2], [5, 1, 3, 7], [0, 1, 5, 4], [2, 6, 7, 3], [1, 0, 2, 3], [4, 5, 7, 6]]:
		var a: Vector3 = corners[face[0]]
		var b: Vector3 = corners[face[1]]
		var c: Vector3 = corners[face[2]]
		var d: Vector3 = corners[face[3]]
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot((a + c) * 0.5 - place.origin) < 0.0:
			normal = -normal
		# A Godot desenha a face vista no sentido do relógio.
		var order := [a, c, b, a, d, c] if (b - a).cross(c - a).dot(normal) > 0.0 else [a, b, c, a, c, d]
		for v: Vector3 in order:
			_vertices.append(v)
			_normals.append(normal)
			var grain := 1.0 + _grain(v, 1.7) * 0.35
			_colors.append(_tint(tinted, tone * grain * lerpf(0.45, 1.0, smoothstep(0.0, 0.9, v.y))))


## Fiadas de blocos desencontrados entre x0 e x1. `keep` decide, pelo centro
## do bloco, se ele existe.
func _courses(x0: float, x1: float, height: float, thick: float, keep: Callable) -> void:
	var course := 0.4
	for row in ceili(height / course):
		var y := (row + 0.5) * course
		var x := x0 - (0.3 if row % 2 == 1 else 0.0)
		while x < x1:
			var width := _rng.randf_range(0.5, 0.85)
			var from := maxf(x, x0)
			var to := minf(x + width, x1)
			x += width
			if to - from < 0.12:
				continue
			var center := Vector3((from + to) * 0.5, y, 0)
			if not keep.call(center):
				continue
			var depth := thick + _rng.randf_range(-0.05, 0.09)
			_block(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.02, 0.02)), center), Vector3(to - from - 0.035, course - 0.03, depth))


func _rubble(count: int, center: Vector3, spread: Vector3) -> void:
	for i in count:
		var at := center + Vector3(_rng.randf_range(-1, 1) * spread.x, 0, _rng.randf_range(-1, 1) * spread.z)
		var size := Vector3(_rng.randf_range(0.25, 0.6), _rng.randf_range(0.2, 0.34), _rng.randf_range(0.25, 0.45))
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)))
		_block(Transform3D(turn, at + Vector3.UP * size.y * 0.35), size)


## Muralha de 4 m: miolo escuro (a junta), blocos por fora e ameias.
func _wall(name: String, wall_seed: int, broken: bool) -> void:
	_begin_blocks(wall_seed)
	var height := 3.2
	var top := func(x: float) -> float:
		return lerpf(3.4, 0.7, smoothstep(-1.6, 1.8, x)) + _grain(Vector3(x, 0, 0), 1.3) * 0.7 if broken else height
	_courses(-2.0, 2.0, height, 0.8, func(c: Vector3) -> bool: return c.y < top.call(c.x))
	for i in 8:
		var x := -1.75 + i * 0.5
		var h := minf(top.call(x) - 0.25, height - 0.1)
		if h > 0.2:
			_block(Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5, 0)), Vector3(0.5, h, 0.66), MORTAR)
	if broken:
		_rubble(12, Vector3(0.9, 0, 0.2), Vector3(1.4, 0, 1.0))
	else:
		# Beiral saliente e ameias.
		_courses_at(height, 0.22, -2.0, 2.0, 1.02)
		for x: float in [-1.5, 0.5]:
			for k in 2:
				_block(Transform3D(Basis.IDENTITY, Vector3(x + k * 0.52, height + 0.22 + 0.33, 0)), Vector3(0.5, 0.62, 0.78))
	_end_blocks(name)


func _courses_at(y: float, course: float, x0: float, x1: float, thick: float) -> void:
	var x := x0
	while x < x1 - 0.05:
		var width := minf(_rng.randf_range(0.6, 0.95), x1 - x)
		_block(Transform3D(Basis.IDENTITY, Vector3(x + width * 0.5, y + course * 0.5, 0)), Vector3(width - 0.03, course - 0.02, thick))
		x += width


## Torre redonda de 1,9 m de raio, desmoronada de um lado.
func _tower() -> void:
	_begin_blocks(303)
	var radius := 1.75
	var course := 0.42
	var count := 15
	for row in 13:
		var y := (row + 0.5) * course
		for i in count:
			var a := TAU * (i + (0.5 if row % 2 == 1 else 0.0)) / count
			var top := 5.2 - 2.3 * smoothstep(0.2, 1.0, cos(a - 0.9)) + _grain(Vector3(cos(a), 0, sin(a)), 1.2) * 0.5
			if y > top:
				continue
			# Seteira: uma fresta vertical virada para a frente.
			if absf(wrapf(a, -PI, PI)) < 0.12 and y > 2.2 and y < 3.4:
				continue
			var out := Vector3(sin(a), 0, cos(a))
			var width := TAU * radius / count - 0.03
			_block(Transform3D(Basis(Vector3.UP, a), out * (radius + _rng.randf_range(-0.04, 0.06)) + Vector3.UP * y), Vector3(width, course - 0.03, 0.5))
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		_block(Transform3D(Basis(Vector3.UP, a), out * (radius - 0.2) + Vector3.UP * 1.35), Vector3(1.4, 2.7, 0.3), MORTAR)
	# Anel saliente na base e entulho do lado caído.
	for i in count:
		var a := TAU * i / count
		_block(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (radius + 0.14) + Vector3.UP * 0.18), Vector3(0.76, 0.36, 0.5))
	_rubble(16, Vector3(1.9, 0, 1.6), Vector3(1.0, 0, 0.9))
	_end_blocks("tower")


## Portão de 4 m com arco de 2 m de vão.
func _gate() -> void:
	_begin_blocks(404)
	var spring := 1.9
	var half := 1.0
	var height := 4.0
	var outside := func(c: Vector3) -> bool:
		if c.y < spring:
			return absf(c.x) > half + 0.12
		return Vector2(c.x, c.y - spring).length() > half + 0.42
	_courses(-2.0, 2.0, height, 1.0, outside)
	for side: float in [-1.0, 1.0]:
		_block(Transform3D(Basis.IDENTITY, Vector3(side * 1.55, 1.9, 0)), Vector3(0.7, 3.8, 0.84), MORTAR)
		# Pilastras na frente do vão.
		for row in 5:
			_block(Transform3D(Basis.IDENTITY, Vector3(side * 1.2, 0.2 + row * 0.4, 0.06)), Vector3(0.42, 0.37, 1.16))
	_block(Transform3D(Basis.IDENTITY, Vector3(0, 3.65, 0)), Vector3(2.6, 0.5, 0.84), MORTAR)
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		var out := Vector3(cos(a), sin(a), 0)
		_block(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(0, spring, 0) + out * (half + 0.2)), Vector3(0.33, 0.42, 1.16))
	_courses_at(height, 0.24, -2.0, 2.0, 1.2)
	for x: float in [-1.7, -0.5, 0.75]:
		_block(Transform3D(Basis.IDENTITY, Vector3(x + 0.2, height + 0.24 + 0.32, 0)), Vector3(0.62, 0.64, 0.9))
	_end_blocks("gate_arch")
