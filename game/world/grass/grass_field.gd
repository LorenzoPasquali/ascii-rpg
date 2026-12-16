class_name GrassField
extends MultiMeshInstance3D
## Campo de grama: milhares de fiapos finos numa chamada de desenho só.
## O vento e o desvio do jogador são feitos no shader.

## Fiapos por metro quadrado em cada nível (0 = desligada).
const DENSITY_PER_M2 := [0, 20, 60, 150]
const SHADER := preload("res://world/grass/grass.gdshader")
const BLADE_HEIGHT_M := 0.4
const FLOWERS_PER_M2 := 1.2
## Peças que tampam o chão: a grama só nasce numa ou noutra fresta delas.
const COVER_GROUP := &"covers_grass"
const COVER_HALF_M := 1.95
const COVER_LEVEL_M := 0.5
const CRACKS := 0.06

@export var size_m := Vector2(16, 16)
## Clareiras sem grama: (x, z, raio), em relação ao centro do campo.
@export var clearings := PackedVector3Array()
@export var random_seed := 1
@export_range(0, 3) var level := 2
## Flores de letra no meio da grama; somem quando ela é desligada.
@export var flowers: MultiMeshInstance3D
@export var ramp: GlyphRamp

## Nível já plantado; -1 antes da primeira vez.
var _planted := -1


static func blade_count(area_m2: float, at_level: int) -> int:
	return roundi(area_m2 * DENSITY_PER_M2[clampi(at_level, 0, DENSITY_PER_M2.size() - 1)])


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if material_override == null:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material_override = material
	set_level(level)


## Refaz a grama com a densidade do nível.
func set_level(new_level: int) -> void:
	level = clampi(new_level, 0, DENSITY_PER_M2.size() - 1)
	if level == _planted:
		return
	_planted = level
	var positions := blade_positions(level)
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = _blade_mesh()
	mesh.instance_count = positions.size()
	for i in positions.size():
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		var height := rng.randf_range(0.55, 1.15)
		mesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3(1, height, 1)), positions[i]))
	# O vento move os fiapos no shader: folga para não sumirem na borda.
	var half := Vector3(size_m.x * 0.5 + 1.0, 1.0, size_m.y * 0.5 + 1.0)
	mesh.custom_aabb = AABB(-half, half * 2.0)
	multimesh = mesh
	if flowers != null:
		_plant_flowers(mesh.custom_aabb)


func blade_positions(at_level: int) -> PackedVector3Array:
	return _scatter(blade_count(size_m.x * size_m.y, at_level), random_seed)


func flower_positions() -> PackedVector3Array:
	if level == 0:
		return PackedVector3Array()
	return _scatter(roundi(size_m.x * size_m.y * FLOWERS_PER_M2), random_seed + 1000)


## Pontos sorteados no campo, fora das clareiras.
func _scatter(count: int, from_seed: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	var covers := _covers()
	var result := PackedVector3Array()
	for i in count:
		var p := Vector3((rng.randf() - 0.5) * size_m.x, 0.0, (rng.randf() - 0.5) * size_m.y)
		if not _in_clearing(p) and not (_covered(p, covers) and rng.randf() > CRACKS):
			result.append(p)
	return result


## Lajes sobre este campo: cada uma leva um ponto do campo ao espaço dela.
func _covers() -> Array[Transform3D]:
	var covers: Array[Transform3D] = []
	if not is_inside_tree():
		return covers
	for cover: Node3D in get_tree().get_nodes_in_group(COVER_GROUP):
		var at := to_local(cover.global_position)
		if absf(at.y) < COVER_LEVEL_M and absf(at.x) < size_m.x * 0.5 + 3.0 and absf(at.z) < size_m.y * 0.5 + 3.0:
			covers.append(cover.global_transform.affine_inverse() * global_transform)
	return covers


func _covered(p: Vector3, covers: Array[Transform3D]) -> bool:
	for cover in covers:
		var at := cover * p
		if absf(at.x) < COVER_HALF_M and absf(at.z) < COVER_HALF_M:
			return true
	return false


func _in_clearing(p: Vector3) -> bool:
	for c in clearings:
		if Vector2(p.x - c.x, p.z - c.y).length_squared() <= c.z * c.z:
			return true
	return false


## Letras de cada flor: quase tudo `*`; alguns `o` sozinhos e alguns cachos
## `o*o`. Cada cor guarda a posição na rampa (r) e o lugar no cacho (g, b),
## em letras, visto da tela.
func flower_letters(count: int) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed + 2000
	var star := float(ramp.index_of("*"))
	var ring := float(ramp.index_of("o"))
	var result: Array[Array] = []
	for i in count:
		var dice := rng.randf()
		var plant := [Color(star, 0, 0)]
		if dice > 0.88:
			plant = [Color(ring, -1.0, 0), Color(star, 0, 0.25), Color(ring, 1.0, 0)]
		elif dice > 0.7:
			plant = [Color(ring, 0, 0)]
		result.append(plant)
	return result


func _plant_flowers(bounds: AABB) -> void:
	var positions := flower_positions()
	var plants := flower_letters(positions.size())
	var places: Array[Vector3] = []
	var letters: Array[Color] = []
	for i in positions.size():
		for letter: Color in plants[i]:
			places.append(positions[i])
			letters.append(letter)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = QuadMesh.new()
	mesh.instance_count = places.size()
	for i in places.size():
		mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
		mesh.set_instance_custom_data(i, letters[i])
	mesh.custom_aabb = bounds
	flowers.multimesh = mesh
	flowers.visible = level > 0


## Um fiapo: um risco reto. UV.y = altura (0 no chão); a largura é do shader.
func _blade_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(uv)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(0.0, uv.y * BLADE_HEIGHT_M, 0.0))
	tool.index()
	return tool.commit()
