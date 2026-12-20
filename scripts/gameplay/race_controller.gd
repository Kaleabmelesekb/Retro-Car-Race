class_name RaceController
extends Node
## Owns one race from countdown to results. Builds the road, cars, traffic, AI, HUD and audio for the selected
## mode (Arcade, Time Attack, Endless Highway, Free Drive) and runs the fixed-step simulation.

enum Phase { COUNTDOWN, RACING, FINISHED, ENDED }

const MAX_STEP := 1.0 / 30.0
const FINISH_DELAY := 3.5
const ENDLESS_START_TIME := 60.0
const ENDLESS_BONUS_KM := 2.5
const ENDLESS_BONUS_TIME := 25.0

var mode: String = Const.MODE_ARCADE
var track: TrackData = null
var vehicle: VehicleData = null
var road: Road = null
var renderer: RoadRenderer = null
var effects: EffectsLayer = null
var hud: Hud = null
var touch: TouchControls = null
var pause_menu: PauseMenu = null
var audio: RaceAudio = null
var player: Racer = null
var rivals: Array = []
var all_racers: Array = []
var traffic: Traffic = Traffic.new()
var rules: RaceRules = RaceRules.new()
var ai: AIDriver = AIDriver.new()
var score: ScoreSystem = ScoreSystem.new()
var ghost_rec: Ghost = Ghost.new()
var ghost_play: Ghost = null
var ghost_actor: Actor = null
var best_ghost: Dictionary = {}

var phase: int = Phase.COUNTDOWN
var phase_time: float = 0.0
var total_laps: int = 3
var time_left: float = -1.0
var next_bonus_km: float = ENDLESS_BONUS_KM
var popups: Array = []
var banner: String = ""
var banner_sub: String = ""
var delta_text: String = ""
var delta_timer: float = 0.0
var final_rank: int = 0
var last_rank: int = 0
var shake_amount: float = 0.0
var _countdown_shown: int = 99
var _go_timer: float = 0.0
var _paused: bool = false
var _was_drifting: bool = false
var _prev_boost: float = 0.0
var _smoke_acc: float = 0.0
var _ended: bool = false
var _outline: PackedVector2Array = PackedVector2Array()
var _quality: int = 2


func _ready() -> void:
	mode = GameState.mode
	track = GameState.selected_track()
	vehicle = GameState.selected_vehicle()
	_quality = int(SaveManager.get_setting("quality", 2))
	_build_world()
	_build_cars()
	_build_ui()
	_setup_mode()
	AudioManager.play_music(track.music)
	AudioManager.set_muffled(false)
	audio = RaceAudio.new()
	add_child(audio)
	audio.setup(vehicle.engine)
	score.popup.connect(_on_popup)
	last_rank = player.rank
	if mode == Const.MODE_FREE_DRIVE:
		_begin_racing()
	else:
		phase = Phase.COUNTDOWN
		phase_time = 0.0


# ------------------------------------------------------------------------------------------------ construction

func _build_world() -> void:
	if mode == Const.MODE_ENDLESS:
		road = Road.make_endless(track, int(Time.get_ticks_usec() % 100000) + 7)
	else:
		road = Road.from_track(track)
	renderer = RoadRenderer.new()
	add_child(renderer)
	effects = EffectsLayer.new()
	effects.quality = _quality
	add_child(effects)


