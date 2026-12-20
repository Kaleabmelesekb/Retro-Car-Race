class_name Road
extends RefCounted
## Road geometry + scenery for one race.
##
## Two flavours share the same storage:
##  * finite circuits built from a track layout string (see tools/lib/road_ref.py for the grammar and a Python mirror)
##  * an endless procedural highway stored in a ring buffer and generated on demand (ensure())
##
## Segments are addressed by their ABSOLUTE index i (world z = i * SEG_LEN); idx(i) maps to the storage slot.
## elev[slot] is the elevation at the FAR end of the segment, the near end is elev[slot - 1].

const HILL_UNIT := 100.0
const START_FLAT := 50
const END_EASE := 60
const PROPS_PER_SEG := 6
const RING := 4096
const SURF_NORMAL := 0
const SURF_BRIDGE := 1
const SURF_ROUGH := 2
const SIGN_ENTER := 2.4
const SIGN_EXIT := 1.2

const GANTRY_NONE := 0
const GANTRY_FINISH := 1
const GANTRY_CHECK := 2

var env: Dictionary = {}
var env_id: String = "coast"
var endless: bool = false
var slots: int = 0              # number of storage slots (lap length for circuits, RING for endless)
var length: float = 0.0         # world length of one lap (circuits)

var curve: PackedFloat32Array = PackedFloat32Array()
var elev: PackedFloat32Array = PackedFloat32Array()
var width: PackedFloat32Array = PackedFloat32Array()
var zone: PackedInt32Array = PackedInt32Array()
var surface: PackedInt32Array = PackedInt32Array()
var gantry: PackedInt32Array = PackedInt32Array()

var prop_sprite: PackedInt32Array = PackedInt32Array()      # slot * PROPS_PER_SEG + k, -1 = empty
var prop_off: PackedFloat32Array = PackedFloat32Array()     # lateral offset in road units (negative = left)
var prop_scale: PackedFloat32Array = PackedFloat32Array()   # extra scale multiplier
var prop_col: PackedFloat32Array = PackedFloat32Array()     # collision half width in road units, 0 = none

var checkpoint_z: PackedFloat64Array = PackedFloat64Array() # lap-relative distances of checkpoints (finish line = 0)

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _generated: int = 0         # absolute count of segments produced so far
var _cur_y: float = 0.0
var _w: float = 1.0
var _w_target: float = 1.0
var _zone_i: int = 0
var _surf: int = 0
var _zone_timer: int = 0
var _difficulty_seed: int = 0


# ----------------------------------------------------------------------------------------------- construction

static func from_track(t: TrackData) -> Road:
	SpriteAtlas.ensure_loaded()
	var r: Road = Road.new()
	r.env_id = t.environment
	r.env = Environments.get_env(t.environment)
	r.rng.seed = t.scenery_seed
	r.endless = false
	r._build_layout(t.layout)
	r._finish_circuit()
	r._alloc_props(r.slots)
	for i in r.slots:
		r._populate(i)
	r._scan_signs(0, r.slots)
	r._decorate_start()
	r._place_gantries()
	return r


static func make_endless(t: TrackData, seed_value: int) -> Road:
	SpriteAtlas.ensure_loaded()
	var r: Road = Road.new()
	r.env_id = t.environment
	r.env = Environments.get_env(t.environment)
	r.rng.seed = seed_value
	r.endless = true
	r.slots = RING
	r.length = RING * Const.SEG_LEN
	r.curve.resize(RING)
	r.elev.resize(RING)
	r.width.resize(RING)
	r.zone.resize(RING)
	r.surface.resize(RING)
	r.gantry.resize(RING)
	r._alloc_props(RING)
	r._add_road(0, START_FLAT, 0, 0.0, 0.0)
	r.ensure(Const.DRAW_SEGS + 200)
	return r


func _alloc_props(n: int) -> void:
	prop_sprite.resize(n * PROPS_PER_SEG)
	prop_sprite.fill(-1)
	prop_off.resize(n * PROPS_PER_SEG)
	prop_scale.resize(n * PROPS_PER_SEG)
	prop_col.resize(n * PROPS_PER_SEG)
	prop_off.fill(0.0)
	prop_scale.fill(1.0)
	prop_col.fill(0.0)
	if gantry.size() != n:
		gantry.resize(n)
		gantry.fill(0)


# ----------------------------------------------------------------------------------------------- layout DSL

static func _ease_in(a: float, b: float, p: float) -> float:
	return a + (b - a) * p * p


