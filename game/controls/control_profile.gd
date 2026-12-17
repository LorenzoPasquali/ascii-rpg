class_name ControlProfile
extends RefCounted
## Mapa de controles do gamepad (padrão Dark Souls para 8BitDo / Xbox),
## sensibilidade da câmera e aplicação limpa no `InputMap` sem tocar nas
## teclas do teclado ou botões do mouse.

signal changed

const SENSITIVITY_MIN := 0.4
const SENSITIVITY_MAX := 2.4
const SENSITIVITY_STEP := 0.2
const STICK_DEADZONE := 0.2
const TRIGGER_DEADZONE := 0.25

## Ordem exibida na tela de mapeamento.
const ACTIONS: Array[StringName] = [
	&"attack_right",
	&"attack_right_heavy",
	&"attack_left",
	&"attack_left_heavy",
	&"dodge",
	&"sprint",
	&"jump",
	&"interact",
	&"use_slot_1",
	&"use_slot_2",
	&"swap_right",
	&"swap_left",
	&"lock_target",
	&"switch_target",
	&"menu",
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"camera_up",
	&"camera_down",
	&"camera_left",
	&"camera_right",
]

const ACTION_NAMES := {
	&"attack_right": "Ataque leve (dir.)",
	&"attack_right_heavy": "Ataque pesado (dir.)",
	&"attack_left": "Ataque/Escudo (esq.)",
	&"attack_left_heavy": "Ataque pesado (esq.)",
	&"dodge": "Cambalhota / Esquiva",
	&"sprint": "Correr (clique/seg.)",
	&"jump": "Pular",
	&"interact": "Interagir / Descansar",
	&"use_slot_1": "Usar item 1 (Frasco)",
	&"use_slot_2": "Usar item 2 (Poção)",
	&"swap_right": "Trocar arma (dir.)",
	&"use_power": "Poder (LB + RB)",
	&"swap_left": "Trocar arma (esq.)",
	&"lock_target": "Travar alvo",
	&"switch_target": "Trocar alvo",
	&"use_spell": "Magia (LT + RT)",
	&"menu": "Inventário",
	&"move_forward": "Mover frente",
	&"move_back": "Mover trás",
	&"move_left": "Mover esquerda",
	&"move_right": "Mover direita",
	&"camera_up": "Câmera cima",
	&"camera_down": "Câmera baixo",
	&"camera_left": "Câmera esquerda",
	&"camera_right": "Câmera direita",
}

## Referência do teclado/mouse para a pessoa sempre saber o equivalente.
const KEYBOARD_HINTS := {
	&"attack_right": "Mouse dir.",
	&"attack_right_heavy": "Seg. dir.",
	&"attack_left": "Mouse esq.",
	&"attack_left_heavy": "Seg. esq.",
	&"dodge": "Shift",
	&"sprint": "Seg. Shift",
	&"jump": "Espaço",
	&"interact": "E",
	&"use_slot_1": "C",
	&"use_slot_2": "V",
	&"swap_right": "1",
	&"use_power": "F",
	&"swap_left": "2",
	&"lock_target": "Q",
	&"switch_target": "Tab",
	&"use_spell": "R",
	&"menu": "Esc",
	&"move_forward": "W",
	&"move_back": "S",
	&"move_left": "A",
	&"move_right": "D",
	&"camera_up": "—",
	&"camera_down": "—",
	&"camera_left": "—",
	&"camera_right": "—",
}

## `StringName -> GamepadBinding`
var bindings: Dictionary = {}
var camera_sensitivity := 1.0
var invert_camera_y := false


func _init() -> void:
	_load_defaults()


static func dark_souls_default() -> ControlProfile:
	return ControlProfile.new()


