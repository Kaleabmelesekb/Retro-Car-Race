class_name RoadRenderer
extends Node2D
## Segment based pseudo-3D renderer. Road, grass and rumble strips are batched into one triangle array per frame;
## scenery and cars are atlas sprites drawn back to front and clipped against hills.

class GlowLayer extends Node2D:
	var items: Array = []   # [Vector2 pos, float radius, Color color]
	func _draw() -> void:
		for it in items:
			var p: Vector2 = it[0]
			var r: float = it[1]
			var c: Color = it[2]
			draw_circle(p, r, Color(c.r, c.g, c.b, c.a * 0.22))
			draw_circle(p, r * 0.55, Color(c.r, c.g, c.b, c.a * 0.5))
			draw_circle(p, maxf(1.0, r * 0.22), Color(1, 1, 1, c.a * 0.8))

var road: Road = null
var env: Dictionary = {}
var player: Racer = null
var actors: Array = []               # Array of Actor (rivals + traffic), the player is drawn separately
var draw_segs: int = Const.DRAW_SEGS
var time: float = 0.0
var bg_scroll: float = 0.0
var shake: Vector2 = Vector2.ZERO
var player_y_off: float = 0.0        # visual jump / bump of the player car
var speed_fx: float = 0.0            # 0..1 used for the subtle FOV pulse and lines
var show_player: bool = true

var _sky: SkyBackground = SkyBackground.new()
var _glow: GlowLayer = null
var _pts: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _idx: PackedInt32Array = PackedInt32Array()
var _buckets: Array = []
var _sx: PackedFloat32Array = PackedFloat32Array()
var _sy: PackedFloat32Array = PackedFloat32Array()
var _sw: PackedFloat32Array = PackedFloat32Array()
var _sc: PackedFloat32Array = PackedFloat32Array()
var _clip: PackedFloat32Array = PackedFloat32Array()
var _fog: PackedFloat32Array = PackedFloat32Array()
var _horizon: float = 0.0
var _cam_x: float = 0.0
var _cam_y: float = 0.0
var _cam_z: float = 0.0
var _road_cols: Array = []           # [band] -> Color
var _rumble_cols: Array = []
var _zone_ground: Array = []         # zone -> [[l0,l1],[r0,r1]]
var _lane_col: Color = Color.WHITE
var _edge_col: Color = Color.WHITE
var _fog_col: Color = Color.WHITE
var _tint: Color = Color.WHITE
var _windmills: Array = []
var _glow_budget: int = 0


func setup(r: Road, p: Racer) -> void:
	road = r
	env = r.env
	player = p
	_sky.setup(env)
	_horizon = floorf(float(Const.BASE_H) * Const.HORIZON_RATIO)
	_tint = env["tint"]
	_fog_col = env["fog"]
	_lane_col = _mul(env["lane"])
	_edge_col = _mul(env["edge"])
	_road_cols = [_mul(env["road"][0]), _mul(env["road"][1])]
	_rumble_cols = [_mul(env["rumble"][0]), _mul(env["rumble"][1])]
	_zone_ground.clear()
	for z in env["zones"]:
		var zd: Dictionary = z
		var gl: Array = zd["ground_l"]
		var gr: Array = zd["ground_r"]
		_zone_ground.append([[_mul(gl[0]), _mul(gl[1])], [_mul(gr[0]), _mul(gr[1])]])
	_windmills.clear()
	for n in ["windmill_0", "windmill_1", "windmill_2"]:
		_windmills.append(int(SpriteAtlas.ids.get(n, -1)))
	if _glow == null:
		_glow = GlowLayer.new()
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = mat
		add_child(_glow)
	set_draw_distance(draw_segs)


func set_draw_distance(n: int) -> void:
	draw_segs = clampi(n, 80, 500)
	var size: int = draw_segs + 3
	_sx.resize(size)
	_sy.resize(size)
	_sw.resize(size)
	_sc.resize(size)
	_clip.resize(size)
	_fog.resize(size)
	_buckets.clear()
	for i in size:
		_buckets.append([])


func _mul(c: Color) -> Color:
	return Color(c.r * _tint.r, c.g * _tint.g, c.b * _tint.b, 1.0)


