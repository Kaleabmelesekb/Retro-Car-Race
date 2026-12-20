class_name PixelFont
extends RefCounted
## Draws text from the 5x7 bitmap font atlas (assets/fonts/pixel_font.png). All caps, fixed advance.
## Cell layout: 6x8 px, 16 columns, ASCII 32..127.

const CELL_W := 6
const CELL_H := 8
const GLYPH_W := 5
const GLYPH_H := 7
const COLS := 16

static var texture: Texture2D = null
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	texture = load(Const.FONT_PATH) as Texture2D
	if texture == null:
		push_error("PixelFont: could not load %s - import the project assets first." % Const.FONT_PATH)


static func text_width(text: String, scale: float = 1.0) -> float:
	if text.is_empty():
		return 0.0
	return float(text.length() * CELL_W - 1) * scale


static func draw_text(ci: CanvasItem, text: String, pos: Vector2, scale: float = 1.0, color: Color = Color.WHITE, shadow: Color = Color(0, 0, 0, 0)) -> void:
	ensure_loaded()
	if texture == null:
		return
	if shadow.a > 0.0:
		_run(ci, text, pos + Vector2(scale, scale), scale, shadow)
	_run(ci, text, pos, scale, color)


static func draw_centered(ci: CanvasItem, text: String, center_x: float, y: float, scale: float = 1.0, color: Color = Color.WHITE, shadow: Color = Color(0, 0, 0, 0)) -> void:
	draw_text(ci, text, Vector2(center_x - text_width(text, scale) * 0.5, y), scale, color, shadow)


static func draw_right(ci: CanvasItem, text: String, right_x: float, y: float, scale: float = 1.0, color: Color = Color.WHITE, shadow: Color = Color(0, 0, 0, 0)) -> void:
	draw_text(ci, text, Vector2(right_x - text_width(text, scale), y), scale, color, shadow)


## Text with a 1-unit outline (4 offset copies) - used on top of busy scenery.
static func draw_outlined(ci: CanvasItem, text: String, pos: Vector2, scale: float, color: Color, outline: Color) -> void:
	ensure_loaded()
	if texture == null:
		return
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_run(ci, text, pos + (o as Vector2) * scale, scale, outline)
	_run(ci, text, pos, scale, color)


static func _run(ci: CanvasItem, text: String, pos: Vector2, scale: float, color: Color) -> void:
	var x: float = pos.x
	var gw: float = GLYPH_W * scale
	var gh: float = GLYPH_H * scale
	for i in text.length():
		var code: int = text.unicode_at(i)
		if code >= 97 and code <= 122:
			code -= 32  # lower case folds to upper case
		if code > 32 and code < 128:
			var idx: int = code - 32
			var sx: float = float((idx % COLS) * CELL_W)
			var sy: float = float((idx / COLS) * CELL_H)
			ci.draw_texture_rect_region(texture, Rect2(x, pos.y, gw, gh), Rect2(sx, sy, GLYPH_W, GLYPH_H), color)
		x += CELL_W * scale