func _build_cars() -> void:
	player = Racer.new()
	player.setup(vehicle)
	player.is_player = true
	player.display_name = "YOU"
	player.skill = 1.0
	all_racers = [player]
	var line: float = road.line_z()
	if mode == Const.MODE_ARCADE:
		var n: int = clampi(track.rivals, 0, Rivals.ROSTER.size())
		var start_idx: int = Const.TRACK_IDS.find(track.id)
		for i in n:
			var d: Dictionary = Rivals.ROSTER[(i + maxi(0, start_idx)) % Rivals.ROSTER.size()]
			var rv: Racer = Racer.new()
			var model: String = String(d["model"])
			var rvd: VehicleData = GameState.vehicles.get(model, vehicle)
			rv.setup(rvd, String(d["paint"]))
			rv.display_name = String(d["name"])
			rv.personality = String(d["personality"])
			rv.skill = float(d["skill"])
			rivals.append(rv)
			all_racers.append(rv)
		var slots: Array = range(rivals.size() + 1)
		var player_slot: int = mini(5, rivals.size())
		slots.erase(player_slot)
		_place_on_grid(player, player_slot, line)
		for i in rivals.size():
			_place_on_grid(rivals[i], int(slots[i]), line)
	elif mode == Const.MODE_TIME_ATTACK:
		player.z = line - 3.0 * Const.SEG_LEN
		player.x = 0.0
	elif mode == Const.MODE_ENDLESS:
		player.z = 25.0 * Const.SEG_LEN
	else:
		player.z = line
	player.speed = 0.0
	renderer.setup(road, player)
	renderer.set_draw_distance([150, 200, Const.DRAW_SEGS][clampi(_quality, 0, 2)])
	ai.setup(track.scenery_seed + 11, float(track.difficulty - 1) / 4.0)


func _place_on_grid(r: Racer, slot: int, line: float) -> void:
	var row: int = floori(slot / 2.0)
	r.grid_pos = slot
	r.z = line - (3.0 + float(row) * float(Const.GRID_GAP_SEGS)) * Const.SEG_LEN
	r.x = -0.45 if slot % 2 == 0 else 0.45


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	touch = TouchControls.new()
	layer.add_child(touch)
	touch.pause_pressed.connect(_toggle_pause)
	var top: CanvasLayer = CanvasLayer.new()
	top.layer = 20
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(top)
	pause_menu = PauseMenu.new()
	pause_menu.can_finish = mode == Const.MODE_ENDLESS or mode == Const.MODE_FREE_DRIVE
	pause_menu.resume_requested.connect(_resume)
	pause_menu.restart_requested.connect(_restart)
	pause_menu.quit_requested.connect(_quit)
	pause_menu.finish_requested.connect(_end_run_now)
	top.add_child(pause_menu)


func _setup_mode() -> void:
	var tdensity: float = 0.0
	total_laps = maxi(1, track.laps)
	var circuit: bool = true
	match mode:
		Const.MODE_ARCADE:
			tdensity = track.traffic
		Const.MODE_TIME_ATTACK:
			total_laps = maxi(3, track.laps)
			_load_ghost()
			ghost_rec.model = vehicle.model
			ghost_rec.paint = vehicle.paint
			ghost_rec.start_recording()
		Const.MODE_ENDLESS:
			tdensity = 0.95
			circuit = false
			time_left = ENDLESS_START_TIME
		Const.MODE_FREE_DRIVE:
			tdensity = 0.3
			total_laps = 9999
	traffic.setup(tdensity, track.scenery_seed + 5)
	rules.setup(road, total_laps, all_racers, circuit)
	rules.update(0.0, false)
	if circuit:
		_outline = road.outline(140)


func _load_ghost() -> void:
	var g: Variant = SaveManager.progress["ghosts"].get(track.id, null)
	var gh: Ghost = Ghost.new()
	if gh.load_from(g):
		ghost_play = gh
		ghost_actor = Actor.new()
		ghost_actor.frames = gh.frames
		ghost_actor.half_width = 0.1
		ghost_actor.alpha = 0.45
		ghost_actor.alive = false


# ------------------------------------------------------------------------------------------------ main loop

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and phase != Phase.ENDED:
		_toggle_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if phase != Phase.ENDED and not _paused and player != null:
			_toggle_pause()


func _process(delta: float) -> void:
	if _paused or _ended:
		return
	var dt: float = minf(delta, 0.1)
	var steps: int = maxi(1, int(ceil(dt / MAX_STEP)))
	var h: float = dt / float(steps)
	for i in steps:
		_step(h)
	_update_visuals(dt)