## Called every frame by the race controller after the simulation step.
func update_view(dt: float) -> void:
	time += dt
	if player == null or road == null:
		return
	road.ensure(floori(player.z / Const.SEG_LEN) + draw_segs + 40)
	var pct: float = player.speed / VehiclePhysics.SPEED_REF
	bg_scroll += road.curve_at(player.z) * pct * dt * 60.0
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	if road == null or player == null:
		return
	_glow.items.clear()
	_glow_budget = 160
	_cam_z = player.z - Const.CAM_BEHIND
	_cam_x = player.x * Const.ROAD_HALF
	_cam_y = Const.CAM_HEIGHT + road.y_at(player.z)
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	var half_w: float = w * 0.5
	_sky.draw(self, bg_scroll, time, _horizon)
	# base ground colour under the horizon so no gaps show through
	var g0: Array = _zone_ground[0]
	ci_rect(0.0, _horizon, half_w, h - _horizon, (g0[0] as Array)[0])
	ci_rect(half_w, _horizon, half_w, h - _horizon, (g0[1] as Array)[0])

	var d: int = draw_segs
	var i0: int = floori(_cam_z / Const.SEG_LEN)
	var part: float = (_cam_z - float(i0) * Const.SEG_LEN) / Const.SEG_LEN
	var dens: float = float(env["fog_density"])
	var depth: float = Const.CAM_DEPTH
	var maxy: float = h + 40.0
	var xacc: float = 0.0
	var dx: float = -road.curve[road.idx(i0)] * part
	_pts.clear()
	_cols.clear()
	_idx.clear()
	for b in _buckets:
		(b as Array).clear()

	# bucket actors by segment relative to i0
	for a in actors:
		var act: Actor = a
		if not act.alive:
			continue
		var n: int = floori(act.z / Const.SEG_LEN) - i0
		if n >= 1 and n < d:
			(_buckets[n] as Array).append(act)

	# ---- project segments near -> far, building the mesh
	var prev_sx: float = 0.0
	var prev_sy: float = 0.0
	var prev_sw: float = 0.0
	var prev_sc: float = 0.0
	for n in d + 2:
		var i: int = i0 + n
		var slot: int = road.idx(i)
		var z1: float = maxf(float(i) * Const.SEG_LEN - _cam_z, 30.0)
		var z2: float = maxf(float(i + 1) * Const.SEG_LEN - _cam_z, 30.0)
		var ycam1: float = road.elev[road.idx(i - 1)] - _cam_y
		var wf: float = road.width[slot]
		var sc1: float = depth / z1
		var x1: float = half_w + sc1 * (-_cam_x - xacc) * half_w
		var y1: float = _horizon - sc1 * ycam1 * half_w
		var w1: float = sc1 * Const.ROAD_HALF * wf * half_w
		if n == 0:
			prev_sx = x1
			prev_sy = y1
			prev_sw = w1
			prev_sc = sc1
		_sx[n] = x1
		_sy[n] = y1
		_sw[n] = w1
		_sc[n] = sc1
		_clip[n] = maxy
		var fog: float = 1.0 - exp(-pow(float(n) / float(d), 2.0) * dens)
		_fog[n] = fog
		var sc2: float = depth / z2
		var x2: float = half_w + sc2 * (-_cam_x - xacc - dx) * half_w
		var y2: float = _horizon - sc2 * (road.elev[slot] - _cam_y) * half_w
		var w2: float = sc2 * Const.ROAD_HALF * wf * half_w
		if n < d and n > 0 and y2 < y1 and y2 < maxy:
			_emit_segment(i, slot, x1, y1, w1, x2, y2, w2, fog, n)
			maxy = y1
		xacc += dx
		dx += road.curve[slot]
		if n >= d:
			break

	if _pts.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)

	# ---- sprites far -> near
	for n in range(d - 1, 0, -1):
		var i2: int = i0 + n
		var slot2: int = road.idx(i2)
		var clip: float = _clip[n]
		var fog2: float = _fog[n]
		var fade: float = 1.0 - fog2 * 0.85
		var base: int = slot2 * Road.PROPS_PER_SEG
		for k in Road.PROPS_PER_SEG:
			var pid: int = road.prop_sprite[base + k]
			if pid < 0:
				continue
			_draw_prop(pid, road.prop_off[base + k], road.prop_scale[base + k], n, slot2, clip, fade)
		var gk: int = road.gantry[slot2]
		if gk != Road.GANTRY_NONE:
			_draw_gantry(gk, n, clip, fade)
		var bucket: Array = _buckets[n]
		for a2 in bucket:
			_draw_actor(a2 as Actor, n, clip, fade)

	if show_player:
		_draw_player()


