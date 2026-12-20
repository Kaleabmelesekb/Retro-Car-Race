class_name MenuScreen
extends Control
## Base class for every menu: a vertical list of real, working controls (buttons, toggles, sliders, choices)
## drawn with the pixel font. Keyboard, gamepad, mouse and touch all drive the same item list.

const ROW_H := 24.0

var items: Array = []            # Array of Dictionary rows (see add_* helpers)
var focus: int = 0
var list_rect: Rect2 = Rect2(150.0, 112.0, 340.0, 214.0)
var title_text: String = ""
var subtitle_text: String = ""
var time: float = 0.0
var scroll: float = 0.0
var text_scale: float = 2.0
var draw_backdrop: bool = true
var _drag_row: int = -1
var _tops: PackedFloat32Array = PackedFloat32Array()
var _total_h: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = Vector2(Const.BASE_W, Const.BASE_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	build()
	_first_focus()
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


# ---------------------------------------------------------------- overridables
func build() -> void:
	pass


## Return true if the event was consumed.
func on_input(_event: InputEvent) -> bool:
	return false


func on_back() -> void:
	pass


func draw_extra() -> void:
	pass


# ---------------------------------------------------------------- item helpers
func rebuild() -> void:
	var keep: int = focus
	items.clear()
	build()
	focus = clampi(keep, 0, maxi(0, items.size() - 1))
	_ensure_selectable(1)
	queue_redraw()


func add_button(label: String, cb: Callable, enabled: bool = true, note: String = "") -> Dictionary:
	var it: Dictionary = {"kind": "button", "label": label, "cb": cb, "enabled": enabled, "note": note}
	items.append(it)
	return it


func add_toggle(label: String, value: bool, cb: Callable) -> Dictionary:
	var it: Dictionary = {"kind": "toggle", "label": label, "value": value, "cb": cb, "enabled": true}
	items.append(it)
	return it


func add_slider(label: String, value: float, min_v: float, max_v: float, step: float, cb: Callable, fmt: String = "pct") -> Dictionary:
	var it: Dictionary = {"kind": "slider", "label": label, "value": value, "min": min_v, "max": max_v, "step": step, "cb": cb, "fmt": fmt, "enabled": true}
	items.append(it)
	return it


func add_choice(label: String, options: Array, index: int, cb: Callable) -> Dictionary:
	var it: Dictionary = {"kind": "choice", "label": label, "options": options, "value": index, "cb": cb, "enabled": true}
	items.append(it)
	return it


func add_header(text: String) -> void:
	items.append({"kind": "header", "label": text})


func add_label(text: String, color: Color = Palette.GREY_L) -> void:
	items.append({"kind": "label", "label": text, "color": color})


func add_spacer(h: float = 8.0) -> void:
	items.append({"kind": "spacer", "h": h})


func _selectable(it: Dictionary) -> bool:
	var k: String = String(it["kind"])
	return k == "button" or k == "toggle" or k == "slider" or k == "choice"


func _first_focus() -> void:
	focus = 0
	_ensure_selectable(1)


func _ensure_selectable(dir: int) -> void:
	if items.is_empty():
		return
	var n: int = items.size()
	for i in n:
		var idx: int = posmod(focus + i * dir, n)
		if _selectable(items[idx]):
			focus = idx
			return


func _move_focus(dir: int) -> void:
	if items.is_empty():
		return
	var n: int = items.size()
	var idx: int = focus
	for i in n:
		idx = posmod(idx + dir, n)
		if _selectable(items[idx]):
			focus = idx
			AudioManager.ui("move")
			return


# ---------------------------------------------------------------- layout
func _layout() -> void:
	_tops.resize(items.size())
	var y: float = 0.0
	for i in items.size():
		var it: Dictionary = items[i]
		_tops[i] = y
		y += _row_height(it)
	_total_h = y
	# keep the focused row visible
	if focus >= 0 and focus < items.size():
		var top: float = _tops[focus]
		var bot: float = top + _row_height(items[focus])
		if top - scroll < 0.0:
			scroll = top
		elif bot - scroll > list_rect.size.y:
			scroll = bot - list_rect.size.y
	scroll = clampf(scroll, 0.0, maxf(0.0, _total_h - list_rect.size.y))


func _row_height(it: Dictionary) -> float:
	match String(it["kind"]):
		"spacer":
			return float(it["h"])
		"header":
			return ROW_H * 0.9
		"label":
			return ROW_H * 0.7
	return ROW_H


func _row_at(pos: Vector2) -> int:
	if not list_rect.has_point(pos):
		return -1
	var y: float = pos.y - list_rect.position.y + scroll
	for i in items.size():
		if y >= _tops[i] and y < _tops[i] + _row_height(items[i]):
			return i
	return -1


# ---------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if on_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down"):
		_move_focus(1)
	elif event.is_action_pressed("ui_up"):
		_move_focus(-1)
	elif event.is_action_pressed("ui_left"):
		_adjust(-1)
	elif event.is_action_pressed("ui_right"):
		_adjust(1)
	elif event.is_action_pressed("ui_accept"):
		_activate(focus)
	elif event.is_action_pressed("ui_cancel"):
		AudioManager.ui("back")
		on_back()
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var me: InputEventMouseMotion = event
		if _drag_row >= 0:
			_slider_to(_drag_row, me.position)
		else:
			var r: int = _row_at(me.position)
			if r >= 0 and r != focus and _selectable(items[r]):
				focus = r
				AudioManager.ui("move")
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var r2: int = _row_at(mb.position)
				if r2 >= 0 and _selectable(items[r2]):
					focus = r2
					var it: Dictionary = items[r2]
					if String(it["kind"]) == "slider":
						_drag_row = r2
						_slider_to(r2, mb.position)
					elif String(it["kind"]) == "choice":
						var mid: float = list_rect.position.x + list_rect.size.x * 0.5
						_adjust(-1 if mb.position.x < mid else 1)
					else:
						_activate(r2)
			else:
				_drag_row = -1
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll += ROW_H
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll -= ROW_H


func _activate(i: int) -> void:
	if i < 0 or i >= items.size():
		return
	var it: Dictionary = items[i]
	match String(it["kind"]):
		"button":
			if not bool(it["enabled"]):
				AudioManager.ui("error")
				return
			AudioManager.ui("select")
			(it["cb"] as Callable).call()
		"toggle":
			it["value"] = not bool(it["value"])
			AudioManager.ui("select")
			(it["cb"] as Callable).call(it["value"])
		"choice":
			_adjust(1)


func _adjust(dir: int) -> void:
	if focus < 0 or focus >= items.size():
		return
	var it: Dictionary = items[focus]
	match String(it["kind"]):
		"slider":
			var v: float = float(it["value"]) + float(it["step"]) * float(dir)
			_set_slider(it, v)
		"choice":
			var n: int = (it["options"] as Array).size()
			it["value"] = posmod(int(it["value"]) + dir, n)
			AudioManager.ui("slider")
			(it["cb"] as Callable).call(it["value"])
		"toggle":
			it["value"] = not bool(it["value"])
			AudioManager.ui("slider")
			(it["cb"] as Callable).call(it["value"])


func _set_slider(it: Dictionary, v: float) -> void:
	var nv: float = clampf(snappedf(v, float(it["step"])), float(it["min"]), float(it["max"]))
	if is_equal_approx(nv, float(it["value"])):
		return
	it["value"] = nv
	AudioManager.ui("slider")
	(it["cb"] as Callable).call(nv)


func _slider_to(i: int, pos: Vector2) -> void:
	var it: Dictionary = items[i]
	var bar: Rect2 = _slider_rect(i)
	var f: float = clampf((pos.x - bar.position.x) / bar.size.x, 0.0, 1.0)
	_set_slider(it, lerpf(float(it["min"]), float(it["max"]), f))


func _slider_rect(i: int) -> Rect2:
	var y: float = list_rect.position.y + _tops[i] - scroll
	var w: float = list_rect.size.x * 0.4
	return Rect2(list_rect.position.x + list_rect.size.x - w - 8.0, y + ROW_H * 0.5 - 3.0, w, 6.0)


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	_layout()
	if draw_backdrop:
		draw_synth_backdrop()
	draw_extra()
	if title_text != "":
		PixelFont.draw_centered(self, title_text, float(Const.BASE_W) * 0.5, 18.0, 3.0, Palette.ORANGE, Palette.MAGENTA_D)
	if subtitle_text != "":
		PixelFont.draw_centered(self, subtitle_text, float(Const.BASE_W) * 0.5, 50.0, 1.0, Palette.CYAN)
	_draw_items()


func _draw_items() -> void:
	for i in items.size():
		var it: Dictionary = items[i]
		var y: float = list_rect.position.y + _tops[i] - scroll
		var h: float = _row_height(it)
		if y + h < list_rect.position.y or y > list_rect.position.y + list_rect.size.y:
			continue
		var x0: float = list_rect.position.x
		var x1: float = x0 + list_rect.size.x
		var kind: String = String(it["kind"])
		match kind:
			"header":
				PixelFont.draw_text(self, String(it["label"]), Vector2(x0, y + 4.0), 1.0, Palette.CYAN)
				draw_rect(Rect2(x0, y + 15.0, list_rect.size.x, 1.0), Color(Palette.CYAN, 0.35))
			"label":
				PixelFont.draw_text(self, String(it["label"]), Vector2(x0, y + 3.0), 1.0, it["color"])
			"spacer":
				pass
			_:
				var enabled: bool = bool(it["enabled"])
				var focused: bool = i == focus
				if focused:
					var pulse: float = 0.5 + 0.5 * sin(time * 8.0)
					draw_rect(Rect2(x0 - 6.0, y, list_rect.size.x + 12.0, ROW_H - 2.0), Color(Palette.MAGENTA_D, 0.55))
					draw_rect(Rect2(x0 - 6.0, y, 2.0, ROW_H - 2.0), Palette.MAGENTA)
					PixelFont.draw_text(self, ">", Vector2(x0 - 16.0 + pulse * 3.0, y + 5.0), text_scale, Palette.ORANGE)
				var col: Color = Palette.CREAM if enabled else Palette.GREY
				if focused and enabled:
					col = Color.WHITE
				var ty: float = y + (ROW_H - 2.0 - 7.0 * text_scale) * 0.5
				PixelFont.draw_text(self, String(it["label"]), Vector2(x0, ty), text_scale, col, Color(0, 0, 0, 0.6))
				match kind:
					"toggle":
						var on: bool = bool(it["value"])
						PixelFont.draw_right(self, "ON" if on else "OFF", x1, ty, text_scale, Palette.LIME if on else Palette.GREY_L)
					"choice":
						var opts: Array = it["options"]
						var txt: String = String(opts[int(it["value"])]) if not opts.is_empty() else ""
						PixelFont.draw_right(self, txt, x1, ty, text_scale, Palette.CYAN)
						if focused:
							PixelFont.draw_text(self, "<", Vector2(x1 - PixelFont.text_width(txt, text_scale) - 14.0, ty), text_scale, Palette.ORANGE)
							PixelFont.draw_text(self, ">", Vector2(x1 + 4.0, ty), text_scale, Palette.ORANGE)
					"slider":
						var bar: Rect2 = _slider_rect(i)
						draw_rect(bar, Color(0, 0, 0, 0.6))
						var f: float = inverse_lerp(float(it["min"]), float(it["max"]), float(it["value"]))
						draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), Palette.CYAN)
						draw_rect(Rect2(bar.position.x + bar.size.x * f - 2.0, bar.position.y - 2.0, 4.0, bar.size.y + 4.0), Palette.CREAM)
						var label: String = "%d%%" % int(round(float(it["value"]) * 100.0)) if String(it["fmt"]) == "pct" else "%.2f" % float(it["value"])
						PixelFont.draw_right(self, label, bar.position.x - 6.0, ty + 2.0, 1.0, Palette.CREAM)
					"button":
						var note: String = String(it.get("note", ""))
						if note != "":
							PixelFont.draw_right(self, note, x1, ty + 2.0, 1.0, Palette.ORANGE_L)
	# scroll hints
	if _total_h > list_rect.size.y:
		if scroll > 1.0:
			PixelFont.draw_centered(self, "{", list_rect.position.x + list_rect.size.x * 0.5, list_rect.position.y - 10.0, 1.0, Palette.CYAN)
		if scroll < _total_h - list_rect.size.y - 1.0:
			PixelFont.draw_centered(self, "}", list_rect.position.x + list_rect.size.x * 0.5, list_rect.position.y + list_rect.size.y + 2.0, 1.0, Palette.CYAN)