func _step(dt: float) -> void:
	phase_time += dt
	if phase == Phase.COUNTDOWN:
		_tick_countdown()
	var racing: bool = phase == Phase.RACING or phase == Phase.FINISHED
	var throttle: float = Controls.throttle()
	var brake: float = Controls.brake()
	var steer: float = clampf(Controls.steer() * float(SaveManager.get_setting("steer_sens", 1.0)), -1.0, 1.0)
	var hand: bool = Controls.handbrake()

	var everyone: Array = all_racers.duplicate()
	everyone.append_array(traffic.cars)

	# player
	if phase == Phase.COUNTDOWN:
		player.speed = 0.0
	elif phase == Phase.FINISHED:
		VehiclePhysics.step(player, 0.0, 0.35, clampf(-player.x * 1.5, -0.5, 0.5), false, dt, road)
	else:
		VehiclePhysics.step(player, throttle, brake, steer, hand, dt, road)
	road.ensure(floori(player.z / Const.SEG_LEN) + 400)
	# rivals
	for rv in rivals:
		var r: Racer = rv
		var c: Vector4 = ai.drive(r, everyone, player, road, dt, racing)
		if racing:
			VehiclePhysics.step(r, c.x, c.y, c.z, c.w > 0.5, dt, road)
			VehiclePhysics.scenery_hit(r, road)
		else:
			r.speed = 0.0
	traffic.enabled = phase != Phase.COUNTDOWN
	traffic.update(dt, player, road)

	if phase != Phase.COUNTDOWN:
		_collisions(dt)
	rules.update(dt, phase == Phase.RACING or phase == Phase.FINISHED)
	_handle_rules_events()
	if phase == Phase.RACING:
		score.update(dt, player)
		_near_misses()
		_track_overtakes()
		_update_ghost(dt)
		_update_endless(dt)
	elif phase == Phase.FINISHED:
		if phase_time >= FINISH_DELAY:
			_finish_run(true)


func _tick_countdown() -> void:
	var left: float = float(Const.COUNTDOWN_SECS) - phase_time
	var n: int = int(ceil(left))
	if n > 0 and n < _countdown_shown:
		_countdown_shown = n
		AudioManager.sfx("countdown")
	if left <= 0.0:
		_begin_racing()


func _begin_racing() -> void:
	phase = Phase.RACING
	phase_time = 0.0
	_go_timer = 1.0
	AudioManager.sfx("go")
	rules.clock = 0.0


func _collisions(dt: float) -> void:
	for rv in rivals:
		var r: Racer = rv
		if VehiclePhysics.car_contact(player, r) and player.collide_cd <= 0.0:
			_player_crash(0.6)
	for t in traffic.cars:
		var car: Traffic.TrafficCar = t
		if VehiclePhysics.car_contact(player, car, 0.7):
			car.hit = true
			if player.collide_cd <= 0.0:
				_player_crash(1.0)
		for rv in rivals:
			VehiclePhysics.car_contact(rv, car, 0.7)
	for i in rivals.size():
		for j in range(i + 1, rivals.size()):
			VehiclePhysics.car_contact(rivals[i], rivals[j])
	if VehiclePhysics.scenery_hit(player, road):
		_player_crash(0.8)


func _player_crash(strength: float) -> void:
	player.collide_cd = Const.COLLISION_COOLDOWN
	player.drifting = false
	player.drift_time = 0.0
	score.collision()
	shake_amount = maxf(shake_amount, 6.0 * strength * float(SaveManager.get_setting("shake", 1.0)))
	effects.sparks(renderer.player_foot() + Vector2(0, -8), int(14.0 * strength))
	effects.do_flash(Color(1, 1, 1), 0.35 * strength)
	AudioManager.sfx("collision", 0.0, randf_range(0.9, 1.1))


func _near_misses() -> void:
	for t in traffic.cars:
		var car: Traffic.TrafficCar = t
		var dz: float = car.z - player.z
		if car.last_dz > 0.0 and dz <= 0.0 and not car.hit and not car.near_scored:
			if player.speed >= Const.NEAR_MISS_MIN_KMH and absf(car.x - player.x) < Const.NEAR_MISS_DIST + car.half_width + player.half_width:
				car.near_scored = true
				score.near_miss()
				AudioManager.sfx("nearmiss")
		car.last_dz = dz


