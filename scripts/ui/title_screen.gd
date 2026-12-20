class_name TitleScreen
extends MenuScreen
## Title: live pseudo-3D road in the background with the car cruising along, logo and the main menu.

var road: Road = null
var demo: Racer = null
var renderer: RoadRenderer = null
var logo: Texture2D = null


func _ready() -> void:
	draw_backdrop = false
	list_rect = Rect2(236.0, 172.0, 168.0, 150.0)
	_setup_demo()
	logo = load(Const.LOGO_PATH) as Texture2D
	super._ready()
	AudioManager.play_music("menu")


func _setup_demo() -> void:
	road = Road.from_track(GameState.get_track("coast"))
	demo = Racer.new()
	demo.setup(GameState.get_vehicle("aurelia"))
	demo.z = road.line_z()
	demo.speed = 120.0
	renderer = RoadRenderer.new()
	renderer.show_behind_parent = true
	add_child(renderer)
	renderer.setup(road, demo)
	renderer.set_draw_distance(170)


func build() -> void:
	add_button("PLAY", func() -> void: GameState.go("mode_select"))
	add_button("GARAGE", func() -> void: GameState.go("garage"))
	add_button("RECORDS", func() -> void: GameState.go("records"))
	add_button("SETTINGS", func() -> void: GameState.go("settings"))
	add_button("CREDITS", func() -> void: GameState.go("credits"))
	add_button("QUIT", func() -> void: get_tree().quit())


func on_back() -> void:
	pass


func _process(delta: float) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var want: float = 0.35 * sin(t * 0.5)
	var steer: float = VehiclePhysics.steer_for_curve(demo, road.curve_at(demo.z)) + clampf((want - demo.x) * 2.0 - demo.lat_vel * 0.45, -0.9, 0.9)
	VehiclePhysics.step(demo, 1.0 if demo.speed < 170.0 else 0.0, 0.0, clampf(steer, -1.0, 1.0), false, minf(delta, 0.05), road)
	renderer.update_view(delta)
	super._process(delta)


func draw_extra() -> void:
	var w: float = float(Const.BASE_W)
	draw_rect(Rect2(0.0, 0.0, w, 118.0), Color(0.02, 0.0, 0.1, 0.35))
	draw_rect(Rect2(226.0, 164.0, 188.0, 164.0), Color(0.02, 0.0, 0.1, 0.55))
	if logo != null:
		draw_texture(logo, Vector2(floorf((w - float(logo.get_width())) * 0.5), 26.0))
	PixelFont.draw_centered(self, Const.TAGLINE, w * 0.5, 100.0, 1.0, Palette.CYAN, Color(0, 0, 0, 0.8))
	PixelFont.draw_text(self, "V" + Const.VERSION, Vector2(6.0, float(Const.BASE_H) - 10.0), 1.0, Color(1, 1, 1, 0.5))
	PixelFont.draw_right(self, "CREDITS $%s" % Const.fmt_int(GameState.credits()), w - 6.0, float(Const.BASE_H) - 10.0, 1.0, Palette.GOLD)
