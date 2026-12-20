class_name TouchControls
extends Control
## On-screen driving controls for phones and tablets: steer left/right, gas, brake and a drift (handbrake) button.
## Multi-touch aware. Size, opacity and steering sensitivity come from the touch settings.

signal pause_pressed

var _rects: Dictionary = {}        # name -> Rect2
var _fingers: Dictionary = {}      # finger index -> button name
var _steer_target: float = 0.0
var active: bool = true
var _sens: float = 1.0


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(Const.BASE_W, Const.BASE_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rebuild_layout()
	SaveManager.settings_changed.connect(_rebuild_layout)
	visible = SaveManager.is_touch_enabled()


func _exit_tree() -> void:
	Controls.clear_touch()


func _rebuild_layout() -> void:
	var sc: float = clampf(float(SaveManager.get_setting("touch_size", 1.0)), 0.6, 1.5)
	_sens = clampf(float(SaveManager.get_setting("touch_sens", 1.0)), 0.3, 2.5)
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	var m: float = 8.0
	var bw: float = 62.0 * sc
	var bh: float = 70.0 * sc
	_rects["left"] = Rect2(m, h - bh - m, bw, bh)
	_rects["right"] = Rect2(m + bw + 8.0, h - bh - m, bw, bh)
	var gw: float = 78.0 * sc
	var gh: float = 100.0 * sc
	_rects["gas"] = Rect2(w - gw - m, h - gh - m, gw, gh)
	_rects["brake"] = Rect2(w - gw - m - 8.0 - 66.0 * sc, h - bh - m, 66.0 * sc, bh)
	_rects["drift"] = Rect2(w - gw - m - 8.0 - 66.0 * sc, h - bh - m - 8.0 - 52.0 * sc, 66.0 * sc, 52.0 * sc)
	_rects["pause"] = Rect2(108.0, 6.0, 28.0, 26.0)
	queue_redraw()


func _process(delta: float) -> void:
	visible = SaveManager.is_touch_enabled()
	if not visible:
		return
	var cur: float = Controls.touch_steer
	var rate: float = 5.0 * _sens
	Controls.touch_steer = move_toward(cur, _steer_target, rate * delta * (1.6 if _steer_target == 0.0 else 1.0))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			var name_: String = _hit(st.position)
			if name_ != "":
				_fingers[st.index] = name_
				if name_ == "pause":
					pause_pressed.emit()
		else:
			_fingers.erase(st.index)
		_apply()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		var n2: String = _hit(sd.position)
		if n2 == "pause":
			n2 = ""
		if n2 != "":
			_fingers[sd.index] = n2
		elif _fingers.has(sd.index) and String(_fingers[sd.index]) != "pause":
			_fingers.erase(sd.index)
		_apply()


func _hit(p: Vector2) -> String:
	var best: String = ""
	var best_d: float = 1.0e9
	for k in _rects.keys():
		var r: Rect2 = (_rects[k] as Rect2).grow(10.0)
		if r.has_point(p):
			var d: float = r.get_center().distance_to(p)
			if d < best_d:
				best_d = d
				best = String(k)
	return best


func _apply() -> void:
	var held: Dictionary = {}
	for f in _fingers.values():
		held[String(f)] = true
	Controls.touch_gas = held.has("gas")
	Controls.touch_brake = held.has("brake")
	Controls.touch_hand = held.has("drift")
	var st: float = 0.0
	if held.has("left"):
		st -= 1.0
	if held.has("right"):
		st += 1.0
	_steer_target = st


func _draw() -> void:
	if not visible:
		return
	var op: float = clampf(float(SaveManager.get_setting("touch_opacity", 0.6)), 0.15, 1.0)
	var held: Dictionary = {}
	for f in _fingers.values():
		held[String(f)] = true
	var labels: Dictionary = {"left": "{", "right": "}", "gas": "GAS", "brake": "BRK", "drift": "DRIFT", "pause": "II"}
	for k in _rects.keys():
		var r: Rect2 = _rects[k]
		var on: bool = held.has(k)
		var base: Color = Palette.MAGENTA if k == "gas" else (Palette.RED if k == "brake" else (Palette.ORANGE if k == "drift" else Palette.CYAN))
		draw_rect(r, Color(base.r * 0.25, base.g * 0.25, base.b * 0.3, op * (0.9 if on else 0.55)))
		draw_rect(r, Color(base, op), false, 2.0)
		var lab: String = String(labels[k])
		var sc: float = 2.0 if lab.length() <= 3 else 1.0
		if k == "left" or k == "right":
			continue
		PixelFont.draw_centered(self, lab, r.get_center().x, r.get_center().y - 3.5 * sc, sc, Color(1, 1, 1, op + 0.2))
	# steering arrows drawn as triangles (the font has no left/right arrows)
	for k2 in ["left", "right"]:
		var r2: Rect2 = _rects[k2]
		var c: Vector2 = r2.get_center()
		var d: float = -1.0 if k2 == "left" else 1.0
		var s: float = minf(r2.size.x, r2.size.y) * 0.28
		draw_colored_polygon(PackedVector2Array([c + Vector2(d * s, 0.0), c + Vector2(-d * s * 0.7, -s), c + Vector2(-d * s * 0.7, s)]), Color(1, 1, 1, op + 0.25))