func _track_overtakes() -> void:
	if mode != Const.MODE_ARCADE:
		return
	if player.rank < last_rank:
		for k in last_rank - player.rank:
			score.overtake()
		AudioManager.sfx("overtake")
	last_rank = player.rank


func _update_ghost(dt: float) -> void:
	if mode != Const.MODE_TIME_ATTACK:
		return
	var lap_dist: float = player.race_dist - float(player.lap - 1) * road.length
	ghost_rec.record(dt, lap_dist, player.x)
	if ghost_play != null and ghost_actor != null:
		var t: float = rules.clock - player.lap_start
		var s: Vector2 = ghost_play.sample(t)
		if s.x < -1.0e8:
			ghost_actor.alive = false
		else:
			ghost_actor.alive = true
			ghost_actor.z = road.line_z() + float(player.lap - 1) * road.length + s.x
			ghost_actor.x = s.y
			ghost_actor.speed = 0.0


func _update_endless(dt: float) -> void:
	if mode != Const.MODE_ENDLESS:
		return
	time_left -= dt
	if score.distance_km >= next_bonus_km:
		next_bonus_km += ENDLESS_BONUS_KM
		time_left += ENDLESS_BONUS_TIME
		score.add(1000, "EXTENDED TIME +%d" % int(ENDLESS_BONUS_TIME), Palette.CYAN)
		AudioManager.sfx("checkpoint")
	if time_left <= 0.0:
		time_left = 0.0
		banner = "TIME UP"
		banner_sub = "YOUR RUN IS OVER"
		phase = Phase.FINISHED
		phase_time = 0.0
		AudioManager.sfx("lap")


func _handle_rules_events() -> void:
	for e in rules.events:
		var ev: Dictionary = e
		var r: Racer = ev["racer"]
		if not r.is_player:
			continue
		match String(ev["type"]):
			"checkpoint":
				AudioManager.sfx("checkpoint")
				_show_split(int(ev["index"]), float(ev["time"]))
			"lap":
				AudioManager.sfx("lap")
				_on_lap_done(float(ev["lap_time"]))
				popups.append(["LAP %d" % int(ev["lap"]), Palette.ORANGE, 0.0])
			"finish":
				_on_player_finish(float(ev["lap_time"]))


func _show_split(index: int, t: float) -> void:
	if mode != Const.MODE_TIME_ATTACK or ghost_play == null:
		return
	var dist: float = float(index) * road.length / float(Const.CHECKPOINTS_PER_LAP)
	var gt: float = ghost_play.time_at(dist)
	if gt < 0.0:
		return
	var d: float = t - gt
	delta_text = "%s%.2f" % ["+" if d >= 0.0 else "-", absf(d)]
	delta_timer = 3.0


func _on_lap_done(lap_time: float) -> void:
	if mode != Const.MODE_TIME_ATTACK:
		return
	var rec: Dictionary = ghost_rec.stop_recording()
	if player.best_lap >= 0.0 and absf(player.best_lap - lap_time) < 0.0005:
		best_ghost = rec
	ghost_rec.start_recording()
	popups.append(["LAP %s" % Const.fmt_time(lap_time), Palette.CYAN, 0.0])


func _on_player_finish(lap_time: float) -> void:
	if mode == Const.MODE_TIME_ATTACK:
		var rec: Dictionary = ghost_rec.stop_recording()
		if player.best_lap >= 0.0 and absf(player.best_lap - lap_time) < 0.0005:
			best_ghost = rec
	final_rank = player.rank
	phase = Phase.FINISHED
	phase_time = 0.0
	banner = "FINISH!"
	if mode == Const.MODE_ARCADE:
		banner_sub = "POSITION %d OF %d" % [final_rank, all_racers.size()]
	else:
		banner_sub = "TIME " + Const.fmt_time(player.finish_time)
	AudioManager.sfx("lap")
	if mode == Const.MODE_ARCADE and final_rank <= 3:
		AudioManager.play_jingle("win")
	elif mode == Const.MODE_ARCADE:
		AudioManager.play_jingle("lose")


