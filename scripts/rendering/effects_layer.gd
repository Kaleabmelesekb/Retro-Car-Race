class_name EffectsLayer
extends Node2D
## Screen-space effects drawn above the road: speed lines, tyre smoke, sparks, dust, screen flash and vignette.
## Particles live in fixed-size pools (no per-frame allocation).

const MAX_P := 160

var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _max_life: PackedFloat32Array = PackedFloat32Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _kind: PackedInt32Array = PackedInt32Array()      # 0 smoke, 1 spark, 2 dust
var _next: int = 0
var speed_amount: float = 0.0
var flash: float = 0.0
var flash_color: Color = Color.WHITE
var quality: int = 2
var boosting: bool = false
var time: float = 0.0
var _lines_seed: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_pos.resize(MAX_P)
	_vel.resize(MAX_P)
	_life.resize(MAX_P)
	_max_life.resize(MAX_P)
	_size.resize(MAX_P)
	_kind.resize(MAX_P)
	_life.fill(0.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	for i in 40:
		_lines_seed.append(rng.randf())
	z_index = 5


func emit(kind: int, pos: Vector2, vel: Vector2, life: float, size: float) -> void:
	if _pos.size() < MAX_P:
		return
	if quality == 0 and kind != 1:
		return
	var i: int = _next
	_next = (_next + 1) % MAX_P
	_pos[i] = pos
	_vel[i] = vel
	_life[i] = life
	_max_life[i] = life
	_size[i] = size
	_kind[i] = kind


func sparks(pos: Vector2, count: int) -> void:
	for k in count:
		var a: float = randf_range(-PI, 0.0)
		emit(1, pos, Vector2(cos(a), sin(a)) * randf_range(60.0, 180.0), randf_range(0.25, 0.5), 1.0)


func smoke(pos: Vector2, drift_dir: float) -> void:
	emit(0, pos + Vector2(randf_range(-4.0, 4.0), 0.0), Vector2(-drift_dir * randf_range(5.0, 25.0), randf_range(-22.0, -6.0)), randf_range(0.5, 0.9), randf_range(3.0, 6.0))


func dust(pos: Vector2, color_hint: float) -> void:
	emit(2, pos + Vector2(randf_range(-10.0, 10.0), 0.0), Vector2(randf_range(-30.0, 30.0), randf_range(-35.0, -10.0)), randf_range(0.4, 0.8), randf_range(2.0, 5.0))


func do_flash(c: Color, amount: float) -> void:
	flash_color = c
	flash = amount


func update_fx(dt: float) -> void:
	time += dt
	flash = maxf(0.0, flash - dt * 2.5)
	for i in MAX_P:
		if _life[i] > 0.0:
			_life[i] -= dt
			_pos[i] += _vel[i] * dt
			if _kind[i] == 1:
				var vv: Vector2 = _vel[i]
				vv.y += 260.0 * dt
				_vel[i] = vv
	queue_redraw()


func _draw() -> void:
	var w: float = float(Const.BASE_W)
	var h: float = float(Const.BASE_H)
	# speed lines radiating from the vanishing point
	if speed_amount > 0.05 and quality > 0:
		var c: Vector2 = Vector2(w * 0.5, h * Const.HORIZON_RATIO)
		var count: int = int(lerpf(0.0, 26.0, speed_amount))
		for i in mini(count, _lines_seed.size()):
			var s: float = _lines_seed[i]
			var ang: float = s * TAU
			var phase: float = fposmod(time * (1.2 + s) + s * 7.0, 1.0)
			var r0: float = 70.0 + phase * 330.0
			var r1: float = r0 + 14.0 + phase * 60.0
			var d: Vector2 = Vector2(cos(ang) * 1.5, sin(ang) * 0.8)
			var col: Color = Color(1, 1, 1, 0.10 + 0.25 * speed_amount * phase)
			if boosting:
				col = Color(0.5, 0.95, 1.0, 0.25 + 0.3 * phase)
			draw_line(c + d * r0, c + d * r1, col, 1.0)
	# particles
	for i in MAX_P:
		if _life[i] <= 0.0:
			continue
		var f: float = _life[i] / _max_life[i]
		match _kind[i]:
			1:
				draw_rect(Rect2(_pos[i], Vector2(1.5, 1.5)), Color(1.0, 0.85, 0.3, f))
			0:
				var s2: float = _size[i] * (1.5 - f)
				draw_circle(_pos[i], s2, Color(0.9, 0.9, 0.95, 0.38 * f))
			_:
				draw_circle(_pos[i], _size[i] * (1.4 - f), Color(0.8, 0.65, 0.4, 0.35 * f))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(flash_color.r, flash_color.g, flash_color.b, flash * 0.5))
	# vignette (cheap: four translucent edge bands)
	if quality > 1:
		var a: float = 0.12 + 0.1 * speed_amount
		draw_rect(Rect2(0, 0, w, 10), Color(0, 0, 0, a))
		draw_rect(Rect2(0, h - 10, w, 10), Color(0, 0, 0, a))
