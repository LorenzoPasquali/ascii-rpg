class_name Fire
extends Node3D
## Fogo: a luz e o halo tremulam juntos.

@export var light: OmniLight3D
@export var halo: MeshInstance3D
@export var flames: GPUParticles3D
@export var embers: GPUParticles3D
@export var flicker := 0.28
@export var flicker_speed := 6.0

## 0 a 1: de brasa quase apagada a chama alta.
@export_range(0.0, 1.0) var level := 1.0

const FLARE_S := 1.4

var _noise := FastNoiseLite.new()
var _time := 0.0
var _base_energy := 1.0
var _shown := 1.0
## 1 logo depois de um clarão, caindo até 0.
var _flare := 0.0


func _ready() -> void:
	_base_energy = light.light_energy
	_shown = level
	_noise.frequency = 0.25
	# Cada fogueira treme no próprio ritmo.
	_time = fposmod(global_position.x * 7.3 + global_position.z * 3.1, 100.0)


## A chama sobe por um instante.
func flare() -> void:
	_flare = 1.0


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	_shown = move_toward(_shown, level, delta * 0.8)
	_flare = move_toward(_flare, 0.0, delta / FLARE_S)
	var rise := _flare * _flare
	var strength := 1.0 + _noise.get_noise_1d(_time) * flicker * 2.0
	light.light_energy = _base_energy * strength * lerpf(0.25, 1.0, _shown) * (1.0 + rise * 1.2)
	halo.scale = Vector3.ONE * (0.9 + strength * 0.1) * lerpf(0.4, 1.0, _shown) * (1.0 + rise * 0.5)
	flames.scale = Vector3.ONE * lerpf(0.45, 1.0, _shown) * (1.0 + rise * 0.7)
	flames.amount_ratio = lerpf(0.35, 1.0, _shown)
	embers.amount_ratio = lerpf(0.15, 1.0, _shown)
