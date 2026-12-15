class_name LabWalker
extends PathFollow3D
## Boneco que anda sozinho pelo caminho do laboratório.

signal stepped_in_water(position: Vector3)

const WATER_STEP_M := 0.5
const WATER_GROUP := "water_area"
const SINK_M := 0.35

@export var speed_mps := 2.0
## Parte visível: afunda um pouco dentro da água.
@export var body: Node3D
## Sensor que percebe a água.
@export var sensor: Area3D

var in_water := false

var _water_walked_m := 0.0


func _ready() -> void:
	loop = true
	if sensor != null:
		sensor.area_entered.connect(_on_area_changed.bind(true))
		sensor.area_exited.connect(_on_area_changed.bind(false))


func _process(delta: float) -> void:
	advance(delta)
	RenderingServer.global_shader_parameter_set("player_position", global_position)
	if body != null:
		body.position.y = move_toward(body.position.y, -SINK_M if in_water else 0.0, delta)


func advance(delta: float) -> void:
	var step := speed_mps * delta
	progress += step
	if not in_water:
		_water_walked_m = 0.0
		return
	_water_walked_m += step
	if _water_walked_m >= WATER_STEP_M:
		_water_walked_m -= WATER_STEP_M
		stepped_in_water.emit(global_position)


func _on_area_changed(area: Area3D, entered: bool) -> void:
	if area.is_in_group(WATER_GROUP):
		in_water = entered
