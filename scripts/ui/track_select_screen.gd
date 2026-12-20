class_name TrackSelectScreen
extends MenuScreen
## Track selection with a live preview of the selected world (sky, parallax, road colours) and its stats.

var idx: int = 0
var sky: SkyBackground = SkyBackground.new()
var _sky_env: String = ""
var _info: Dictionary = {}    # track id -> {outline, km}


func _ready() -> void:
	list_rect = Rect2(30.0, 244.0, 280.0, 90.0)
	idx = maxi(0, Const.TRACK_IDS.find(GameState.track_id))
	title_text = "ENDLESS SCENERY" if GameState.mode == Const.MODE_ENDLESS else "SELECT TRACK"
	super._ready()
	draw_backdrop = false


func _tid() -> String:
	return Const.TRACK_IDS[idx]


func _track() -> TrackData:
	return GameState.get_track(_tid())


func build() -> void:
	var names: Array = []
	for id in Const.TRACK_IDS:
		names.append(GameState.get_track(id).display_name)
	add_choice("TRACK", names, idx, _on_track)
	var tid: String = _tid()
	var open: bool = GameState.is_track_unlocked(tid)
	add_button("START  " + Const.mode_title(GameState.mode), _start, open, "" if open else "LOCKED")
	add_button("BACK", func() -> void: GameState.go("mode_select"))


func _on_track(i: int) -> void:
	idx = i
	rebuild()


func _start() -> void:
	GameState.select_track(_tid())
	GameState.start_race(GameState.mode, _tid())


func on_back() -> void:
	GameState.go("mode_select")


func _data_for(id: String) -> Dictionary:
	if not _info.has(id):
		var rd: Road = Road.from_track(GameState.get_track(id))
		_info[id] = {"outline": rd.outline(110), "km": rd.length / 129600.0}
	return _info[id]


func draw_extra() -> void:
	var t: TrackData = _track()
	var env: Dictionary = Environments.get_env(t.environment)
	if _sky_env != t.environment:
		_sky_env = t.environment
		sky.setup(env)
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	var hor: float = 150.0
	sky.draw(self, time * 12.0, time, hor)
	var g: Array = env["ground_l"]
	var gr: Array = env["ground_r"]
	draw_rect(Rect2(0.0, hor, w * 0.5, h - hor), g[0])
	draw_rect(Rect2(w * 0.5, hor, w * 0.5, h - hor), gr[0])
	# static perspective road
	var rd: Array = env["road"]
	var rb: Array = env["rumble"]
	var bands: int = 22
	for i in bands:
		var p0: float = float(i) / float(bands)
		var p1: float = float(i + 1) / float(bands)
		var f0: float = pow(p0, 2.0)
		var f1: float = pow(p1, 2.0)
		var y0: float = hor + (h - hor) * f0
		var y1: float = hor + (h - hor) * f1
		var hw0: float = 4.0 + 330.0 * f0
		var hw1: float = 4.0 + 330.0 * f1
		var band: int = (i + int(time * 8.0)) % 2
		var cs: Color = rb[band]
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - hw0 * 1.12, y0), Vector2(w * 0.5 + hw0 * 1.12, y0), Vector2(w * 0.5 + hw1 * 1.12, y1), Vector2(w * 0.5 - hw1 * 1.12, y1)]), cs)
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - hw0, y0), Vector2(w * 0.5 + hw0, y0), Vector2(w * 0.5 + hw1, y1), Vector2(w * 0.5 - hw1, y1)]), rd[band])
		if band == 0:
			var l0: float = hw0 * 0.02
			var l1: float = hw1 * 0.02
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - l0, y0), Vector2(w * 0.5 + l0, y0), Vector2(w * 0.5 + l1, y1), Vector2(w * 0.5 - l1, y1)]), env["lane"])
	# darken the lower area so text stays readable
	draw_rect(Rect2(0.0, 232.0, w, h - 232.0), Color(0.02, 0.0, 0.1, 0.78))
	# info panel
	var info: Dictionary = _data_for(t.id)
	panel(Rect2(326.0, 240.0, 288.0, 106.0), Palette.CYAN, 0.2)
	PixelFont.draw_text(self, t.display_name, Vector2(334.0, 246.0), 2.0, Palette.ORANGE)
	PixelFont.draw_text(self, t.subtitle, Vector2(334.0, 264.0), 1.0, Palette.CYAN)
	var line_y: float = 278.0
	PixelFont.draw_text(self, "LENGTH %.1f KM" % float(info["km"]), Vector2(334.0, line_y), 1.0, Palette.CREAM)
	var laps_txt: String = "%d LAPS" % t.laps if GameState.mode == Const.MODE_ARCADE else ("3 LAPS" if GameState.mode == Const.MODE_TIME_ATTACK else "OPEN ROAD")
	PixelFont.draw_text(self, laps_txt, Vector2(334.0, line_y + 11.0), 1.0, Palette.CREAM)
	PixelFont.draw_text(self, "DIFFICULTY", Vector2(334.0, line_y + 22.0), 1.0, Palette.CREAM)
	for s in 5:
		draw_rect(Rect2(404.0 + float(s) * 8.0, line_y + 22.0, 6.0, 7.0), Palette.ORANGE if s < t.difficulty else Color(1, 1, 1, 0.15))
	var rec: Dictionary = GameState.record_for(t.id)
	if GameState.mode == Const.MODE_ENDLESS:
		var e: Dictionary = SaveManager.progress["endless"]
		PixelFont.draw_text(self, "BEST SCORE " + Const.fmt_int(int(e["best_score"])), Vector2(334.0, line_y + 36.0), 1.0, Palette.GOLD)
		PixelFont.draw_text(self, "BEST DIST %.1f KM" % float(e["best_distance"]), Vector2(334.0, line_y + 47.0), 1.0, Palette.GOLD)
	else:
		var bl: float = float(rec["best_lap"])
		PixelFont.draw_text(self, "BEST LAP " + (Const.fmt_time(bl) if bl > 0.0 else "--:--.---"), Vector2(334.0, line_y + 36.0), 1.0, Palette.GOLD)
		var bp: int = int(rec["best_pos"])
		PixelFont.draw_text(self, "BEST POS " + (str(bp) if bp > 0 else "-"), Vector2(334.0, line_y + 47.0), 1.0, Palette.GOLD)
	# minimap
	var pts: PackedVector2Array = info["outline"]
	var o: Vector2 = Vector2(540.0, 256.0)
	var poly: PackedVector2Array = PackedVector2Array()
	for p in pts:
		poly.append(o + p * 64.0)
	poly.append(poly[0])
	draw_polyline(poly, Palette.CREAM, 2.0)
	draw_circle(poly[0], 3.0, Palette.MAGENTA)
	if not GameState.is_track_unlocked(t.id):
		var prev: String = t.unlock_after
		var pn: String = GameState.get_track(prev).display_name if prev != "" else "?"
		PixelFont.draw_text(self, "PODIUM ON " + pn + " TO UNLOCK", Vector2(30.0, 236.0), 1.0, Palette.MAGENTA)
