class_name Hud
extends Control
## Heads-up display, drawn entirely with the pixel font. The race controller pushes a state dictionary every frame.

var s: Dictionary = {}
var kmh_mult: float = 1.0
var unit_label: String = "KM/H"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = Vector2(Const.BASE_W, Const.BASE_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if int(SaveManager.get_setting("speed_unit", 0)) == 1:
		kmh_mult = 0.621371
		unit_label = "MPH"


func update_state(state: Dictionary) -> void:
	s = state
	queue_redraw()


func _panel(r: Rect2, accent: Color = Palette.CYAN) -> void:
	draw_rect(r, Color(0.03, 0.02, 0.1, 0.62))
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1.0), accent)


func _draw() -> void:
	if s.is_empty():
		return
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	var mode: String = String(s.get("mode", ""))
	var racing_mode: bool = mode == Const.MODE_ARCADE
	_draw_speed(h)
	if racing_mode:
		_draw_position()
	_draw_timing(w, mode)
	_draw_score(w, mode)
	if racing_mode or mode == Const.MODE_TIME_ATTACK:
		_draw_minimap(w, h)
	_draw_drift(w, h)
	_draw_popups(w, h)
	_draw_center(w, h)
	if bool(s.get("show_fps", false)):
		PixelFont.draw_text(self, "FPS %d" % int(s.get("fps", 0)), Vector2(4, h - 10), 1.0, Color(1, 1, 1, 0.7))


func _draw_speed(h: float) -> void:
	var kmh: int = int(round(float(s.get("speed", 0.0)) * kmh_mult))
	_panel(Rect2(6, h - 64, 132, 58))
	var txt: String = "%d" % kmh
	PixelFont.draw_right(self, txt, 98.0, h - 58.0, 4.0, Palette.CREAM, Color(0.0, 0.0, 0.0, 0.7))
	PixelFont.draw_text(self, unit_label, Vector2(102, h - 40), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "G%d" % int(s.get("gear", 1)), Vector2(102, h - 56), 2.0, Palette.ORANGE)
	# rpm bar
	var rpm: float = clampf(float(s.get("rpm", 0.0)), 0.0, 1.0)
	var bx: float = 10.0
	var by: float = h - 22.0
	var bw: float = 124.0
	draw_rect(Rect2(bx, by, bw, 6), Color(0, 0, 0, 0.6))
	var segs: int = 20
	for i in segs:
		var f: float = float(i) / float(segs)
		if f < rpm:
			var col: Color = Palette.CYAN if f < 0.6 else (Palette.ORANGE if f < 0.85 else Palette.MAGENTA)
			draw_rect(Rect2(bx + (bw / float(segs)) * float(i) + 0.5, by + 1.0, bw / float(segs) - 1.5, 4.0), col)
	# boost
	var boost: float = float(s.get("boost", 0.0))
	if boost > 0.0:
		draw_rect(Rect2(bx, by - 8.0, bw * clampf(boost / 2.6, 0.0, 1.0), 3.0), Color(0.5, 0.95, 1.0))
		PixelFont.draw_text(self, "BOOST", Vector2(bx, by - 18.0), 1.0, Color(0.5, 0.95, 1.0))


func _draw_position() -> void:
	_panel(Rect2(6, 6, 96, 44), Palette.MAGENTA)
	var rank: int = int(s.get("rank", 1))
	var total: int = int(s.get("total", 1))
	PixelFont.draw_text(self, "POS", Vector2(12, 11), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "%d" % rank, Vector2(12, 21), 3.0, Palette.CREAM, Color(0, 0, 0, 0.7))
	PixelFont.draw_text(self, "/%d" % total, Vector2(40, 31), 2.0, Color(1, 1, 1, 0.6))
	PixelFont.draw_text(self, "LAP", Vector2(68, 11), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "%d/%d" % [int(s.get("lap", 1)), int(s.get("laps", 1))], Vector2(68, 21), 2.0, Palette.CREAM)