func ci_rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _fogged(c: Color, f: float) -> Color:
	return c.lerp(_fog_col, f)


func _quad(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, dx: float, dy: float, col: Color) -> void:
	var base: int = _pts.size()
	_pts.append(Vector2(ax, ay))
	_pts.append(Vector2(bx, by))
	_pts.append(Vector2(cx, cy))
	_pts.append(Vector2(dx, dy))
	for j in 4:
		_cols.append(col)
	_idx.append(base)
	_idx.append(base + 1)
	_idx.append(base + 2)
	_idx.append(base)
	_idx.append(base + 2)
	_idx.append(base + 3)


func _emit_segment(i: int, slot: int, x1: float, y1: float, w1: float, x2: float, y2: float, w2: float, fog: float, n: int) -> void:
	var band: int = posmod(floori(float(i) / float(Const.RUMBLE_LEN)), 2)
	var zg: Array = _zone_ground[clampi(road.zone[slot], 0, _zone_ground.size() - 1)]
	var gl: Color = _fogged((zg[0] as Array)[band], fog)
	var gr: Color = _fogged((zg[1] as Array)[band], fog)
	var sw: float = float(Const.BASE_W)
	# ground left / right
	_quad(0.0, y1, x1 - w1, y1, x2 - w2, y2, 0.0, y2, gl)
	_quad(x1 + w1, y1, sw, y1, sw, y2, x2 + w2, y2, gr)
	# rumble strips
	var r1: float = w1 * 0.1
	var r2: float = w2 * 0.1
	var rc: Color = _fogged(_rumble_cols[band], fog)
	_quad(x1 - w1 - r1, y1, x1 - w1, y1, x2 - w2, y2, x2 - w2 - r2, y2, rc)
	_quad(x1 + w1, y1, x1 + w1 + r1, y1, x2 + w2 + r2, y2, x2 + w2, y2, rc)
	# asphalt
	var wet: float = float(env["wet"])
	var rd: Color = _road_cols[band]
	if wet > 0.0 and band == 0:
		rd = rd.lerp(Color(0.3, 0.3, 0.5), wet * 0.18)
	_quad(x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2, _fogged(rd, fog))
	# edge lines
	var ec: Color = _fogged(_edge_col, fog)
	var e1: float = w1 * 0.025
	var e2: float = w2 * 0.025
	var o1: float = w1 * 0.94
	var o2: float = w2 * 0.94
	_quad(x1 - o1 - e1, y1, x1 - o1 + e1, y1, x2 - o2 + e2, y2, x2 - o2 - e2, y2, ec)
	_quad(x1 + o1 - e1, y1, x1 + o1 + e1, y1, x2 + o2 + e2, y2, x2 + o2 - e2, y2, ec)
	# dashed lane markings on the light band
	if band == 0:
		var lc: Color = _fogged(_lane_col, fog)
		var l1: float = w1 * 0.014
		var l2: float = w2 * 0.014
		for lane in range(1, Const.LANES):
			var f: float = -1.0 + 2.0 * float(lane) / float(Const.LANES)
			var c1: float = x1 + w1 * f
			var c2: float = x2 + w2 * f
			_quad(c1 - l1, y1, c1 + l1, y1, c2 + l2, y2, c2 - l2, y2, lc)
	# start / finish line stripe
	if road.gantry[slot] == Road.GANTRY_FINISH:
		_quad(x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2, _fogged(Color(0.95, 0.95, 0.95), fog))
		var cells: int = 10
		for c in cells:
			if c % 2 == 0:
				var fa: float = -1.0 + 2.0 * float(c) / float(cells)
				var fb: float = -1.0 + 2.0 * float(c + 1) / float(cells)
				_quad(x1 + w1 * fa, y1, x1 + w1 * fb, y1, x2 + w2 * fb, y2, x2 + w2 * fa, y2, _fogged(Color(0.05, 0.05, 0.08), fog))


