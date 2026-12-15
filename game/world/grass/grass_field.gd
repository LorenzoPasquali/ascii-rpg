class_name GrassField
extends MultiMeshInstance3D
## Campo de grama: milhares de fiapos finos numa chamada de desenho só.
## O vento e o desvio do jogador são feitos no shader.

## Fiapos por metro quadrado em cada nível (0 = desligada).
const DENSITY_PER_M2 := [0, 20, 60, 150]
const SHADER := preload("res://world/grass/grass.gdshader")
const BLADE_HEIGHT_M := 0.4
const BLADE_WIDTH_M := 0.028
const BLADE_SEGMENTS := 3

@export var size_m := Vector2(16, 16)
## Clareiras sem grama: (x, z, raio), em relação ao centro do campo.
@export var clearings := PackedVector3Array()
@export var random_seed := 1
@export_range(0, 3) var level := 2
## Brilhos que acompanham a grama; somem quando ela é desligada.
@export var sparkles: GeometryInstance3D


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
	if sparkles != null:
		sparkles.visible = level > 0


func blade_positions(at_level: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var result := PackedVector3Array()
	for i in blade_count(size_m.x * size_m.y, at_level):
		var p := Vector3((rng.randf() - 0.5) * size_m.x, 0.0, (rng.randf() - 0.5) * size_m.y)
		if not _in_clearing(p):
			result.append(p)
	return result


func _in_clearing(p: Vector3) -> bool:
	for c in clearings:
		if Vector2(p.x - c.x, p.z - c.y).length_squared() <= c.z * c.z:
			return true
	return false


## Um fiapo: tira fina que afina até a ponta. UV.y = altura (0 no chão).
func _blade_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BLADE_SEGMENTS:
		var a := float(i) / BLADE_SEGMENTS
		var b := float(i + 1) / BLADE_SEGMENTS
		var corners := [Vector2(0, a), Vector2(1, a), Vector2(1, b), Vector2(0, a), Vector2(1, b), Vector2(0, b)]
		for uv: Vector2 in corners:
			var width := BLADE_WIDTH_M * (1.0 - uv.y * 0.7)
			tool.set_uv(uv)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3((uv.x - 0.5) * width, uv.y * BLADE_HEIGHT_M, 0.0))
	tool.index()
	return tool.commit()