func _draw_timing(w: float, mode: String) -> void:
	var cx: float = w * 0.5
	if float(s.get("time_left", -1.0)) >= 0.0:
		var tl: float = float(s["time_left"])
		var col: Color = Palette.CREAM if tl > 10.0 else Palette.MAGENTA
		_panel(Rect2(cx - 44, 6, 88, 34), Palette.ORANGE)
		PixelFont.draw_centered(self, "TIME", cx, 10.0, 1.0, Palette.ORANGE)
		PixelFont.draw_centered(self, "%d" % int(ceil(tl)), cx, 20.0, 3.0, col, Color(0, 0, 0, 0.7))
		return
	_panel(Rect2(cx - 58, 6, 116, 34), Palette.ORANGE)
	PixelFont.draw_centered(self, Const.fmt_time(float(s.get("time", 0.0))), cx, 10.0, 2.0, Palette.CREAM, Color(0, 0, 0, 0.7))
	var best: float = float(s.get("best_lap", -1.0))
	var lab: String = "BEST " + (Const.fmt_time(best) if best > 0.0 else "--:--.---")
	PixelFont.draw_centered(self, lab, cx, 29.0, 1.0, Palette.CYAN)
	var delta: String = String(s.get("delta", ""))
	if delta != "" and float(s.get("delta_t", 0.0)) > 0.0:
		var neg: bool = delta.begins_with("-")
		PixelFont.draw_centered(self, delta, cx, 44.0, 2.0, Color(0.3, 1.0, 0.5) if neg else Color(1.0, 0.35, 0.35), Color(0, 0, 0, 0.8))


func _draw_score(w: float, mode: String) -> void:
	if mode == Const.MODE_FREE_DRIVE:
		return
	_panel(Rect2(w - 118, 6, 112, 34), Palette.CYAN)
	PixelFont.draw_text(self, "SCORE", Vector2(w - 112, 10), 1.0, Palette.CYAN)
	PixelFont.draw_right(self, Const.fmt_int(int(s.get("score", 0))), w - 10.0, 21.0, 2.0, Palette.CREAM, Color(0, 0, 0, 0.7))
	if mode == Const.MODE_ENDLESS:
		PixelFont.draw_right(self, "%.1f KM" % float(s.get("distance_km", 0.0)), w - 10.0, 44.0, 1.0, Palette.ORANGE)


func _draw_minimap(w: float, h: float) -> void:
	var pts: PackedVector2Array = s.get("map", PackedVector2Array())
	if pts.size() < 3:
		return
	var size: float = 60.0
	var o: Vector2 = Vector2(w - size - 12.0, h - size - 12.0)
	draw_rect(Rect2(o - Vector2(4, 4), Vector2(size + 8, size + 8)), Color(0.03, 0.02, 0.1, 0.55))
	var poly: PackedVector2Array = PackedVector2Array()
	for p in pts:
		poly.append(o + p * size)
	poly.append(poly[0])
	draw_polyline(poly, Color(1, 1, 1, 0.55), 2.0)
	for d in s.get("dots", []):
		var dd: Array = d
		var u: float = float(dd[0])
		var idx: int = clampi(int(u * float(pts.size())), 0, pts.size() - 1)
		var c: Color = dd[1]
		var r: float = 2.5 if bool(dd[2]) else 1.5
		draw_circle(o + pts[idx] * size, r, c)


func _draw_drift(w: float, h: float) -> void:
	var pend: float = float(s.get("pending", 0.0))
	if bool(s.get("drifting", false)) and pend > 0.0:
		var mult: int = int(s.get("mult", 1))
		_panel(Rect2(w * 0.5 - 60, h - 70, 120, 34), Palette.ORANGE)
		PixelFont.draw_centered(self, "DRIFT x%d" % mult, w * 0.5, h - 66.0, 2.0, Palette.ORANGE, Color(0, 0, 0, 0.8))
		PixelFont.draw_centered(self, "+%s" % Const.fmt_int(int(pend)), w * 0.5, h - 48.0, 1.0, Palette.CREAM)


func _draw_popups(w: float, h: float) -> void:
	var y: float = h * 0.30
	for p in s.get("popups", []):
		var pp: Array = p
		var age: float = float(pp[2])
		var a: float = clampf(1.0 - maxf(0.0, age - 1.2) / 0.6, 0.0, 1.0)
		var col: Color = pp[1]
		col.a = a
		var slide: float = minf(1.0, age * 8.0)
		PixelFont.draw_centered(self, String(pp[0]), w * 0.5, y - (1.0 - slide) * 8.0, 2.0, col, Color(0, 0, 0, a * 0.8))
		y += 18.0


func _draw_center(w: float, h: float) -> void:
	var cd: String = String(s.get("countdown", ""))
	if cd != "":
		var sc: float = 8.0 if cd.length() < 3 else 6.0
		var col: Color = Palette.ORANGE if cd != "GO!" else Color(0.4, 1.0, 0.5)
		PixelFont.draw_centered(self, cd, w * 0.5, h * 0.28, sc, col, Color(0, 0, 0, 0.8))
	var banner: String = String(s.get("banner", ""))
	if banner != "":
		PixelFont.draw_centered(self, banner, w * 0.5, h * 0.4, 3.0, Palette.CREAM, Color(0, 0, 0, 0.8))
		var sub: String = String(s.get("banner_sub", ""))
		if sub != "":
			PixelFont.draw_centered(self, sub, w * 0.5, h * 0.4 + 30.0, 1.0, Palette.CYAN)
