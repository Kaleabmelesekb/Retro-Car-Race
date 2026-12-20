extends Node
## Input actions (registered at runtime so project.godot stays tiny), rebinding, joypad, and touch state.

const ACTIONS: PackedStringArray = ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "pause"]
const LABELS := {
	"accelerate": "ACCELERATE", "brake": "BRAKE / REVERSE", "steer_left": "STEER LEFT",
	"steer_right": "STEER RIGHT", "handbrake": "HANDBRAKE / DRIFT", "pause": "PAUSE",
}
const DEFAULT_KEYS := {
	"accelerate": [KEY_W, KEY_UP],
	"brake": [KEY_S, KEY_DOWN],
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"handbrake": [KEY_SPACE],
	"pause": [KEY_ESCAPE, KEY_P],
}

# Written every frame by TouchControls; read by the driving code.
var touch_gas: bool = false
var touch_brake: bool = false
var touch_hand: bool = false
var touch_steer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_menu_keys()
	apply_bindings()


func apply_bindings() -> void:
	var saved: Dictionary = SaveManager.settings.get("bindings", {})
	for a in ACTIONS:
		var codes: Array = DEFAULT_KEYS[a]
		if saved.has(a) and typeof(saved[a]) == TYPE_ARRAY and not (saved[a] as Array).is_empty():
			codes = saved[a]
		_set_action(a, codes)


func _set_action(action: String, keycodes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	InputMap.action_erase_events(action)
	for code in keycodes:
		var e: InputEventKey = InputEventKey.new()
		e.physical_keycode = int(code) as Key
		InputMap.action_add_event(action, e)
	for ev in _joy_events(action):
		InputMap.action_add_event(action, ev)


func _joy_events(action: String) -> Array:
	var out: Array = []
	match action:
		"accelerate":
			out.append(_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))
			out.append(_joy_button(JOY_BUTTON_A))
		"brake":
			out.append(_joy_axis(JOY_AXIS_TRIGGER_LEFT, 1.0))
			out.append(_joy_button(JOY_BUTTON_B))
		"steer_left":
			out.append(_joy_axis(JOY_AXIS_LEFT_X, -1.0))
			out.append(_joy_button(JOY_BUTTON_DPAD_LEFT))
		"steer_right":
			out.append(_joy_axis(JOY_AXIS_LEFT_X, 1.0))
			out.append(_joy_button(JOY_BUTTON_DPAD_RIGHT))
		"handbrake":
			out.append(_joy_button(JOY_BUTTON_X))
			out.append(_joy_button(JOY_BUTTON_RIGHT_SHOULDER))
		"pause":
			out.append(_joy_button(JOY_BUTTON_START))
	return out


func _joy_axis(axis: int, value: float) -> InputEventJoypadMotion:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.axis = axis as JoyAxis
	e.axis_value = value
	return e


func _joy_button(button: int) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button as JoyButton
	return e


func _add_menu_keys() -> void:
	# WASD works in menus too (arrow keys / D-pad / Enter are built in)
	var pairs := {"ui_up": KEY_W, "ui_down": KEY_S, "ui_left": KEY_A, "ui_right": KEY_D}
	for action in pairs.keys():
		var e: InputEventKey = InputEventKey.new()
		e.physical_keycode = int(pairs[action]) as Key
		InputMap.action_add_event(action, e)


## Replaces the keyboard binding of an action and persists it.
func rebind(action: String, physical_keycode: int) -> void:
	var saved: Dictionary = SaveManager.settings.get("bindings", {})
	# unbind the same key from any other action so one key never does two things
	for other in ACTIONS:
		if other == action:
			continue
		var codes: Array = (saved[other] as Array) if saved.has(other) else (DEFAULT_KEYS[other] as Array)
		if codes.has(physical_keycode):
			var filtered: Array = codes.duplicate()
			filtered.erase(physical_keycode)
			if filtered.is_empty():
				filtered = DEFAULT_KEYS[other].duplicate()
				filtered.erase(physical_keycode)
			saved[other] = filtered
	saved[action] = [physical_keycode]
	SaveManager.set_setting("bindings", saved)
	apply_bindings()


func reset_bindings() -> void:
	SaveManager.set_setting("bindings", {})
	apply_bindings()


func binding_text(action: String) -> String:
	var saved: Dictionary = SaveManager.settings.get("bindings", {})
	var codes: Array = (saved[action] as Array) if saved.has(action) else (DEFAULT_KEYS[action] as Array)
	var names: PackedStringArray = PackedStringArray()
	for c in codes:
		names.append(OS.get_keycode_string(int(c) as Key).to_upper())
	return " / ".join(names)


# ------------------------------------------------------------------ driving input
func throttle() -> float:
	return clampf(Input.get_action_strength("accelerate") + (1.0 if touch_gas else 0.0), 0.0, 1.0)


func brake() -> float:
	return clampf(Input.get_action_strength("brake") + (1.0 if touch_brake else 0.0), 0.0, 1.0)


func steer() -> float:
	var kb: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	return clampf(kb + touch_steer, -1.0, 1.0)


func handbrake() -> bool:
	return Input.is_action_pressed("handbrake") or touch_hand


func clear_touch() -> void:
	touch_gas = false
	touch_brake = false
	touch_hand = false
	touch_steer = 0.0