static func _ease_in_out(a: float, b: float, p: float) -> float:
	return a + (b - a) * (-cos(p * PI) / 2.0 + 0.5)


func _build_layout(layout: String) -> void:
	_w = 1.0
	_w_target = 1.0
	_zone_i = 0
	_surf = 0
	_add_road(0, START_FLAT, 0, 0.0, 0.0)
	var text: String = layout.replace("\n", ";").replace("\t", " ")
	for raw in text.split(";", false):
		var tok: PackedStringArray = String(raw).strip_edges().split(" ", false)
		if tok.is_empty():
			continue
		var c: String = tok[0].to_upper()
		match c:
			"S":
				_add_road(0, _int_arg(tok, 1), 0, 0.0, 0.0)
			"C":
				var n: int = _int_arg(tok, 1)
				var q: int = floori(n / 4.0)
				_add_road(q, n - 2 * q, q, _flt_arg(tok, 2), _flt_arg(tok, 3))
			"H":
				var n2: int = _int_arg(tok, 1)
				var q2: int = floori(n2 / 4.0)
				_add_road(q2, n2 - 2 * q2, q2, 0.0, _flt_arg(tok, 2))
			"R":
				_add_road(_int_arg(tok, 1), _int_arg(tok, 2), _int_arg(tok, 3), _flt_arg(tok, 4), _flt_arg(tok, 5))
			"W":
				_w_target = _flt_arg(tok, 1)
			"Z":
				_zone_i = Environments.zone_index(env, tok[1] if tok.size() > 1 else "default")
			"U":
				_surf = _int_arg(tok, 1)
			_:
				push_warning("Road: unknown layout token '%s'" % raw)


static func _int_arg(tok: PackedStringArray, i: int) -> int:
	return tok[i].to_int() if i < tok.size() else 0


static func _flt_arg(tok: PackedStringArray, i: int) -> float:
	return tok[i].to_float() if i < tok.size() else 0.0


func _finish_circuit() -> void:
	var y0: float = _cur_y
	for n in END_EASE:
		_w += (1.0 - _w) * 0.12
		_push_seg(0.0, _ease_in_out(y0, 0.0, float(n + 1) / float(END_EASE)))
	slots = curve.size()
	length = float(slots) * Const.SEG_LEN
	zone.resize(slots)
	surface.resize(slots)


func _add_road(enter: int, hold: int, leave: int, c: float, hill: float) -> void:
	var start_y: float = _cur_y
	var end_y: float = start_y + hill * HILL_UNIT
	var total: int = enter + hold + leave
	if total <= 0:
		return
	var ft: float = float(total)
	for n in enter:
		_push_seg(_ease_in(0.0, c, float(n) / maxf(1.0, float(enter))), _ease_in_out(start_y, end_y, float(n) / ft))
	for n in hold:
		_push_seg(c, _ease_in_out(start_y, end_y, float(enter + n) / ft))
	for n in leave:
		_push_seg(_ease_in_out(c, 0.0, float(n) / maxf(1.0, float(leave))), _ease_in_out(start_y, end_y, float(enter + hold + n) / ft))


## Appends one segment. Circuits append to growing arrays, the endless road writes into its ring buffer.
func _push_seg(c: float, y: float) -> void:
	_w += (_w_target - _w) * 0.04
	_cur_y = y
	if endless:
		var slot: int = _generated % RING
		curve[slot] = c
		elev[slot] = y
		width[slot] = _w
		zone[slot] = _zone_i
		surface[slot] = _surf
		gantry[slot] = 0
		for k in PROPS_PER_SEG:
			prop_sprite[slot * PROPS_PER_SEG + k] = -1
		_populate(_generated)
	else:
		curve.append(c)
		elev.append(y)
		width.append(_w)
		zone.append(_zone_i)
		surface.append(_surf)
	_generated += 1


# ----------------------------------------------------------------------------------------------- endless generation

## Makes sure segments up to absolute index `upto` exist (no-op for circuits).
func ensure(upto: int) -> void:
	if not endless:
		return
	while _generated <= upto:
		_gen_section()


