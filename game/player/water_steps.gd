class_name WaterSteps
extends Node
## Percebe quem anda na água e avisa onde nasce cada anel.

signal stepped(position: Vector3)

const STEP_M := 0.5
const WATER_GROUP := "water_area"
const SLOW_GROUP := "slow_water"

@export var sensor: Area3D

var in_water := false
## Na água rasa do Pântano: anda mais devagar.
var wading := false

var _last := Vector3.ZERO
var _walked_m := 0.0
## Fora da água ou no ar: o próximo toque na água faz um anel.
var _was_out := true


func _ready() -> void:
	if sensor != null:
		sensor.area_entered.connect(_on_area_changed.bind(true))
		sensor.area_exited.connect(_on_area_changed.bind(false))


func advance(position: Vector3, on_floor: bool) -> void:
	var moved := Vector2(position.x - _last.x, position.z - _last.z).length()
	_last = position
	if not in_water or not on_floor:
		_was_out = true
		return
	_walked_m = 0.0 if _was_out else _walked_m + moved
	if _was_out or _walked_m >= STEP_M - 0.0001:
		_walked_m = 0.0
		stepped.emit(position)
	_was_out = false


func _on_area_changed(area: Area3D, entered: bool) -> void:
	if area.is_in_group(WATER_GROUP):
		in_water = entered
		wading = entered and area.is_in_group(SLOW_GROUP)