## Shared retro backdrop: dusk gradient, striped sun and an endless perspective grid.
func draw_synth_backdrop() -> void:
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	var hor: float = h * 0.52
	var bands: int = 14
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var c: Color = Palette.MIDNIGHT.lerp(Palette.MAGENTA_D, t * t).lerp(Palette.ORANGE, maxf(0.0, t - 0.7) * 2.0)
		draw_rect(Rect2(0.0, floorf(hor / float(bands) * float(i)), w, hor / float(bands) + 1.0), c)
	var cx: float = w * 0.5
	var r: float = 52.0
	for j in int(r * 2.0):
		var dy: float = float(j) - r
		var half: float = sqrt(maxf(0.0, r * r - dy * dy))
		var y: float = hor - r * 0.9 + float(j)
		if y >= hor:
			break
		if dy > 0.0 and int((dy / r) * 7.0) % 2 == 1:
			continue
		draw_rect(Rect2(cx - half, y, half * 2.0, 1.0), Palette.YELLOW.lerp(Palette.MAGENTA, float(j) / (r * 2.0)))
	draw_rect(Rect2(0.0, hor, w, h - hor), Palette.MIDNIGHT)
	var gl: Color = Color(Palette.MAGENTA, 0.8)
	draw_rect(Rect2(0.0, hor, w, 1.0), Palette.CYAN)
	for k in 12:
		var f: float = fposmod(float(k) / 12.0 + time * 0.18, 1.0)
		var y2: float = hor + (h - hor) * f * f
		draw_rect(Rect2(0.0, y2, w, 1.0), Color(gl, 0.15 + 0.5 * f))
	for k in range(-10, 11):
		var xe: float = cx + float(k) * 80.0
		draw_line(Vector2(cx + float(k) * 6.0, hor), Vector2(xe, h), Color(gl, 0.35), 1.0)


