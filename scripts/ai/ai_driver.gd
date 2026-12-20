class_name AIDriver
extends RefCounted
## Computes driving inputs for AI racers. Four personalities:
##  aggressive - carries more speed, hunts for gaps and leans on rivals that are alongside
##  defensive  - brakes early, holds the racing line and weaves to block a car closing in from behind
##  balanced   - clean racing line, overtakes only when clearly faster
##  speed      - highest pace, rarely avoids contact, makes occasional big mistakes
##
## All of them make mistakes (skill dependent), avoid traffic and overtake slower cars.

const LOOK_SEGS := 22

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var difficulty: float = 0.5       # 0..1 from the track


func setup(seed_value: int, diff: float) -> void:
	rng.seed = seed_value
	difficulty = clampf(diff, 0.0, 1.0)


## Returns Vector4(throttle, brake, steer, handbrake 0/1)
func drive(r: Racer, others: Array, player: Racer, road: Road, dt: float, racing: bool) -> Vector4:
	if not racing:
		return Vector4(0, 1, 0, 0)
	var v: VehicleData = r.vehicle
	var p: String = r.personality
	var pace: float = 0.86 + 0.1 * r.skill + 0.05 * difficulty
	match p:
		"aggressive":
			pace += 0.015
		"defensive":
			pace -= 0.02
		"speed":
			pace += 0.03
	# rubber band relative to the player
	if player != null:
		var gap_segs: float = (player.z - r.z) / Const.SEG_LEN
		pace += clampf(gap_segs / 400.0, -0.04, 0.06)
	var target_v: float = v.top_speed * pace

	# --- upcoming curvature: slow down for it and aim for the inside line
	var seg: int = floori(r.z / Const.SEG_LEN)
	var look: int = LOOK_SEGS + int(r.speed / 18.0)
	var max_c: float = 0.0
	var sum_c: float = 0.0
	for k in range(2, look, 3):
		var c: float = road.curve[road.idx(seg + k)]
		sum_c += c
		if absf(c) > absf(max_c):
			max_c = c
	var corner: float = absf(max_c)
	var corner_k: float = 0.075 if p == "aggressive" or p == "speed" else 0.092
	target_v *= 1.0 - clampf(corner * corner_k, 0.0, 0.5)

	# --- lateral target: racing line plus overtaking / blocking offsets
	var line: float = clampf(signf(max_c) * minf(corner / 3.5, 1.0) * 0.4, -0.5, 0.5)
	var want_x: float = line
	var blocked: Actor = null
	var best_gap: float = 1.0e9
	var behind: Actor = null
	var behind_gap: float = 1.0e9
	for o in others:
		var oa: Actor = o
		if oa == r or not oa.alive:
			continue
		var dz: float = oa.z - r.z
		if dz > 0.0 and dz < 2600.0 and absf(oa.x - r.x) < r.half_width + oa.half_width + 0.12:
			if dz < best_gap:
				best_gap = dz
				blocked = oa
		elif dz < 0.0 and dz > -1800.0 and absf(oa.x - r.x) < 0.45:
			if -dz < behind_gap:
				behind_gap = -dz
				behind = oa
	var throttle: float = 1.0
	var brake: float = 0.0
	if blocked != null:
		# pass on the side with more room
		var side: float = 1.0 if blocked.x < 0.0 else -1.0
		if absf(blocked.x) < 0.1:
			side = 1.0 if r.x <= 0.0 else -1.0
		want_x = clampf(blocked.x + side * (blocked.half_width + r.half_width + 0.22), -0.85, 0.85)
		if blocked.speed < r.speed - 5.0 and best_gap < 700.0:
			target_v = minf(target_v, blocked.speed + 6.0)
		if p == "defensive":
			target_v = minf(target_v, blocked.speed + 14.0)
	elif behind != null and p == "defensive" and behind_gap < 1500.0 and behind.speed > r.speed:
		want_x = clampf(behind.x, -0.7, 0.7)       # weave to block
	elif p == "aggressive" and player != null:
		var dzp: float = player.z - r.z
		if absf(dzp) < 500.0 and absf(player.x - r.x) < 0.5:
			want_x = clampf(player.x + signf(r.x - player.x) * 0.16, -0.8, 0.8)   # lean on the player

	# --- mistakes
	r.ai_mistake = maxf(0.0, r.ai_mistake - dt)
	var mistake_rate: float = (1.0 - r.skill) * (0.12 + 0.2 * difficulty) * (2.0 if p == "speed" else 1.0)
	if r.ai_mistake <= 0.0 and rng.randf() < mistake_rate * dt * (1.0 + corner * 0.3):
		r.ai_mistake = rng.randf_range(0.5, 1.1)
		r.ai_mistake_dir = 1.0 if rng.randf() < 0.5 else -1.0
	var mistake_bias: float = 0.0
	if r.ai_mistake > 0.0:
		mistake_bias = r.ai_mistake_dir * 0.45
		target_v *= 0.9

	# --- steering: feed-forward for the curve + proportional pull toward want_x
	var ff: float = VehiclePhysics.steer_for_curve(r, road.curve_at(r.z))
	var err: float = want_x - r.x
	var steer: float = ff + clampf(err * 2.0 - r.lat_vel * 0.45, -0.9, 0.9) + mistake_bias
	if r.offroad:
		steer = clampf(-r.x * 2.5, -1.0, 1.0)
		target_v = minf(target_v, v.top_speed * 0.5)

	# --- speed control
	if r.speed > target_v + 3.0:
		throttle = 0.0
		if r.speed > target_v + 22.0:
			brake = clampf((r.speed - target_v - 20.0) / 40.0, 0.2, 1.0)
	var hb: float = 0.0
	if p == "speed" and corner > 3.6 and r.speed > 130.0 and absf(steer) > 0.5:
		hb = 1.0   # the fast drivers slide the big corners
	return Vector4(throttle, brake, clampf(steer, -1.0, 1.0), hb)