func _gen_section() -> void:
	var ramp: float = clampf(float(_generated) / 7000.0, 0.0, 1.0)
	var zones: Array = env["zones"]
	_zone_timer -= 1
	if _zone_timer <= 0:
		_zone_i = 0 if _generated < 200 else rng.randi_range(0, zones.size() - 1)
		_zone_timer = rng.randi_range(5, 9)
	var from: int = _generated
	var r: float = rng.randf()
	if r < 0.28:
		_add_road(0, rng.randi_range(20, 70), 0, 0.0, _pick_hill(0.25))
	elif r < 0.66:
		var n: int = rng.randi_range(40, 110)
		var q: int = floori(n / 4.0)
		var dir: float = 1.0 if rng.randf() < 0.5 else -1.0
		_add_road(q, n - 2 * q, q, dir * rng.randf_range(1.2, 2.6 + 2.4 * ramp), _pick_hill(0.5))
	elif r < 0.84:
		var n2: int = rng.randi_range(40, 90)
		var q2: int = floori(n2 / 4.0)
		_add_road(q2, n2 - 2 * q2, q2, 0.0, _pick_hill(1.0))
	else:
		# S bend: two opposite curves back to back
		var n3: int = rng.randi_range(36, 70)
		var q3: int = floori(n3 / 4.0)
		var mag: float = rng.randf_range(1.6, 2.8 + 2.2 * ramp)
		var d3: float = 1.0 if rng.randf() < 0.5 else -1.0
		_add_road(q3, n3 - 2 * q3, q3, d3 * mag, 0.0)
		_add_road(q3, n3 - 2 * q3, q3, -d3 * mag, 0.0)
	_scan_signs(from, _generated)


func _pick_hill(prob: float) -> float:
	if rng.randf() >= prob:
		return 0.0
	var mag: float = rng.randf_range(6.0, 26.0)
	var sgn: float = 1.0 if rng.randf() < 0.5 else -1.0
	if _cur_y > 3200.0:
		sgn = -1.0
	elif _cur_y < -1400.0:
		sgn = 1.0
	return sgn * mag


# ----------------------------------------------------------------------------------------------- scenery

func _populate(i: int) -> void:
	var slot: int = i % slots if slots > 0 else i
	var zones: Array = env["zones"]
	var zi: int = clampi(zone[slot], 0, zones.size() - 1)
	var zd: Dictionary = zones[zi]
	var rules: Array = zd["rules"]
	var ri: int = 0
	for rule in rules:
		var rd: Dictionary = rule
		var side: int = int(rd.get("side", 0))
		var every: int = int(rd.get("every", 0))
		var do_left: bool = false
		var do_right: bool = false
		if every > 0:
			if (i + ri * 7) % every == 0:
				do_left = side <= 0
				do_right = side >= 0
		else:
			var p: float = float(rd.get("p", 0.0))
			if side <= 0:
				do_left = rng.randf() < p
			if side >= 0:
				do_right = rng.randf() < p
		if do_left:
			_place_rule(slot, rd, -1.0)
		if do_right:
			_place_rule(slot, rd, 1.0)
		ri += 1


func _place_rule(slot: int, rd: Dictionary, side: float) -> void:
	var s: Variant = rd["s"]
	var sname: String = ""
	if s is Array:
		var arr: Array = s
		sname = String(arr[rng.randi() % arr.size()])
	else:
		sname = String(s)
	if not SpriteAtlas.ids.has(sname):
		return
	var id: int = int(SpriteAtlas.ids[sname])
	if rng.randf() < 0.5 and SpriteAtlas.flip_of[id] >= 0:
		id = SpriteAtlas.flip_of[id]
	var off: Array = rd.get("off", [1.4, 2.0])
	var lo: float = float(off[0])
	var hi: float = float(off[1])
	var x: float = side * (lo if hi <= lo else rng.randf_range(lo, hi))
	var sc: float = 1.0
	if rd.has("sv"):
		var sv: Array = rd["sv"]
		sc = rng.randf_range(float(sv[0]), float(sv[1]))
	_put(slot, id, x, sc, float(rd.get("col", 0.0)))


## Stores a prop in the first free slot (or replaces the last one if the segment is full).
func _put(slot: int, id: int, x: float, sc: float, col: float) -> void:
	var base: int = slot * PROPS_PER_SEG
	var k: int = PROPS_PER_SEG - 1
	for j in PROPS_PER_SEG:
		if prop_sprite[base + j] < 0:
			k = j
			break
	prop_sprite[base + k] = id
	prop_off[base + k] = x
	prop_scale[base + k] = sc
	prop_col[base + k] = col


func _put_named(abs_seg: int, sprite_name: String, x: float, col: float = 0.0, sc: float = 1.0) -> void:
	if abs_seg < 0 or not SpriteAtlas.ids.has(sprite_name):
		return
	if endless and abs_seg <= _generated - RING + 8:
		return
	var slot: int = abs_seg % slots
	_put(slot, int(SpriteAtlas.ids[sprite_name]), x, sc, col)