# ---------------------------------------------------------------- shared drawing helpers
func panel(r: Rect2, accent: Color = Palette.CYAN, alpha: float = 0.7) -> void:
	draw_rect(r, Color(0.03, 0.02, 0.1, alpha))
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1.0), accent)
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 1.0, r.size.x, 1.0), Color(accent, 0.35))


func stat_bar(x: float, y: float, w: float, f: float, label: String, col: Color = Palette.CYAN) -> void:
	PixelFont.draw_text(self, label, Vector2(x, y), 1.0, Palette.CREAM)
	var bx: float = x + 70.0
	var bw: float = w - 70.0
	draw_rect(Rect2(bx, y, bw, 7.0), Color(0, 0, 0, 0.6))
	var cells: int = 10
	for i in cells:
		if float(i) / float(cells) < f - 0.001:
			draw_rect(Rect2(bx + 1.0 + (bw - 2.0) / float(cells) * float(i), y + 1.0, (bw - 2.0) / float(cells) - 1.0, 5.0), col)


func wrap_text(text: String, max_chars: int) -> Array:
	var lines: Array = []
	var cur: String = ""
	for word in text.split(" ", false):
		if cur == "":
			cur = word
		elif cur.length() + 1 + word.length() <= max_chars:
			cur += " " + word
		else:
			lines.append(cur)
			cur = word
	if cur != "":
		lines.append(cur)
	return lines


func draw_wrapped(text: String, pos: Vector2, max_chars: int, scale: float, color: Color, line_h: float = 10.0) -> float:
	var y: float = pos.y
	for l in wrap_text(text, max_chars):
		PixelFont.draw_text(self, String(l), Vector2(pos.x, y), scale, color)
		y += line_h
	return y


func focused_desc() -> String:
	if focus >= 0 and focus < items.size():
		return String((items[focus] as Dictionary).get("desc", ""))
	return ""
