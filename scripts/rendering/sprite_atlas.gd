class_name SpriteAtlas
extends RefCounted
## Lookup tables over the generated atlas (AtlasData). One texture for every sprite => batched draw calls.

static var texture: Texture2D = null
static var ids: Dictionary = {}                      # sprite name -> int id
static var names: PackedStringArray = PackedStringArray()
static var src: PackedFloat32Array = PackedFloat32Array()    # 4 per id: x, y, w, h
static var meta: PackedFloat32Array = PackedFloat32Array()   # 3 per id: world scale, anchor x, anchor y
static var flip_of: PackedInt32Array = PackedInt32Array()    # id of the mirrored variant or -1
static var glow: Dictionary = {}                     # id -> Array of [x, y, radius, Color]
static var lights: Dictionary = {}                   # id -> Array of Rect2 (tail lights, sprite pixel space)
static var exhaust: Dictionary = {}                  # id -> Array of Vector2
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	texture = load(AtlasData.TEXTURE_PATH) as Texture2D
	if texture == null:
		push_error("SpriteAtlas: could not load %s - open the project in the Godot editor once (or run `godot --headless --import`) so assets are imported." % AtlasData.TEXTURE_PATH)
	var sprites: Dictionary = AtlasData.SPRITES
	var count: int = sprites.size()
	src.resize(count * 4)
	meta.resize(count * 3)
	flip_of.resize(count)
	names.resize(count)
	var i: int = 0
	for key in sprites.keys():
		var d: Array = sprites[key]
		ids[key] = i
		names[i] = key
		src[i * 4] = d[0]
		src[i * 4 + 1] = d[1]
		src[i * 4 + 2] = d[2]
		src[i * 4 + 3] = d[3]
		meta[i * 3] = d[4]
		meta[i * 3 + 1] = d[5]
		meta[i * 3 + 2] = d[6]
		flip_of[i] = -1
		i += 1
	for key in ids.keys():
		var fk: String = String(key) + "_f"
		if ids.has(fk):
			flip_of[ids[key]] = ids[fk]
	for key in AtlasData.GLOW.keys():
		if not ids.has(key):
			continue
		var arr: Array = []
		for g in AtlasData.GLOW[key]:
			arr.append([float(g[0]), float(g[1]), float(g[2]), Color.html(g[3])])
		glow[ids[key]] = arr
	for key in AtlasData.CAR_LIGHTS.keys():
		if not ids.has(key):
			continue
		var rects: Array = []
		for r in AtlasData.CAR_LIGHTS[key]:
			rects.append(Rect2(r[0], r[1], r[2] - r[0] + 1, r[3] - r[1] + 1))
		lights[ids[key]] = rects
	for key in AtlasData.CAR_EXHAUST.keys():
		if not ids.has(key):
			continue
		var pts: Array = []
		for p in AtlasData.CAR_EXHAUST[key]:
			pts.append(Vector2(p[0], p[1]))
		exhaust[ids[key]] = pts


## Returns -1 (and warns once) when a sprite is missing.
static func id_of(sprite_name: String) -> int:
	ensure_loaded()
	if ids.has(sprite_name):
		return ids[sprite_name]
	push_warning("SpriteAtlas: unknown sprite '%s'" % sprite_name)
	return -1


static func sprite_size(id: int) -> Vector2:
	return Vector2(src[id * 4 + 2], src[id * 4 + 3])


static func world_scale(id: int) -> float:
	return meta[id * 3]


## Draws sprite `id` with its anchor (bottom centre / car ground point) at `foot`, scaled so that one sprite
## pixel covers `px` screen pixels. `clip_y` crops anything below that screen row (hill occlusion).
static func draw_at(ci: CanvasItem, id: int, foot: Vector2, px: float, modulate: Color = Color.WHITE, clip_y: float = 1.0e9) -> void:
	var w: float = src[id * 4 + 2]
	var h: float = src[id * 4 + 3]
	var ax: float = meta[id * 3 + 1]
	var ay: float = meta[id * 3 + 2]
	var dx: float = foot.x - ax * px
	var dy: float = foot.y - ay * px
	var dw: float = w * px
	var dh: float = h * px
	var sh: float = h
	if dy + dh > clip_y:
		var vis: float = clip_y - dy
		if vis <= 0.0:
			return
		sh = h * vis / dh
		dh = vis
	ci.draw_texture_rect_region(texture, Rect2(dx, dy, dw, dh), Rect2(src[id * 4], src[id * 4 + 1], w, sh), modulate)
