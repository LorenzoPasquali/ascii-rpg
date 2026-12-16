class_name DemonPiece
extends Node3D
## O pedaço que um demônio deixou no chão.

signal taken(piece: DemonPiece)

@export var demon: StringName
@export var ramp: GlyphRamp
@export var letters: GPUParticles3D

var _progress: Progress


func _ready() -> void:
	add_to_group(Interactor.GROUP)
	var indices := PackedFloat32Array()
	for ch in DroppedMoney.GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(letters.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func begin(progress: Progress) -> void:
	_progress = progress
	visible = not progress.has_had_piece(demon)


## O dono ainda está de pé: só aparece quando ele cair.
func wait_for_boss() -> void:
	visible = false


func appear() -> void:
	visible = _progress != null and not _progress.has_had_piece(demon)


func prompt() -> String:
	return "pegar"


func can_interact() -> bool:
	return visible and _progress != null


func interact(_player: Player) -> void:
	if not can_interact():
		return
	visible = false
	_progress.take_piece(demon)
	taken.emit(self)
