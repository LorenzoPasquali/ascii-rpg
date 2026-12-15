class_name Fire
extends Node3D
## Fogo: a luz e o halo tremulam juntos.

@export var light: OmniLight3D
@export var halo: MeshInstance3D
@export var flicker := 0.28
@export var flicker_speed := 6.0

var _noise := FastNoiseLite.new()
var _time := 0.0
var _base_energy := 1.0


func _ready() -> void:
	_base_energy = light.light_energy
	_noise.frequency = 0.25
	# Cada fogueira treme no próprio ritmo.
	_time = fposmod(global_position.x * 7.3 + global_position.z * 3.1, 100.0)


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	var strength := 1.0 + _noise.get_noise_1d(_time) * flicker * 2.0
	light.light_energy = _base_energy * strength
	halo.scale = Vector3.ONE * (0.9 + strength * 0.1)
