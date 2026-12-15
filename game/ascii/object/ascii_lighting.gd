class_name AsciiLighting
extends Node
## Conta para os shaders próprios (material ASCII, grama, água) onde estão
## as luzes: eles não usam a iluminação da Godot.

const MAX_LIGHTS := 4
const GROUP_LIGHT := "ascii_light"
const GROUP_MOON := "ascii_moon"

@export var environment: WorldEnvironment


## Índices das posições mais próximas de `origin`, da mais perto à mais longe.
static func pick_nearest(positions: PackedVector3Array, origin: Vector3, max_count: int) -> PackedInt32Array:
	var order := range(positions.size())
	order.sort_custom(func(a: int, b: int):
		return positions[a].distance_squared_to(origin) < positions[b].distance_squared_to(origin))
	return PackedInt32Array(order.slice(0, max_count))


func _ready() -> void:
	# Depois de todos que mexem em luz ou na câmera neste quadro.
	process_priority = 30


func _process(_delta: float) -> void:
	_write_moon()
	_write_ambient()
	_write_lights()


func _write_moon() -> void:
	var moon := get_tree().get_first_node_in_group(GROUP_MOON) as DirectionalLight3D
	var color := Color.BLACK
	var direction := Vector3.UP
	if moon != null:
		direction = moon.global_basis.z  # do chão para a lua
		if moon.is_visible_in_tree():
			color = moon.light_color * moon.light_energy
	RenderingServer.global_shader_parameter_set("ascii_moon_dir", direction)
	RenderingServer.global_shader_parameter_set("ascii_moon_color", color)


func _write_ambient() -> void:
	var color := Color.BLACK
	if environment != null and environment.environment != null:
		color = environment.environment.ambient_light_color * environment.environment.ambient_light_energy
	RenderingServer.global_shader_parameter_set("ascii_ambient", color)


func _write_lights() -> void:
	var lights: Array[OmniLight3D] = []
	var positions := PackedVector3Array()
	for node in get_tree().get_nodes_in_group(GROUP_LIGHT):
		var light := node as OmniLight3D
		if light != null and light.is_visible_in_tree():
			lights.append(light)
			positions.append(light.global_position)
	var camera := get_viewport().get_camera_3d()
	var origin := camera.global_position if camera != null else Vector3.ZERO
	var nearest := pick_nearest(positions, origin, MAX_LIGHTS)
	for i in MAX_LIGHTS:
		var place := Vector4(0, 0, 0, 1)
		var color := Vector4.ZERO
		if i < nearest.size():
			var light := lights[nearest[i]]
			var p := light.global_position
			var c := light.light_color.srgb_to_linear()
			place = Vector4(p.x, p.y, p.z, light.omni_range)
			color = Vector4(c.r, c.g, c.b, light.light_energy)
		RenderingServer.global_shader_parameter_set("ascii_light_%d" % i, place)
		RenderingServer.global_shader_parameter_set("ascii_light_color_%d" % i, color)