func _draw_prop(pid: int, off: float, sc: float, n: int, slot: int, clip: float, fade: float) -> void:
	var sprite_id: int = pid
	if _windmills.size() == 3 and sprite_id == int(_windmills[0]):
		sprite_id = int(_windmills[int(time * 6.0) % 3])
	var scale1: float = _sc[n]
	var wf: float = road.width[slot]
	var px: float = Const.PX_UNIT * SpriteAtlas.world_scale(sprite_id) * sc * scale1 * float(Const.BASE_W) * 0.5
	var sz: Vector2 = SpriteAtlas.sprite_size(sprite_id)
	if px * sz.y < 1.0:
		return
	var sx: float = _sx[n] + scale1 * off * Const.ROAD_HALF * wf * float(Const.BASE_W) * 0.5
	if sx + sz.x * px < 0.0 or sx - sz.x * px > float(Const.BASE_W):
		return
	var foot: Vector2 = Vector2(sx, _sy[n])
	if foot.y - sz.y * px > clip:
		return
	var mod: Color = Color(_tint.r, _tint.g, _tint.b, fade)
	SpriteAtlas.draw_at(self, sprite_id, foot, px, mod, clip)
	if SpriteAtlas.glow.has(sprite_id) and _glow_budget > 0:
		var ax: float = SpriteAtlas.meta[sprite_id * 3 + 1]
		var ay: float = SpriteAtlas.meta[sprite_id * 3 + 2]
		for g in SpriteAtlas.glow[sprite_id]:
			if _glow_budget <= 0:
				break
			var gp: Array = g
			var gx: float = foot.x + (float(gp[0]) - ax) * px
			var gy: float = foot.y + (float(gp[1]) - ay) * px
			if gy > clip:
				continue
			_glow_budget -= 1
			var gc: Color = gp[3]
			gc.a = fade * (0.55 + 0.45 * float(env["night"]))
			_glow.items.append([Vector2(gx, gy), maxf(2.0, float(gp[2]) * px * 1.6), gc])


func _draw_gantry(kind: int, n: int, clip: float, fade: float) -> void:
	var s: float = _sc[n]
	var half: float = float(Const.BASE_W) * 0.5
	var sw: float = _sw[n]
	var sx: float = _sx[n]
	var sy: float = _sy[n]
	if sy > clip + 4.0 and n < 3:
		return
	var hgt: float = 1500.0 * s * half
	var pole: float = maxf(1.0, 70.0 * s * half)
	var base_c: Color = Color(0.85, 0.85, 0.9, fade) if kind == Road.GANTRY_FINISH else Color(0.15, 0.85, 1.0, fade)
	var edge: float = sw * 1.12
	draw_rect(Rect2(sx - edge - pole, sy - hgt, pole * 2.0, hgt), base_c)
	draw_rect(Rect2(sx + edge - pole, sy - hgt, pole * 2.0, hgt), base_c)
	var bar_h: float = hgt * 0.22
	var bar_y: float = sy - hgt
	if kind == Road.GANTRY_FINISH:
		var cells: int = 14
		var cw: float = (edge * 2.0) / float(cells)
		for c in cells:
			for r in 2:
				var dark: bool = (c + r) % 2 == 0
				draw_rect(Rect2(sx - edge + cw * float(c), bar_y + bar_h * 0.5 * float(r), cw + 0.5, bar_h * 0.5 + 0.5), Color(0.05, 0.05, 0.1, fade) if dark else Color(0.95, 0.95, 0.95, fade))
	else:
		draw_rect(Rect2(sx - edge, bar_y, edge * 2.0, bar_h), Color(0.08, 0.04, 0.2, fade))
		draw_rect(Rect2(sx - edge, bar_y, edge * 2.0, maxf(1.0, bar_h * 0.12)), Color(1.0, 0.2, 0.7, fade))
		var tsc: float = bar_h / 9.0
		if tsc >= 0.6:
			PixelFont.draw_centered(self, "CHECKPOINT", sx, bar_y + bar_h * 0.18, tsc, Color(0.15, 0.95, 1.0, fade))