func _on_popup(text: String, color: Color) -> void:
	popups.append([text, color, 0.0])
	if text.begins_with("DRIFT +"):
		AudioManager.sfx("score_tick")


# ------------------------------------------------------------------------------------------------ visuals

func _update_visuals(dt: float) -> void:
	# actors the renderer should draw
	var acts: Array = []
	for rv in rivals:
		acts.append(rv)
	for t in traffic.cars:
		acts.append(t)
	if ghost_actor != null and ghost_actor.alive:
		acts.append(ghost_actor)
	renderer.actors = acts
	renderer.update_view(dt)
	shake_amount = maxf(0.0, shake_amount - dt * 18.0)
	if shake_amount > 0.05:
		renderer.position = Vector2(roundf(randf_range(-1.0, 1.0) * shake_amount), roundf(randf_range(-1.0, 1.0) * shake_amount))
	else:
		renderer.position = Vector2.ZERO
	# effects
	var top: float = player.vehicle.top_speed
	effects.speed_amount = clampf((player.speed - 0.55 * top) / (0.5 * top), 0.0, 1.0)
	effects.boosting = player.boost > 0.0
	if player.drifting:
		_smoke_acc += dt
		while _smoke_acc > 0.03:
			_smoke_acc -= 0.03
			var foot: Vector2 = renderer.player_foot()
			effects.smoke(foot + Vector2(-26.0, -3.0), player.drift_dir)
			effects.smoke(foot + Vector2(26.0, -3.0), player.drift_dir)
	elif player.offroad and player.speed > 40.0:
		_smoke_acc += dt
		while _smoke_acc > 0.05:
			_smoke_acc -= 0.05
			effects.dust(renderer.player_foot() + Vector2(randf_range(-24.0, 24.0), -2.0), 0.0)
	if player.drifting and not _was_drifting:
		AudioManager.sfx("drift_start")
	_was_drifting = player.drifting
	if player.boost > _prev_boost + 0.01:
		AudioManager.sfx("boost")
		effects.do_flash(Palette.CYAN, 0.25)
	_prev_boost = player.boost
	effects.update_fx(dt)
	if audio != null:
		audio.update_audio(dt, player, Controls.throttle(), phase != Phase.COUNTDOWN)
	_push_hud(dt)


func _push_hud(dt: float) -> void:
	var keep: Array = []
	for p in popups:
		var pp: Array = p
		pp[2] = float(pp[2]) + dt
		if float(pp[2]) < 1.8:
			keep.append(pp)
	popups = keep
	if popups.size() > 3:
		popups = popups.slice(popups.size() - 3)
	delta_timer = maxf(0.0, delta_timer - dt)
	var gr: Vector2 = VehiclePhysics.gear_rpm(player)
	var dots: Array = []
	if mode == Const.MODE_ARCADE or mode == Const.MODE_TIME_ATTACK:
		for rv in all_racers:
			var r: Racer = rv
			dots.append([rules.lap_progress(r), Palette.CYAN if r.is_player else Palette.ORANGE, r.is_player])
		if ghost_actor != null and ghost_actor.alive:
			dots.append([fposmod(ghost_actor.z - road.line_z(), road.length) / road.length, Color(1, 1, 1, 0.7), false])
	var cd: String = ""
	if phase == Phase.COUNTDOWN:
		var n: int = int(ceil(float(Const.COUNTDOWN_SECS) - phase_time))
		cd = str(maxi(1, n))
	elif phase == Phase.RACING and phase_time < 1.0:
		cd = "GO!"
	var shown_banner: String = banner if phase == Phase.FINISHED else ""
	var shown_rank: int = final_rank if final_rank > 0 else player.rank
	hud.update_state({
		"mode": mode,
		"speed": player.speed,
		"gear": int(gr.x),
		"rpm": gr.y,
		"rank": shown_rank,
		"total": all_racers.size(),
		"lap": mini(player.lap, total_laps),
		"laps": total_laps,
		"time": rules.clock if phase != Phase.COUNTDOWN else 0.0,
		"best_lap": player.best_lap,
		"score": score.total(),
		"pending": score.pending,
		"mult": score.multiplier,
		"drifting": player.drifting,
		"boost": player.boost,
		"popups": popups,
		"countdown": cd,
		"banner": shown_banner,
		"banner_sub": banner_sub if shown_banner != "" else "",
		"time_left": time_left,
		"distance_km": score.distance_km,
		"map": _outline,
		"dots": dots,
		"delta": delta_text,
		"delta_t": delta_timer,
		"fps": Engine.get_frames_per_second(),
		"show_fps": bool(SaveManager.get_setting("show_fps", false)),
	})


