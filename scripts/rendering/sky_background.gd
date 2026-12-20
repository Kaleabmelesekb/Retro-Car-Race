class_name SkyBackground
extends RefCounted
## Sky gradient, sun, stars and three parallax strips (far hills, near hills, clouds) drawn above the horizon.

var env: Dictionary = {}
var far_tex: Texture2D = null
var near_tex: Texture2D = null
var cloud_tex: Texture2D = null
var stars: PackedVector2Array = PackedVector2Array()
var star_phase: PackedFloat32Array = PackedFloat32Array()


func setup(environment: Dictionary) -> void:
	env = environment
	var key: String = String(env["bg"])
	far_tex = load("res://assets/backgrounds/bg_%s_far.png" % key) as Texture2D
	near_tex = load("res://assets/backgrounds/bg_%s_near.png" % key) as Texture2D
	cloud_tex = load("res://assets/backgrounds/bg_%s_clouds.png" % key) as Texture2D
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	stars.clear()
	star_phase.clear()
	var count: int = int(90.0 * float(env["stars"]))
	for i in count:
		stars.append(Vector2(rng.randf() * Const.BASE_W, rng.randf() * Const.BASE_H * Const.HORIZON_RATIO * 0.85))
		star_phase.append(rng.randf() * TAU)


## scroll: accumulated heading in pixels (positive = world turned right), t: seconds.
func draw(ci: CanvasItem, scroll: float, t: float, horizon: float) -> void:
	var w: float = float(Const.BASE_W)
	var sky: Array = env["sky"]
	var n: int = sky.size()
	var band_h: float = horizon / float(n)
	for i in n:
		var y0: float = floorf(band_h * float(i))
		var y1: float = floorf(band_h * float(i + 1)) + (1.0 if i == n - 1 else 0.0)
		ci.draw_rect(Rect2(0.0, y0, w, y1 - y0 + 1.0), sky[i])
	# stars
	for i in stars.size():
		var tw: float = 0.55 + 0.45 * sin(t * 2.0 + star_phase[i])
		var sx: float = fposmod(stars[i].x - scroll * 0.01, w)
		ci.draw_rect(Rect2(sx, stars[i].y, 1.0, 1.0), Color(1, 1, 1, tw))
	# sun
	var sun: Dictionary = env["sun"]
	if sun["on"]:
		var r: float = float(sun["r"])
		var cx: float = fposmod(w * float(sun["x"]) - scroll * 0.012, w + 2.0 * r) - r * 0.0
		var cy: float = horizon - r * 0.55
		var c1: Color = sun["c1"]
		var c2: Color = sun["c2"]
		var rows: int = int(r * 2.0)
		for j in rows:
			var dy: float = float(j) - r + 0.5
			var half: float = sqrt(maxf(0.0, r * r - dy * dy))
			var y: float = cy + dy
			if y >= horizon:
				break
			if sun["stripes"] and dy > r * 0.1:
				var phase: float = (dy - r * 0.1) / (r * 0.9)
				if int(phase * 7.0) % 2 == 1 and phase > 0.12:
					continue
			ci.draw_rect(Rect2(cx - half, y, half * 2.0, 1.0), c1.lerp(c2, float(j) / float(rows)))
	_strip(ci, cloud_tex, scroll * 0.35 + t * 2.5, horizon - 118.0, 0.55)
	_strip(ci, far_tex, scroll * float(env["bg_speed"][0]) * 30.0, horizon - far_h(), 1.0)
	_strip(ci, near_tex, scroll * float(env["bg_speed"][1]) * 30.0, horizon - near_h(), 1.0)


func far_h() -> float:
	return float(far_tex.get_height()) if far_tex != null else 0.0


func near_h() -> float:
	return float(near_tex.get_height()) if near_tex != null else 0.0


func _strip(ci: CanvasItem, tex: Texture2D, off: float, y: float, alpha: float) -> void:
	if tex == null:
		return
	var tw: float = float(tex.get_width())
	var start: float = -fposmod(off, tw)
	var x: float = start
	while x < float(Const.BASE_W):
		ci.draw_texture(tex, Vector2(floorf(x), floorf(y)), Color(1, 1, 1, alpha))
		x += tw
