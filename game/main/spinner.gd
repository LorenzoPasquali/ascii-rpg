extends Node3D
## Gira devagar. Só para provar que a página está viva.

@export var turns_per_second := 0.1


func _process(delta: float) -> void:
	rotate_y(TAU * turns_per_second * delta)
