class_name Rain
extends Node3D
## Chuva em riscos finos e respingos "(o)" no chão, em volta de um alvo.

@export var target: Node3D
@export var streaks: GPUParticles3D
@export var splashes: GPUParticles3D


func _process(_delta: float) -> void:
	if target != null:
		# Na altura do chão onde ele pisa; o pulo não leva a chuva junto.
		global_position = target.call("camera_point") if target.has_method("camera_point") else target.global_position


func set_enabled(on: bool) -> void:
	visible = on
	streaks.emitting = on
	splashes.emitting = on
