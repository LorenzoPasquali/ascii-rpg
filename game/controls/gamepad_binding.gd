class_name GamepadBinding
extends RefCounted
## Uma entrada do controle: um botão (ex.: RB, A, R3) ou um eixo numa direção
## (ex.: RT, LT, analógico esquerdo para cima).

enum Kind { BUTTON, AXIS }

## Limiar para capturar um movimento de analógico ou gatilho ao remapear.
const CAPTURE_AXIS_MIN := 0.65

const BUTTON_LABELS := {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_GUIDE: "Home",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-Pad ↑",
	JOY_BUTTON_DPAD_DOWN: "D-Pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-Pad ←",
	JOY_BUTTON_DPAD_RIGHT: "D-Pad →",
}

var kind := Kind.BUTTON
var code := 0
## Só para eixos: -1.0 ou +1.0.
var axis_sign := 1.0


static func button(index: int) -> GamepadBinding:
	var b := GamepadBinding.new()
	b.kind = Kind.BUTTON
	b.code = index
	b.axis_sign = 1.0
	return b


static func axis(index: int, direction: float) -> GamepadBinding:
	var b := GamepadBinding.new()
	b.kind = Kind.AXIS
	b.code = index
	b.axis_sign = -1.0 if direction < 0.0 else 1.0
	return b


static func is_trigger_axis(axis_index: int) -> bool:
	return axis_index == JOY_AXIS_TRIGGER_LEFT or axis_index == JOY_AXIS_TRIGGER_RIGHT


## Lê um evento vindo do controle; devolve `null` se não for botão/eixo válido.
static func from_event(event: InputEvent) -> GamepadBinding:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and jb.button_index >= 0:
			return button(jb.button_index)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if is_trigger_axis(jm.axis):
			if jm.axis_value >= CAPTURE_AXIS_MIN:
				return axis(jm.axis, 1.0)
		elif absf(jm.axis_value) >= CAPTURE_AXIS_MIN:
			return axis(jm.axis, jm.axis_value)
	return null


static func from_dict(data: Variant) -> GamepadBinding:
	if not data is Dictionary:
		return null
	var d := data as Dictionary
	var k := str(d.get("kind", ""))
	if k == "button" and d.has("code"):
		return button(int(d["code"]))
	if k == "axis" and d.has("code"):
		return axis(int(d["code"]), float(d.get("sign", 1.0)))
	return null


func to_dict() -> Dictionary:
	if kind == Kind.BUTTON:
		return {"kind": "button", "code": code}
	return {"kind": "axis", "code": code, "sign": axis_sign}


func duplicate_binding() -> GamepadBinding:
	return button(code) if kind == Kind.BUTTON else axis(code, axis_sign)


func matches(other: GamepadBinding) -> bool:
	if other == null or kind != other.kind or code != other.code:
		return false
	return kind == Kind.BUTTON or is_equal_approx(axis_sign, other.axis_sign)


## Evento pronto para o `InputMap` (device = -1 aceita qualquer controle ligado).
func to_event() -> InputEvent:
	if kind == Kind.BUTTON:
		var jb := InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = code as JoyButton
		jb.pressed = true
		return jb
	var jm := InputEventJoypadMotion.new()
	jm.device = -1
	jm.axis = code as JoyAxis
	jm.axis_value = axis_sign
	return jm


func is_trigger() -> bool:
	return kind == Kind.AXIS and (code == JOY_AXIS_TRIGGER_LEFT or code == JOY_AXIS_TRIGGER_RIGHT)


func is_stick() -> bool:
	return kind == Kind.AXIS and code in [
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y,
	]


## Nome curto no padrão Xbox / 8BitDo para mostrar na tela.
func label() -> String:
	if kind == Kind.BUTTON:
		return BUTTON_LABELS.get(code, "Btn %d" % code)
	match code:
		JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		JOY_AXIS_LEFT_X:
			return "LS ←" if axis_sign < 0.0 else "LS →"
		JOY_AXIS_LEFT_Y:
			return "LS ↑" if axis_sign < 0.0 else "LS ↓"
		JOY_AXIS_RIGHT_X:
			return "RS ←" if axis_sign < 0.0 else "RS →"
		JOY_AXIS_RIGHT_Y:
			return "RS ↑" if axis_sign < 0.0 else "RS ↓"
	return "Eixo %d%s" % [code, "-" if axis_sign < 0.0 else "+"]


## Nome bem curto (até 3 caracteres) para caixinhas pequenas do HUD.
func short_label() -> String:
	if kind == Kind.BUTTON:
		match code:
			JOY_BUTTON_DPAD_UP: return "D↑"
			JOY_BUTTON_DPAD_DOWN: return "D↓"
			JOY_BUTTON_DPAD_LEFT: return "D←"
			JOY_BUTTON_DPAD_RIGHT: return "D→"
			JOY_BUTTON_START: return "ST"
			JOY_BUTTON_BACK: return "SL"
	return label().substr(0, 3)
