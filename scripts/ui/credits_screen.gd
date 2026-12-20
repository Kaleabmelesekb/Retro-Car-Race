class_name CreditsScreen
extends MenuScreen
## Scrolling credits.

const LINES := [
	"APEX '89", "THE ROAD NEVER ENDS.", "",
	"A RETRO ARCADE RACING GAME", "",
	"DESIGN AND CODE", "BUILT WITH GODOT 4 AND GDSCRIPT", "",
	"ART", "EVERY SPRITE, FONT AND BACKDROP IS", "GENERATED PROCEDURALLY BY THE PYTHON", "SCRIPTS IN THE TOOLS FOLDER", "",
	"MUSIC AND SOUND", "ORIGINAL SYNTHWAVE TRACKS AND EFFECTS", "SYNTHESISED FROM SCRATCH - NO SAMPLES", "",
	"ROAD ENGINE", "SEGMENT BASED PSEUDO-3D PROJECTION", "",
	"NO PAID OR ONLINE SERVICES ARE USED", "",
	"THANK YOU FOR DRIVING", "",
]


func _ready() -> void:
	title_text = "CREDITS"
	list_rect = Rect2(240.0, 316.0, 160.0, 30.0)
	super._ready()


func build() -> void:
	add_button("BACK", func() -> void: GameState.go("title"))


func on_back() -> void:
	GameState.go("title")


func draw_extra() -> void:
	var y: float = 330.0 - fposmod(time * 18.0, float(LINES.size()) * 14.0 + 270.0)
	for i in LINES.size():
		var ly: float = y + float(i) * 14.0
		if ly > 66.0 and ly < 302.0:
			var a: float = clampf(minf(ly - 66.0, 302.0 - ly) / 24.0, 0.0, 1.0)
			var big: bool = i < 2
			PixelFont.draw_centered(self, String(LINES[i]), float(Const.BASE_W) * 0.5, ly, 2.0 if big else 1.0, Color(Palette.CREAM if not big else Palette.ORANGE, a))
