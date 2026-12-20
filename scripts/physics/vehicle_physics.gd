class_name VehiclePhysics
extends RefCounted
## Arcade driving model. Speeds are km/h, lateral position is in road units (1.0 = road edge).
## Pure functions over a Racer so the player, the AI and the tests all share exactly the same dynamics.

const MAX_X := 2.6
const SPEED_REF := 300.0


## Advance one car by dt seconds. Inputs: throttle/brake 0..1, steer -1..1, handbrake bool.
static func step(r: Racer, throttle: float, brake: float, steer: float, handbrake: bool, dt: float, road: Road) -> void:
	var v: VehicleData = r.vehicle
	var top: float = v.top_speed
	var spd: float = r.speed
	r.collide_cd = maxf(0.0, r.collide_cd - dt)

	# --- boost from drift exits
	var boosting: bool = r.boost > 0.0
	if boosting:
		r.boost = maxf(0.0, r.boost - dt)
	var cap: float = top * (1.1 if boosting else 1.0)

	# --- off road
	r.offroad = absf(r.x) > Const.OFFROAD_X
	if r.offroad:
		cap = minf(cap, top * (0.22 + 0.4 * v.offroad))

	# --- longitudinal
	var k_a: float = lerpf(0.32, 0.9, v.accel) * (1.9 if boosting else 1.0)
	if throttle > 0.0:
		var target: float = cap * 1.02
		if spd < target:
			spd += maxf((target - spd) * k_a, 14.0) * throttle * dt
	else:
		spd -= (3.0 + spd * 0.025) * dt
	r.braking = brake > 0.05
	if brake > 0.0:
		spd -= (55.0 + 150.0 * v.brake) * brake * dt
	if handbrake:
		spd -= 38.0 * dt
	if spd > cap:
		spd -= (spd - cap) * minf(1.0, 3.0 * dt) + 30.0 * dt * (1.0 if r.offroad else 0.0)
	# hills
	var slope: float = road.slope_at(r.z)
	spd -= slope * 120.0 * (spd / SPEED_REF) * dt * 60.0 * 0.5
	if road.surface_at(r.z) == Road.SURF_ROUGH:
		spd -= 6.0 * dt
	spd = clampf(spd, 0.0, 420.0)

	# --- drift state machine
	var was_drifting: bool = r.drifting
	if not r.drifting:
		if handbrake and absf(steer) > 0.3 and spd > 90.0:
			r.drifting = true
			r.drift_dir = signf(steer)
			r.drift_time = 0.0
	else:
		r.drift_time += dt
		spd -= 9.0 * dt
		if not handbrake or spd < 70.0 or r.offroad:
			r.drifting = false
		elif signf(steer) == -r.drift_dir and absf(steer) > 0.6:
			r.drift_dir = signf(steer)   # allow a flick to switch direction
	if was_drifting and not r.drifting:
		if r.drift_time > 0.8 and not r.offroad:
			r.boost = maxf(r.boost, minf(2.6, r.drift_time * 0.45 * (0.5 + v.drift)))
		r.drift_time = 0.0

	# --- lateral
	var pct: float = spd / SPEED_REF
	var authority: float = (1.7 + 1.5 * v.handling) * clampf(spd / 70.0, 0.0, 1.0)
	authority *= 1.0 - 0.28 * clampf(spd / top, 0.0, 1.0)
	var grip: float = 9.0 + 6.0 * v.handling
	var cf_k: float = 0.62
	var eff_steer: float = steer
	if r.drifting:
		authority *= 1.3
		grip = 3.2 + 2.0 * (1.0 - v.drift)
		cf_k *= 0.55
		eff_steer = clampf(steer * 0.7 + r.drift_dir * 0.55, -1.0, 1.0)
	var curve: float = road.curve_at(r.z)
	var target_lat: float = eff_steer * authority * (0.35 + pct) - curve * pct * pct * cf_k * 1.6
	r.lat_vel = lerpf(r.lat_vel, target_lat, clampf(grip * dt, 0.0, 1.0))
	r.x += r.lat_vel * dt
	if absf(r.x) > MAX_X:
		r.x = signf(r.x) * MAX_X
		spd *= 1.0 - minf(0.9, 2.0 * dt)
		r.lat_vel = 0.0

	r.steer_vis = lerpf(r.steer_vis, clampf(eff_steer, -1.0, 1.0), clampf(12.0 * dt, 0.0, 1.0))
	r.speed = spd
	r.z += spd * Const.UNITS_PER_KMH * dt

	# visual bounce on rough ground / off road
	var rough: float = 0.0
	if r.offroad or road.surface_at(r.z) == Road.SURF_ROUGH:
		rough = clampf(spd / 200.0, 0.0, 1.0)
	r.bounce = lerpf(r.bounce, rough * (1.0 if int(r.z / 60.0) % 2 == 0 else -1.0), clampf(20.0 * dt, 0.0, 1.0))