# ------------------------------------------------------------------------------------------------ pause / end

func _toggle_pause() -> void:
	if _ended:
		return
	if _paused:
		_resume()
	else:
		_paused = true
		get_tree().paused = true
		AudioManager.set_muffled(true)
		AudioManager.sfx("pause")
		Controls.clear_touch()
		pause_menu.open_menu()


func _resume() -> void:
	if not _paused:
		return
	_paused = false
	get_tree().paused = false
	AudioManager.set_muffled(false)
	AudioManager.sfx("resume")
	pause_menu.visible = false


func _restart() -> void:
	get_tree().paused = false
	AudioManager.set_muffled(false)
	_ended = true
	if audio != null:
		audio.stop_all()
	SceneFader.change_scene(Const.SCENES["race"])


func _quit() -> void:
	_ended = true
	get_tree().paused = false
	AudioManager.set_muffled(false)
	if audio != null:
		audio.stop_all()
	Controls.clear_touch()
	var back: String = "mode_select"
	GameState.go(back)


func _end_run_now() -> void:
	get_tree().paused = false
	_paused = false
	pause_menu.visible = false
	AudioManager.set_muffled(false)
	_finish_run(true)


func _finish_run(finished: bool) -> void:
	if _ended:
		return
	_ended = true
	phase = Phase.ENDED
	if audio != null:
		audio.stop_all()
	Controls.clear_touch()
	GameState.finish_race(_build_result(finished))


func _build_result(finished: bool) -> Dictionary:
	var ranked: Array = rules.ranked()
	var standings: Array = []
	var board: Array = []
	for r in ranked:
		var rc: Racer = r
		var pos: int = rc.rank
		standings.append({"name": rc.display_name, "pos": pos})
		board.append({"name": rc.display_name, "pos": pos, "time": rc.finish_time if rc.finished else -1.0, "player": rc.is_player, "model": rc.vehicle.model})
	var position: int = 0
	if mode == Const.MODE_ARCADE:
		position = final_rank if final_rank > 0 else player.rank
	var best_lap: float = player.best_lap if player.best_lap > 0.0 else 0.0
	var res: Dictionary = {
		"mode": mode,
		"track_id": track.id,
		"car_id": vehicle.id,
		"finished": finished and (mode == Const.MODE_ENDLESS or mode == Const.MODE_FREE_DRIVE or player.finished),
		"position": position,
		"total": all_racers.size(),
		"distance_km": score.distance_km,
		"play_time": rules.clock,
		"time": player.finish_time if player.finished else rules.clock,
		"laps": total_laps,
		"lap_times": player.lap_times.duplicate(),
		"best_lap": best_lap,
		"score": score.total(),
		"overtakes": score.overtakes,
		"near_misses": score.near_misses,
		"collisions": score.collisions,
		"top_speed": score.top_speed,
		"drift_time": score.drift_total_time,
		"max_drift": score.max_drift,
		"standings": standings,
		"board": board,
		"par": track.par_lap_time,
		"gold_lap": mode == Const.MODE_TIME_ATTACK and best_lap > 0.0 and best_lap <= track.par_lap_time,
	}
	if mode == Const.MODE_TIME_ATTACK and not best_ghost.is_empty():
		res["ghost"] = best_ghost
	return res