## Curve warning signs and chevrons, derived from the curve profile of segments [from, to).
func _scan_signs(from_abs: int, to_abs: int) -> void:
	var in_curve: bool = false
	var dir: float = 1.0
	var count: int = 0
	var chevrons: bool = String(env["curve_sign"]) == "sign_chevron"
	for i in range(from_abs, to_abs):
		var c: float = curve[i % slots]
		if not in_curve and absf(c) >= SIGN_ENTER:
			in_curve = true
			dir = 1.0 if c > 0.0 else -1.0
			count = 0
			_put_named(i - 10, "sign_curve_r" if dir > 0.0 else "sign_curve_r_f", dir * 1.3)
		elif in_curve and absf(c) < SIGN_EXIT:
			in_curve = false
		if in_curve:
			if chevrons and absf(c) >= 3.0 and count % 4 == 0:
				_put_named(i, "sign_chevron" if dir > 0.0 else "sign_chevron_f", -dir * 1.22)
			count += 1


func _decorate_start() -> void:
	var line: int = Const.LINE_SEG
	_put_named(line + 3, "stand", 1.75, 0.2)
	_put_named(line + 3, "stand_f", -1.75, 0.2)
	_put_named(line - 14, "bb_apex", 1.95, 0.15)
	_put_named(line - 24, "bb_arcade", -1.95, 0.15)


func _place_gantries() -> void:
	checkpoint_z.clear()
	gantry.fill(0)
	gantry[Const.LINE_SEG % slots] = GANTRY_FINISH
	for k in range(1, Const.CHECKPOINTS_PER_LAP):
		var s: int = Const.LINE_SEG + int(round(float(slots) * float(k) / float(Const.CHECKPOINTS_PER_LAP)))
		gantry[s % slots] = GANTRY_CHECK
		checkpoint_z.append(float(s - Const.LINE_SEG) * Const.SEG_LEN)


# ----------------------------------------------------------------------------------------------- queries

func idx(i: int) -> int:
	return posmod(i, slots)


func line_z() -> float:
	return float(Const.LINE_SEG) * Const.SEG_LEN


func y_at(z: float) -> float:
	var f: float = z / Const.SEG_LEN
	var i: int = floori(f)
	return lerpf(elev[idx(i - 1)], elev[idx(i)], f - float(i))


## Rise per world unit travelled (positive = uphill).
func slope_at(z: float) -> float:
	var i: int = floori(z / Const.SEG_LEN)
	return (elev[idx(i)] - elev[idx(i - 1)]) / Const.SEG_LEN


func curve_at(z: float) -> float:
	return curve[idx(floori(z / Const.SEG_LEN))]


func width_at(z: float) -> float:
	return width[idx(floori(z / Const.SEG_LEN))]


func surface_at(z: float) -> int:
	return surface[idx(floori(z / Const.SEG_LEN))]


func zone_name_at(z: float) -> String:
	var names: Array = env["zone_names"]
	var zi: int = clampi(zone[idx(floori(z / Const.SEG_LEN))], 0, names.size() - 1)
	return String(names[zi])


## Closed 2D outline of the circuit for mini-maps and previews (normalised into the unit square).
func outline(points: int = 120) -> PackedVector2Array:
	var n: int = slots
	var pts: PackedVector2Array = PackedVector2Array()
	var pos: Vector2 = Vector2.ZERO
	var heading: float = 0.0
	var raw: PackedVector2Array = PackedVector2Array()
	raw.resize(n + 1)
	raw[0] = pos
	for i in n:
		heading += curve[i] * 0.0062
		pos += Vector2(cos(heading), sin(heading))
		raw[i + 1] = pos
	var drift: Vector2 = raw[n]
	var mn: Vector2 = Vector2(1.0e9, 1.0e9)
	var mx: Vector2 = Vector2(-1.0e9, -1.0e9)
	for i in n + 1:
		raw[i] -= drift * (float(i) / float(n))   # force the loop to close
		mn = Vector2(minf(mn.x, raw[i].x), minf(mn.y, raw[i].y))
		mx = Vector2(maxf(mx.x, raw[i].x), maxf(mx.y, raw[i].y))
	var span: float = maxf(mx.x - mn.x, mx.y - mn.y)
	if span < 0.001:
		span = 1.0
	var off: Vector2 = Vector2((span - (mx.x - mn.x)) * 0.5, (span - (mx.y - mn.y)) * 0.5)
	for k in points:
		var i2: int = clampi(int(float(k) / float(points) * float(n)), 0, n)
		pts.append((raw[i2] - mn + off) / span)
	return pts
