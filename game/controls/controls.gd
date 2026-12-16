extends CanvasLayer
## Módulo central de controle (8BitDo / Xbox) e remapeamento.
## Carrega o mapa salvo (ou padrão Dark Souls), aplica no `InputMap` sem
## mexer em teclado/mouse, detecta o modo ativo e abre a tela de remapeamento.

signal input_mode_changed(using_gamepad: bool)
signal bindings_changed
signal panel_opened
signal panel_closed

const GAMEPAD_STICK_WAKE := 0.45
const GAMEPAD_TRIGGER_WAKE := 0.25
const MOUSE_WAKE_PX := 3.0

@export var backdrop: ColorRect
@export var panel: ControlsPanel

var save_path := "user://controls.json"
var profile: ControlProfile
var using_gamepad := false

var _file: ControlFile


func _ready() -> void:
	_file = ControlFile.new(save_path)
	profile = _file.read()
	profile.apply_to_input_map()
	if backdrop != null:
		backdrop.visible = false
	if panel != null:
		panel.changed.connect(_on_panel_changed)
		panel.closed.connect(_on_panel_closed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func is_open() -> bool:
	return panel != null and panel.is_open()


func open_panel() -> void:
	if panel == null or panel.is_open():
		return
	if backdrop != null:
		backdrop.visible = true
	panel.open(profile)
	panel_opened.emit()


func close_panel() -> void:
	if panel == null or not panel.is_open():
		return
	panel.close()


func toggle_panel() -> void:
	if is_open():
		close_panel()
	else:
		open_panel()


## Direção do analógico direito para girar a câmera (ou trocar alvo travado).
func camera_look() -> Vector2:
	if not InputMap.has_action(&"camera_left"):
		return Vector2.ZERO
	return Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")


func camera_sensitivity() -> float:
	return profile.camera_sensitivity if profile != null else 1.0


func invert_camera_y() -> bool:
	return profile.invert_camera_y if profile != null else false


## Nome do botão atual para mostrar no HUD (`Y` no controle, `E` no teclado).
func action_label(action: StringName, keyboard_fallback: String) -> String:
	if using_gamepad and profile != null:
		return profile.label_for(action)
	return keyboard_fallback


## Nome curto (até 3 caracteres) para os quadradinhos de itens do HUD.
func short_action_label(action: StringName, keyboard_fallback: String) -> String:
	if using_gamepad and profile != null:
		return profile.short_label_for(action)
	return keyboard_fallback


## Verdadeiro só quando o botão/gatilho físico do controle mapeado para `action`
## está apertado agora (diferencia RB/LB do mouse e de testes sintéticos).
func is_gamepad_binding_pressed(action: StringName) -> bool:
	if profile == null:
		return false
	var b := profile.binding_for(action)
	if b == null:
		return false
	for device in Input.get_connected_joypads():
		if b.kind == GamepadBinding.Kind.BUTTON:
			if Input.is_joy_button_pressed(device, b.code as JoyButton):
				return true
		else:
			var val := Input.get_joy_axis(device, b.code as JoyAxis)
			var threshold := ControlProfile.TRIGGER_DEADZONE if b.is_trigger() else ControlProfile.STICK_DEADZONE
			if val * b.axis_sign >= threshold:
				return true
	return false


func reset_to_defaults() -> void:
	profile.reset_defaults()
	_on_panel_changed()
	if panel != null:
		panel.refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			_set_using_gamepad(true)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if GamepadBinding.is_trigger_axis(jm.axis):
			if jm.axis_value >= GAMEPAD_TRIGGER_WAKE:
				_set_using_gamepad(true)
		elif absf(jm.axis_value) >= GAMEPAD_STICK_WAKE:
			_set_using_gamepad(true)
	elif event is InputEventKey:
		if (event as InputEventKey).pressed:
			_set_using_gamepad(false)
	elif event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			_set_using_gamepad(false)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() >= MOUSE_WAKE_PX:
			_set_using_gamepad(false)


func _unhandled_input(event: InputEvent) -> void:
	if is_open():
		return
	# A tecla de menu abre o inventário, e de lá se chega aqui.
	var wants_open := false
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		wants_open = key.pressed and not key.echo and code == KEY_F2
	if wants_open:
		open_panel()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


func _set_using_gamepad(value: bool) -> void:
	if value == using_gamepad:
		return
	using_gamepad = value
	input_mode_changed.emit(value)


func _on_panel_changed() -> void:
	profile.apply_to_input_map()
	_file.write(profile)
	bindings_changed.emit()


func _on_panel_closed() -> void:
	if backdrop != null:
		backdrop.visible = false
	panel_closed.emit()


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if panel != null:
		panel.refresh()
