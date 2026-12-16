@tool
class_name AreaExit
extends Area3D
## Passagem para outra área: quem entra na caixa vai embora.

## Enquanto o jogador estiver dentro, a cada quadro: se a tela já estava
## escurecendo por outro motivo, a troca acontece logo depois.
signal used(exit: AreaExit)

## Nome da área de destino (ver `World.AREAS`).
@export var target_area: StringName:
	set(value):
		target_area = value
		update_configuration_warnings()
## Nome da entrada de lá.
@export var target_entrance: StringName


func _physics_process(_delta: float) -> void:
	if not Engine.is_editor_hint() and not get_overlapping_bodies().is_empty():
		used.emit(self)


func _get_configuration_warnings() -> PackedStringArray:
	return ["Diga para qual área esta saída leva, no campo Target Area."] if target_area == &"" else []