## Hit test against solid scenery near the car. Returns true (and slows the car) on impact.
static func scenery_hit(r: Racer, road: Road) -> bool:
	if r.collide_cd > 0.0 or r.speed < 20.0:
		return false
	var seg: int = floori(r.z / Const.SEG_LEN)
	for s in range(seg, seg + 2):
		var slot: int = road.idx(s)
		var base: int = slot * Road.PROPS_PER_SEG
		for k in Road.PROPS_PER_SEG:
			if road.prop_sprite[base + k] < 0:
				continue
			var col: float = road.prop_col[base + k]
			if col <= 0.0:
				continue
			if absf(road.prop_off[base + k] - r.x) < col + r.half_width * 0.8:
				r.speed *= 0.35
				r.collide_cd = Const.COLLISION_COOLDOWN
				r.drifting = false
				r.drift_time = 0.0
				r.lat_vel = -signf(road.prop_off[base + k] - r.x) * 0.8
				r.x += r.lat_vel * 0.12
				return true
	return false


## Gear (1-based) and rpm fraction 0..1 for the HUD and engine audio.
static func gear_rpm(r: Racer) -> Vector2:
	var g: int = maxi(1, r.vehicle.gears)
	var ratio: float = clampf(r.speed / (r.vehicle.top_speed * 1.05), 0.0, 0.999)
	var f: float = ratio * float(g)
	var gear: int = clampi(int(f) + 1, 1, g)
	var within: float = f - float(gear - 1)
	return Vector2(float(gear), clampf(0.25 + within * 0.75, 0.0, 1.0))


## Resolves a collision between two cars. `a` is the one being handled (usually the rear / the player).
## Returns true when contact happened.
static func car_contact(a: Actor, b: Actor, hit_speed_loss: float = 0.55) -> bool:
	var dz: float = b.z - a.z
	if absf(dz) > 220.0:
		return false
	var dx: float = b.x - a.x
	var gap: float = a.half_width + b.half_width
	if absf(dx) >= gap:
		return false
	var push: float = (gap - absf(dx)) * 0.5 + 0.02
	var s: float = signf(dx) if dx != 0.0 else (1.0 if a.x < 0.0 else -1.0)
	a.x -= s * push
	b.x += s * push
	if absf(dz) > 70.0 or dz > 0.0 or absf(dx) < gap * 0.8:
		# rear-end style hit: the car behind loses most of its speed
		var rear: Actor = a if dz >= 0.0 else b
		var front: Actor = b if dz >= 0.0 else a
		rear.speed = minf(rear.speed, front.speed + 4.0) * (1.0 - hit_speed_loss * 0.4)
		if dz >= 0.0:
			a.z = minf(a.z, b.z - 60.0)
		else:
			b.z = minf(b.z, a.z - 60.0)
	else:
		a.speed *= 1.0 - hit_speed_loss * 0.3
		b.speed *= 1.0 - hit_speed_loss * 0.3
	return true


## Steering input that exactly cancels the centrifugal push of `curve` at the car's current speed (used by the AI).
static func steer_for_curve(r: Racer, curve: float) -> float:
	var v: VehicleData = r.vehicle
	var pct: float = r.speed / SPEED_REF
	var authority: float = (1.7 + 1.5 * v.handling) * clampf(r.speed / 70.0, 0.0, 1.0)
	authority *= 1.0 - 0.28 * clampf(r.speed / v.top_speed, 0.0, 1.0)
	var denom: float = maxf(0.05, authority * (0.35 + pct))
	return curve * pct * pct * 0.62 * 1.6 / denom
