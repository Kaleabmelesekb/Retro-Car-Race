class_name GarageScreen
extends MenuScreen
## Garage: browse the six cars, compare stats, select an owned car or buy a new one with credits.

var idx: int = 0
var pending_buy: String = ""


func _ready() -> void:
	title_text = "GARAGE"
	list_rect = Rect2(30.0, 232.0, 270.0, 100.0)
	idx = maxi(0, Const.VEHICLE_IDS.find(GameState.car_id))
	super._ready()


func _cur() -> VehicleData:
	return GameState.get_vehicle(Const.VEHICLE_IDS[idx])


func build() -> void:
	var names: Array = []
	for id in Const.VEHICLE_IDS:
		names.append(GameState.get_vehicle(id).display_name)
	add_choice("CAR", names, idx, _on_car)
	var v: VehicleData = _cur()
	var owned: bool = GameState.is_car_unlocked(v.id)
	if owned:
		var sel: bool = GameState.car_id == v.id
		add_button("SELECTED" if sel else "SELECT THIS CAR", _select, not sel)
	else:
		var afford: bool = GameState.credits() >= v.cost
		add_button("BUY  $%s" % Const.fmt_int(v.cost), _buy, afford, "" if afford else "NEED $%s" % Const.fmt_int(v.cost - GameState.credits()))
	add_button("BACK", func() -> void: GameState.go("mode_select"))


func _on_car(i: int) -> void:
	idx = i
	rebuild()


func _select() -> void:
	GameState.select_car(_cur().id)
	rebuild()


func _buy() -> void:
	if GameState.buy_car(_cur().id):
		AudioManager.play_jingle("unlock")
		GameState.select_car(_cur().id)
	rebuild()


func on_back() -> void:
	GameState.go("mode_select")


func draw_extra() -> void:
	var v: VehicleData = _cur()
	var owned: bool = GameState.is_car_unlocked(v.id)
	# showroom pad
	panel(Rect2(330.0, 62.0, 280.0, 118.0), Palette.MAGENTA)
	var cx: float = 470.0
	for k in 4:
		draw_rect(Rect2(cx - 70.0 + float(k) * 6.0, 160.0 + float(k) * 2.0, 140.0 - float(k) * 12.0, 1.0), Color(Palette.CYAN, 0.5 - float(k) * 0.1))
	var frames: PackedInt32Array = Actor.car_frames(v.model, v.paint)
	var f: int = int(time * 1.2) % 5
	var seq: Array = [0, 1, 2, 0, 3, 4]
	var fid: int = frames[int(seq[int(time * 1.1) % seq.size()])]
	if fid >= 0:
		var tint: Color = Color.WHITE if owned else Color(0.35, 0.35, 0.45, 1.0)
		SpriteAtlas.draw_at(self, fid, Vector2(cx, 158.0), 2.9, tint)
	if not owned:
		PixelFont.draw_centered(self, "LOCKED", cx, 82.0, 2.0, Palette.MAGENTA)
	PixelFont.draw_text(self, v.category, Vector2(338.0, 68.0), 1.0, Palette.CYAN)
	# stats
	panel(Rect2(330.0, 188.0, 280.0, 144.0), Palette.CYAN)
	PixelFont.draw_text(self, v.display_name, Vector2(340.0, 196.0), 2.0, Palette.ORANGE)
	PixelFont.draw_right(self, "%d KM/H" % int(v.top_speed), 602.0, 200.0, 1.0, Palette.CREAM)
	stat_bar(340.0, 220.0, 120.0, v.stat_speed(), "SPEED")
	stat_bar(340.0, 232.0, 120.0, v.stat_accel(), "ACCEL")
	stat_bar(340.0, 244.0, 120.0, v.stat_handling(), "HANDLING")
	stat_bar(340.0, 256.0, 120.0, v.stat_brake(), "BRAKES")
	stat_bar(340.0, 268.0, 120.0, v.stat_drift(), "DRIFT", Palette.ORANGE)
	draw_wrapped(v.description, Vector2(470.0, 220.0), 22, 1.0, Palette.CREAM, 10.0)
	PixelFont.draw_text(self, "CREDITS $%s" % Const.fmt_int(GameState.credits()), Vector2(340.0, 316.0), 1.0, Palette.GOLD)
	if owned:
		PixelFont.draw_right(self, "OWNED", 602.0, 316.0, 1.0, Palette.LIME)
	else:
		PixelFont.draw_right(self, "PRICE $%s" % Const.fmt_int(v.cost), 602.0, 316.0, 1.0, Palette.MAGENTA)
