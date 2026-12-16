class_name AsciiMaterializer
extends RefCounted
## Troca os materiais comuns da Godot pelo material ASCII, e desfaz.
## Assim qualquer peça com um `StandardMaterial3D` funciona sem configuração.

const SHADER := preload("res://ascii/object/ascii_object.gdshader")
const SHADER_PEEK := preload("res://ascii/object/ascii_object_peek.gdshader")
## Cenário mais alto que isto pode tampar o jogador.
const TALL_M := 1.3
const META := "ascii_original_material"
const GROUP_SKIP := "ascii_skip"
const GROUP_CHARACTER := "ascii_character"
## Peça baixa que pode ficar num andar de cima, na frente do jogador.
const GROUP_PEEK := "ascii_peek"
## Chave do `material_override` no metadado (as superfícies usam 0, 1, 2…).
const OVERRIDE := -1


## Converte `root` e descendentes; devolve quantos materiais trocou.
static func apply(root: Node, scenery_cell_px: Vector2, character_cell_px: Vector2) -> int:
	# Peças com o mesmo material original dividem o material novo.
	var cache := {}
	var count := [0]
	_visit(root, _is_character(root), func(node: GeometryInstance3D, is_character: bool):
		var cell := character_cell_px if is_character else scenery_cell_px
		count[0] += _convert(node, cell, is_character, cache))
	return count[0]


## Devolve os materiais originais.
static func revert(root: Node) -> void:
	_visit(root, false, func(node: GeometryInstance3D, _is_character: bool):
		if not node.has_meta(META):
			return
		var originals: Dictionary = node.get_meta(META)
		for slot: int in originals:
			_set_material(node, slot, originals[slot])
		node.remove_meta(META))


## Muda o tamanho das células do que já foi convertido.
static func set_cells(root: Node, scenery_cell_px: Vector2, character_cell_px: Vector2) -> void:
	_visit(root, _is_character(root), func(node: GeometryInstance3D, is_character: bool):
		if not node.has_meta(META):
			return
		for slot: int in node.get_meta(META):
			var material: ShaderMaterial = _get_material(node, slot)
			material.set_shader_parameter("cell_px", character_cell_px if is_character else scenery_cell_px))


static func _is_character(node: Node) -> bool:
	return node.is_in_group(GROUP_CHARACTER)


static func _visit(node: Node, is_character: bool, action: Callable) -> void:
	if node.is_in_group(GROUP_SKIP):
		return
	if node is GeometryInstance3D:
		action.call(node, is_character)
	for child in node.get_children():
		_visit(child, is_character or _is_character(child), action)


static func _convert(node: GeometryInstance3D, cell_px: Vector2, is_character: bool, cache: Dictionary) -> int:
	if node.has_meta(META):
		return 0
	var peek := not is_character and (node.get_aabb().size.y > TALL_M or node.is_in_group(GROUP_PEEK))
	var originals := {}
	if node.material_override != null:
		if node.material_override is BaseMaterial3D:
			originals[OVERRIDE] = node.material_override
			node.material_override = _ascii_version(node.material_override, cell_px, is_character, peek, cache)
	elif node is MeshInstance3D and node.mesh != null:
		for i in node.get_surface_override_material_count():
			var active: Material = node.get_active_material(i)
			if active == null or active is BaseMaterial3D:
				originals[i] = node.get_surface_override_material(i)
				node.set_surface_override_material(i, _ascii_version(active, cell_px, is_character, peek, cache))
	if not originals.is_empty():
		node.set_meta(META, originals)
	return originals.size()


static func _ascii_version(original: BaseMaterial3D, cell_px: Vector2, is_character: bool, peek: bool, cache: Dictionary) -> ShaderMaterial:
	var key := [original, cell_px, is_character, peek]
	if cache.has(key):
		return cache[key]
	var material := ShaderMaterial.new()
	material.shader = SHADER_PEEK if peek else SHADER
	material.set_shader_parameter("cell_px", cell_px)
	material.set_shader_parameter("character", 1.0 if is_character else 0.0)
	if original != null:
		material.set_shader_parameter("albedo", original.albedo_color)
		material.set_shader_parameter("uv_scale", Vector2(original.uv1_scale.x, original.uv1_scale.y))
		if original.albedo_texture != null:
			material.set_shader_parameter("albedo_texture", original.albedo_texture)
		material.set_shader_parameter("use_vertex_color", original.vertex_color_use_as_albedo)
		if original.emission_enabled:
			material.set_shader_parameter("emission", original.emission)
			material.set_shader_parameter("emission_energy", original.emission_energy_multiplier)
	cache[key] = material
	return material


static func _get_material(node: GeometryInstance3D, slot: int) -> Material:
	if slot == OVERRIDE:
		return node.material_override
	return (node as MeshInstance3D).get_surface_override_material(slot)


static func _set_material(node: GeometryInstance3D, slot: int, material: Material) -> void:
	if slot == OVERRIDE:
		node.material_override = material
	else:
		(node as MeshInstance3D).set_surface_override_material(slot, material)
