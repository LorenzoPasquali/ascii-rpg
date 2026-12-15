class_name SdfMesher
extends RefCounted
## Modela por volumes: cada forma é uma função que diz a distância até a
## superfície (negativa por dentro). Somando formas com emenda macia saem
## corpos orgânicos, sem programa de modelagem. Usada só para gerar malhas
## (`dev/build_models.gd`), nunca durante o jogo.


## Transforma a função numa malha ("surface nets": um vértice por cubinho
## cortado pela superfície). `paint` recebe (posição, normal) e dá a cor; a
## transparência dela guarda o vento: 1 = firme, 0 = balança inteiro.
static func build(sdf: Callable, bounds: AABB, cell: float, paint: Callable) -> ArrayMesh:
	var n := Vector3i((bounds.size / cell).ceil()) + Vector3i.ONE
	var row := n.x
	var slab := n.x * n.y
	var values := PackedFloat32Array()
	values.resize(slab * n.z)
	var i := 0
	for z in n.z:
		for y in n.y:
			for x in n.x:
				values[i] = sdf.call(bounds.position + Vector3(x, y, z) * cell)
				i += 1

	var corner_offset := PackedInt32Array()
	var corner_pos: Array[Vector3] = []
	for c in 8:
		corner_offset.append((c & 1) + ((c >> 1) & 1) * row + ((c >> 2) & 1) * slab)
		corner_pos.append(Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1))
	var edges: Array[Vector2i] = []
	for a in 8:
		for bit in [1, 2, 4]:
			if a & bit == 0:
				edges.append(Vector2i(a, a | bit))

	var vertex_at := {}
	var vertices := PackedVector3Array()
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var base := x + y * row + z * slab
				var inside := 0
				for c in 8:
					if values[base + corner_offset[c]] < 0.0:
						inside += 1
				if inside == 0 or inside == 8:
					continue
				var sum := Vector3.ZERO
				var cuts := 0
				for e in edges:
					var va := values[base + corner_offset[e.x]]
					var vb := values[base + corner_offset[e.y]]
					if (va < 0.0) != (vb < 0.0):
						sum += corner_pos[e.x].lerp(corner_pos[e.y], va / (va - vb))
						cuts += 1
				vertex_at[base] = vertices.size()
				vertices.append(bounds.position + (Vector3(x, y, z) + sum / cuts) * cell)

	var indices := PackedInt32Array()
	var steps := [1, row, slab]
	for z in range(1, n.z - 1):
		for y in range(1, n.y - 1):
			for x in range(1, n.x - 1):
				var base := x + y * row + z * slab
				var here := values[base] < 0.0
				for axis in 3:
					if here == (values[base + steps[axis]] < 0.0):
						continue
					var u: int = steps[(axis + 1) % 3]
					var v: int = steps[(axis + 2) % 3]
					var quad := [vertex_at[base - u - v], vertex_at[base - v], vertex_at[base], vertex_at[base - u]]
					if here:
						indices.append_array([quad[0], quad[2], quad[1], quad[0], quad[3], quad[2]])
					else:
						indices.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])

	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var e := cell * 0.3
	for p in vertices:
		var normal := Vector3(
			sdf.call(p + Vector3(e, 0, 0)) - sdf.call(p - Vector3(e, 0, 0)),
			sdf.call(p + Vector3(0, e, 0)) - sdf.call(p - Vector3(0, e, 0)),
			sdf.call(p + Vector3(0, 0, e)) - sdf.call(p - Vector3(0, 0, e))).normalized()
		normals.append(normal)
		# Frestas mais escuras: anda para fora e vê se há algo perto.
		var open := 1.0
		for reach: float in [0.04, 0.1]:
			open -= clampf(reach - sdf.call(p + normal * reach), 0.0, reach) / reach * 0.35
		var color: Color = paint.call(p, normal)
		colors.append(Color(color.r * open, color.g * open, color.b * open, color.a))
	return make_mesh(vertices, normals, colors, indices)


static func make_mesh(vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices := PackedInt32Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	if not indices.is_empty():
		arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Formas ---

static func ball(p: Vector3, center: Vector3, radii: Vector3) -> float:
	var q := (p - center) / radii
	return (q.length() - 1.0) * minf(radii.x, minf(radii.y, radii.z))


## Cápsula que muda de grossura: `ra` em `a`, `rb` em `b`.
static func limb(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t) - lerpf(ra, rb, t)


static func box(p: Vector3, center: Vector3, half: Vector3, bevel: float) -> float:
	var q := (p - center).abs() - half + Vector3.ONE * bevel
	return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - bevel


## Anel deitado em volta do eixo Y.
static func ring(p: Vector3, center: Vector3, radius: float, thick: float) -> float:
	var q := p - center
	return Vector2(Vector2(q.x, q.z).length() - radius, q.y).length() - thick


## União com emenda macia de tamanho `k`.
static func blend(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func carve(a: float, hole: float) -> float:
	return maxf(a, -hole)
