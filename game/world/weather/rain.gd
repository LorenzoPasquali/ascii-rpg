class_name Rain
extends Node3D
## Chuva em riscos finos e respingos "(o)" no chão, em volta de um alvo.

@export var target: Node3D
@export var streaks: GPUParticles3D
@export var splashes: GPUParticles3D


func _process(_delta: float) -> void:
	if target != null:
		global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)


func set_enabled(on: bool) -> void:
	visible = on
	streaks.emitting = on
	splashes.emitting = on
