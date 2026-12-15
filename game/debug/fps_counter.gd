class_name FpsCounter
extends Label
## Contador de FPS no canto da tela. F3 (ação `toggle_fps`) mostra/esconde.

const UPDATE_INTERVAL_S := 0.25

var _time_left := 0.0


static func format_text(fps: float, frame_ms: float) -> String:
	return "%d FPS  %.1f ms" % [roundi(fps), frame_ms]


static func format_info(rendering_method: String, version: String) -> String:
	return "%s  Godot %s" % [rendering_method, version]


func _process(delta: float) -> void:
	# Só atualiza 4 vezes por segundo: a cada quadro ficaria ilegível.
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = UPDATE_INTERVAL_S
	var v := Engine.get_version_info()
	text = "%s\n%s" % [
		format_text(Engine.get_frames_per_second(), delta * 1000.0),
		format_info(
			RenderingServer.get_current_rendering_method(),
			"%d.%d.%d" % [v.major, v.minor, v.patch]
		),
	]


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		visible = not visible
