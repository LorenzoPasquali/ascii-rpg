@tool
class_name Gate
extends Node3D
## Grade de ferro que sobe. Aberta uma vez, fica aberta para sempre. Duas
## grades com o mesmo id (uma em cada área) são as duas pontas do mesmo atalho.

signal opened(gate: Gate)

enum Opens { FROM_INSIDE, WITH_PIECE, NEVER }

const RISE_M := 2.5
const RISE_S := 1.4

@export var id: StringName:
	set(value):
		id = value
		update_configuration_warnings()
## De dentro: só abre por quem está do lado da seta azul (Z).
## Com pedaço: abre sozinha quando o pedaço do demônio é pego.
## Nunca: ainda não há nada do outro lado.
@export_enum("Por dentro", "Com um pedaço", "Nunca") var opens := 0
@export var demon: StringName
@export var bars: Node3D
@export var body: StaticBody3D

var is_open := false

var _progress: Progress


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(Interactor.GROUP)


func begin(progress: Progress) -> void:
	_progress = progress
	if progress.is_opened(id) or _has_piece():
		_set_open()
		bars.position.y = RISE_M


## Abre, se o que faltava era um pedaço que ele acabou de pegar.
func refresh() -> void:
	if not is_open and _has_piece():
		open()


func open() -> void:
	if is_open:
		return
	_set_open()
	_progress.open(id)
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT) \
			.tween_property(bars, "position:y", RISE_M, RISE_S)
	opened.emit(self)


func prompt() -> String:
	if not locked():
		return "abrir"
	return "não abre deste lado" if opens == Opens.FROM_INSIDE else "fechado"


## Há o que ler, mas nada a fazer: o aviso sai sem a tecla.
func locked() -> bool:
	return opens != Opens.FROM_INSIDE or not _player_inside()


func can_interact() -> bool:
	return not is_open


func interact(_player: Player) -> void:
	if not is_open and not locked():
		open()


func _has_piece() -> bool:
	return opens == Opens.WITH_PIECE and _progress.has_had_piece(demon)


func _player_inside() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	return player != null and to_local(player.global_position).z > 0.0


func _set_open() -> void:
	is_open = true
	body.get_parent().remove_child(body)
	body.queue_free()


func _get_configuration_warnings() -> PackedStringArray:
	return ["Dê um nome a esta grade no campo Id."] if id == &"" else []