func _draw_actor(a: Actor, n: int, clip: float, fade: float) -> void:
	var sid: int = a.sprite_for_steer()
	if sid < 0:
		return
	var i: int = floori(a.z / Const.SEG_LEN)
	var t: float = a.z / Const.SEG_LEN - float(i)
	var s1: float = _sc[n]
	var s2: float = _sc[n + 1]
	var sc: float = lerpf(s1, s2, t)
	var half: float = float(Const.BASE_W) * 0.5
	var slot: int = road.idx(i)
	var wf: float = road.width[slot]
	var sx: float = lerpf(_sx[n], _sx[n + 1], t) + sc * a.x * Const.ROAD_HALF * wf * half
	var sy: float = lerpf(_sy[n], _sy[n + 1], t)
	var px: float = Const.PX_UNIT * SpriteAtlas.world_scale(sid) * sc * half
	if px * SpriteAtlas.sprite_size(sid).y < 1.0:
		return
	if sy > clip + 2.0 and sy - px * SpriteAtlas.sprite_size(sid).y > clip:
		return
	var mod: Color = Color(_tint.r, _tint.g, _tint.b, fade * a.alpha)
	SpriteAtlas.draw_at(self, sid, Vector2(sx, sy), px, mod, clip)
	if a.alpha < 1.0:
		return
	_car_lights(a, sid, Vector2(sx, sy), px, fade, clip)


func _car_lights(a: Actor, sid: int, foot: Vector2, px: float, fade: float, clip: float) -> void:
	if not SpriteAtlas.lights.has(sid):
		return
	var night: float = float(env["night"])
	if not a.braking and night < 0.3:
		return
	var ax: float = SpriteAtlas.meta[sid * 3 + 1]
	var ay: float = SpriteAtlas.meta[sid * 3 + 2]
	for r in SpriteAtlas.lights[sid]:
		var rc: Rect2 = r
		var cx: float = foot.x + (rc.position.x + rc.size.x * 0.5 - ax) * px
		var cy: float = foot.y + (rc.position.y + rc.size.y * 0.5 - ay) * px
		if cy > clip or _glow_budget <= 0:
			continue
		_glow_budget -= 1
		var inten: float = 1.0 if a.braking else 0.45
		_glow.items.append([Vector2(cx, cy), maxf(2.0, rc.size.x * px * (1.7 if a.braking else 1.1)), Color(1.0, 0.12, 0.1, fade * inten)])
		if a.braking:
			draw_rect(Rect2(foot.x + (rc.position.x - ax) * px, foot.y + (rc.position.y - ay) * px, rc.size.x * px, rc.size.y * px), Color(1.0, 0.35, 0.3, fade))


func _draw_player() -> void:
	var sid: int = player.sprite_for_steer()
	if sid < 0:
		return
	var half: float = float(Const.BASE_W) * 0.5
	var sc: float = Const.CAM_DEPTH / Const.CAM_BEHIND
	var foot_y: float = _horizon + sc * Const.CAM_HEIGHT * half
	var px: float = Const.PX_UNIT * SpriteAtlas.world_scale(sid) * sc * half
	var foot: Vector2 = Vector2(half, foot_y + player.bounce * 1.5 + player_y_off)
	# ground shadow
	var sz: Vector2 = SpriteAtlas.sprite_size(sid)
	draw_rect(Rect2(foot.x - sz.x * px * 0.36, foot.y - px * 1.5, sz.x * px * 0.72, px * 3.0), Color(0, 0, 0, 0.35))
	SpriteAtlas.draw_at(self, sid, foot, px, Color(_tint.r, _tint.g, _tint.b, 1.0))
	_car_lights(player, sid, foot, px, 1.0, 1.0e9)
	if player.boost > 0.0 and SpriteAtlas.exhaust.has(sid):
		var ax: float = SpriteAtlas.meta[sid * 3 + 1]
		var ay: float = SpriteAtlas.meta[sid * 3 + 2]
		for p in SpriteAtlas.exhaust[sid]:
			var ep: Vector2 = p
			var ex: float = foot.x + (ep.x - ax) * px
			var ey: float = foot.y + (ep.y - ay) * px
			var fl: float = (4.0 + 3.0 * sin(time * 60.0)) * px * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(ex - px, ey), Vector2(ex + px, ey), Vector2(ex, ey + fl)]), Color(1.0, 0.7, 0.2, 0.95))
			draw_colored_polygon(PackedVector2Array([Vector2(ex - px * 0.5, ey), Vector2(ex + px * 0.5, ey), Vector2(ex, ey + fl * 0.6)]), Color(0.6, 0.9, 1.0, 0.95))


## Screen position of the player's car feet (for particles).
func player_foot() -> Vector2:
	var half: float = float(Const.BASE_W) * 0.5
	var sc: float = Const.CAM_DEPTH / Const.CAM_BEHIND
	return Vector2(half, _horizon + sc * Const.CAM_HEIGHT * half)