static func default_bindings() -> Dictionary:
	return {
		&"attack_right": GamepadBinding.button(JOY_BUTTON_RIGHT_SHOULDER),
		&"attack_right_heavy": GamepadBinding.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0),
		&"attack_left": GamepadBinding.button(JOY_BUTTON_LEFT_SHOULDER),
		&"attack_left_heavy": GamepadBinding.axis(JOY_AXIS_TRIGGER_LEFT, 1.0),
		&"dodge": GamepadBinding.button(JOY_BUTTON_B),
		&"sprint": GamepadBinding.button(JOY_BUTTON_LEFT_STICK),
		&"jump": GamepadBinding.button(JOY_BUTTON_A),
		&"interact": GamepadBinding.button(JOY_BUTTON_Y),
		&"use_slot_1": GamepadBinding.button(JOY_BUTTON_X),
		&"use_slot_2": GamepadBinding.button(JOY_BUTTON_DPAD_DOWN),
		&"swap_right": GamepadBinding.button(JOY_BUTTON_DPAD_UP),
		&"swap_left": GamepadBinding.button(JOY_BUTTON_DPAD_LEFT),
		&"lock_target": GamepadBinding.button(JOY_BUTTON_RIGHT_STICK),
		&"switch_target": GamepadBinding.button(JOY_BUTTON_DPAD_RIGHT),
		&"menu": GamepadBinding.button(JOY_BUTTON_START),
		&"move_forward": GamepadBinding.axis(JOY_AXIS_LEFT_Y, -1.0),
		&"move_back": GamepadBinding.axis(JOY_AXIS_LEFT_Y, 1.0),
		&"move_left": GamepadBinding.axis(JOY_AXIS_LEFT_X, -1.0),
		&"move_right": GamepadBinding.axis(JOY_AXIS_LEFT_X, 1.0),
		&"camera_up": GamepadBinding.axis(JOY_AXIS_RIGHT_Y, -1.0),
		&"camera_down": GamepadBinding.axis(JOY_AXIS_RIGHT_Y, 1.0),
		&"camera_left": GamepadBinding.axis(JOY_AXIS_RIGHT_X, -1.0),
		&"camera_right": GamepadBinding.axis(JOY_AXIS_RIGHT_X, 1.0),
	}


func binding_for(action: StringName) -> GamepadBinding:
	return bindings.get(action)


## O poder sai dos dois ombros juntos: não se troca, nem aparece na lista.
const COMBOS := {&"use_power": "LB + RB", &"use_spell": "LT + RT"}


func label_for(action: StringName) -> String:
	if action in COMBOS:
		return COMBOS[action]
	var b := binding_for(action)
	return b.label() if b != null else "—"


func short_label_for(action: StringName) -> String:
	var b := binding_for(action)
	return b.short_label() if b != null else "—"


## Troca o botão de `action`. Se outra ação já usava esse botão, as duas
## trocam de lugar para nenhuma ficar vazia; devolve o nome da outra ação.
func set_binding(action: StringName, next: GamepadBinding) -> StringName:
	if action not in ACTIONS or next == null:
		return &""
	var previous: GamepadBinding = bindings.get(action)
	var swapped := &""
	for other: StringName in ACTIONS:
		if other == action:
			continue
		var current: GamepadBinding = bindings.get(other)
		if current != null and current.matches(next):
			swapped = other
			if previous != null:
				bindings[other] = previous.duplicate_binding()
			else:
				bindings.erase(other)
			break
	bindings[action] = next.duplicate_binding()
	changed.emit()
	return swapped


func step_sensitivity(delta_steps: int) -> void:
	var next := snappedf(clampf(camera_sensitivity + delta_steps * SENSITIVITY_STEP,
			SENSITIVITY_MIN, SENSITIVITY_MAX), 0.1)
	if is_equal_approx(next, camera_sensitivity):
		return
	camera_sensitivity = next
	changed.emit()


func toggle_invert_y() -> void:
	invert_camera_y = not invert_camera_y
	changed.emit()


func reset_defaults() -> void:
	_load_defaults()
	camera_sensitivity = 1.0
	invert_camera_y = false
	changed.emit()


## Aplica só eventos de controle no `InputMap`, preservando 100% do teclado/mouse.
func apply_to_input_map() -> void:
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for existing in InputMap.action_get_events(action).duplicate():
			if existing is InputEventJoypadButton or existing is InputEventJoypadMotion:
				InputMap.action_erase_event(action, existing)
		var b := binding_for(action)
		if b == null:
			continue
		if b.is_stick():
			InputMap.action_set_deadzone(action, STICK_DEADZONE)
		elif b.is_trigger():
			InputMap.action_set_deadzone(action, TRIGGER_DEADZONE)
		InputMap.action_add_event(action, b.to_event())


func to_dict() -> Dictionary:
	var saved_bindings := {}
	for action: StringName in ACTIONS:
		var b := binding_for(action)
		if b != null:
			saved_bindings[String(action)] = b.to_dict()
	return {
		"bindings": saved_bindings,
		"camera_sensitivity": camera_sensitivity,
		"invert_camera_y": invert_camera_y,
	}


static func from_dict(data: Dictionary) -> ControlProfile:
	var profile := ControlProfile.new()
	profile.camera_sensitivity = snappedf(clampf(
			float(data.get("camera_sensitivity", 1.0)), SENSITIVITY_MIN, SENSITIVITY_MAX), 0.1)
	profile.invert_camera_y = bool(data.get("invert_camera_y", false))
	var saved: Variant = data.get("bindings", {})
	if saved is Dictionary:
		for action: StringName in ACTIONS:
			var key := String(action)
			if (saved as Dictionary).has(key):
				var parsed := GamepadBinding.from_dict((saved as Dictionary)[key])
				if parsed != null:
					profile.bindings[action] = parsed
	return profile


func _load_defaults() -> void:
	bindings = default_bindings()
