class_name Environments
extends RefCounted
## Data-driven description of each world: palette, sky, lighting, parallax and per-zone scenery rules.
## Colours are stored as hex strings and converted once (cached) by get_env().
##
## Scenery rule keys:
##   s      sprite name or array of names (picked at random)   side   0 = both, -1 = left, 1 = right
##   p      spawn probability per segment per side              every  deterministic spacing in segments (overrides p)
##   off    [min, max] lateral offset in road units (1.0 = road edge)
##   col    collision half-width in road units (0 = purely visual)
##   sv     [min, max] random scale multiplier

const DATA := {
	"coast": {
		"name": "SUNSET COAST",
		"sky": ["#1a0b4a", "#2a1062", "#42157a", "#6a1a86", "#9a2090", "#c8288f", "#ee3f84", "#ff5f6d", "#ff7f55", "#ff9f45", "#ffbf55", "#ffd985"],
		"sun": {"on": true, "x": 0.56, "r": 38, "c1": "#ffe27a", "c2": "#ff4f8a", "stripes": true},
		"stars": 0.0, "bg": "coast", "bg_speed": [0.015, 0.05, 0.006],
		"ground_l": ["#2a6bd0", "#2460c0"], "ground_r": ["#2ec27a", "#27b26e"], "sea_left": true,
		"road": ["#3a3a48", "#34343f"], "rumble": ["#fff3d6", "#ff7a29"], "lane": "#fff3d6", "edge": "#fff3d6",
		"fog": "#ff9f6d", "fog_density": 3.0, "tint": "#ffeadb", "wet": 0.0, "night": 0.0, "headlights": false,
		"curve_sign": "sign_curve_r",
		"zones": {
			"default": {"rules": [
				{"s": "palm_a", "side": 0, "p": 0.16, "off": [1.35, 2.6], "col": 0.05, "sv": [0.9, 1.2]},
				{"s": "bush", "side": 1, "p": 0.08, "off": [1.25, 2.0]},
				{"s": "rock_a", "side": -1, "p": 0.03, "off": [1.3, 2.0], "col": 0.1},
				{"s": "bb_coast", "side": 1, "every": 170, "off": [1.8, 2.0], "col": 0.15},
			]},
			"beach": {"ground_r": ["#f2c279", "#e6b468"], "rules": [
				{"s": "palm_a", "side": 0, "p": 0.18, "off": [1.35, 2.6], "col": 0.05, "sv": [0.9, 1.25]},
				{"s": "bush", "side": 1, "p": 0.06, "off": [1.25, 2.0]},
				{"s": "rock_a", "side": 1, "p": 0.025, "off": [1.3, 2.0], "col": 0.1},
				{"s": "bb_coast", "side": 1, "every": 170, "off": [1.8, 2.0], "col": 0.15},
				{"s": "stand", "side": 1, "every": 400, "off": [1.9, 2.1], "col": 0.2},
			]},
			"town": {"ground_l": ["#2ec27a", "#27b26e"], "rules": [
				{"s": ["shop", "hotel"], "side": 0, "p": 0.07, "off": [1.6, 2.5], "col": 0.2},
				{"s": "palm_a", "side": 0, "p": 0.10, "off": [1.3, 1.9], "col": 0.05},
				{"s": "lamp_sodium", "side": 0, "every": 8, "off": [1.18, 1.2]},
				{"s": "bb_apex", "side": -1, "every": 150, "off": [1.9, 2.1], "col": 0.15},
			]},
			"cliffs": {"ground_r": ["#8a6a58", "#7a5c4e"], "rules": [
				{"s": "guardrail", "side": -1, "every": 2, "off": [1.14, 1.14], "col": 0.03},
				{"s": ["rock_b", "rock_a"], "side": 1, "p": 0.12, "off": [1.2, 2.2], "col": 0.1, "sv": [0.9, 1.6]},
				{"s": "palm_a", "side": 1, "p": 0.05, "off": [1.5, 2.4], "col": 0.05},
				{"s": "sign_speed", "side": 1, "every": 140, "off": [1.2, 1.25]},
			]},
		},
	},
	"alpine": {
		"name": "ALPINE PASS",
		"sky": ["#2b4a9a", "#3a5cb0", "#4f72c0", "#6a8ad0", "#8aa6dc", "#a8bde4", "#c4cfe6", "#ddd8e8", "#f0d8e4", "#ffd8d8"],
		"sun": {"on": true, "x": 0.28, "r": 26, "c1": "#fff3d6", "c2": "#ffd9a8", "stripes": false},
		"stars": 0.0, "bg": "alpine", "bg_speed": [0.012, 0.045, 0.01],
		"ground_l": ["#2f8a52", "#297c4a"], "ground_r": ["#2f8a52", "#297c4a"], "sea_left": false,
		"road": ["#454556", "#3e3e4e"], "rumble": ["#fff3d6", "#d94f1c"], "lane": "#fff3d6", "edge": "#fff3d6",
		"fog": "#c4cfe6", "fog_density": 3.5, "tint": "#f4f0ff", "wet": 0.0, "night": 0.0, "headlights": false,
		"curve_sign": "sign_chevron",
		"zones": {
			"default": {"rules": [
				{"s": "pine_a", "side": 0, "p": 0.28, "off": [1.25, 2.4], "col": 0.05, "sv": [0.9, 1.3]},
				{"s": "bush", "side": 0, "p": 0.05, "off": [1.2, 1.8]},
			]},
			"forest": {"ground_l": ["#1f7a4a", "#1a6c42"], "ground_r": ["#1f7a4a", "#1a6c42"], "rules": [
				{"s": "pine_a", "side": 0, "p": 0.32, "off": [1.25, 2.4], "col": 0.05, "sv": [0.9, 1.35]},
				{"s": "pine_snow", "side": 0, "p": 0.08, "off": [1.5, 2.6], "col": 0.05},
				{"s": "bush", "side": 0, "p": 0.05, "off": [1.2, 1.8]},
				{"s": "chalet", "side": 1, "every": 190, "off": [1.9, 2.2], "col": 0.2},
				{"s": "rock_b", "side": -1, "p": 0.03, "off": [1.3, 2.0], "col": 0.1},
			]},
			"cliffs": {"ground_l": ["#7a7f9a", "#6e738e"], "ground_r": ["#7a7f9a", "#6e738e"], "rules": [
				{"s": "guardrail", "side": 0, "every": 2, "off": [1.14, 1.14], "col": 0.03},
				{"s": "cliff", "side": -1, "every": 40, "off": [1.9, 2.2], "col": 0.3},
				{"s": ["rock_a", "rock_b"], "side": 1, "p": 0.07, "off": [1.4, 2.6], "col": 0.1, "sv": [0.9, 1.7]},
				{"s": "pine_a", "side": 1, "p": 0.06, "off": [1.6, 2.6], "col": 0.05},
			]},
			"snow": {"ground_l": ["#eaf6ff", "#dcecf8"], "ground_r": ["#eaf6ff", "#dcecf8"], "rules": [
				{"s": "pine_snow", "side": 0, "p": 0.3, "off": [1.25, 2.4], "col": 0.05, "sv": [0.9, 1.3]},
				{"s": "rock_a", "side": 0, "p": 0.05, "off": [1.3, 2.2], "col": 0.1},
				{"s": "chalet", "side": -1, "every": 130, "off": [1.9, 2.2], "col": 0.2},
				{"s": "post", "side": 0, "every": 3, "off": [1.1, 1.1]},
			]},
		},
	},
	"neon": {
		"name": "NEON DISTRICT",
		"sky": ["#06061a", "#0b0b2b", "#14123d", "#1d1a5e", "#2d1f80", "#4a1f8a", "#7a1f8a", "#a3126a", "#d91f7a", "#ff2d95"],
		"sun": {"on": true, "x": 0.5, "r": 42, "c1": "#ff9ad0", "c2": "#7a3aff", "stripes": true},
		"stars": 0.35, "bg": "neon", "bg_speed": [0.01, 0.04, 0.004],
		"ground_l": ["#1a1a30", "#15152a"], "ground_r": ["#1a1a30", "#15152a"], "sea_left": false,
		"road": ["#2a2a3c", "#242436"], "rumble": ["#25e8ff", "#ff2d95"], "lane": "#fff3d6", "edge": "#25e8ff",
		"fog": "#4a1f8a", "fog_density": 3.0, "tint": "#ffffff", "wet": 0.25, "night": 0.5, "headlights": true,
		"curve_sign": "sign_chevron",
		"zones": {
			"default": {"rules": [
				{"s": ["tower_a", "tower_b", "tower_c"], "side": 0, "p": 0.33, "off": [1.5, 2.6], "col": 0.25},
				{"s": "lamp_neon", "side": 0, "every": 6, "off": [1.18, 1.2]},
			]},
			"downtown": {"ground_l": ["#22223c", "#1c1c34"], "ground_r": ["#22223c", "#1c1c34"], "rules": [
				{"s": ["tower_a", "tower_b", "tower_c"], "side": 0, "p": 0.34, "off": [1.5, 2.6], "col": 0.25},
				{"s": "shop", "side": 0, "p": 0.06, "off": [1.3, 1.7], "col": 0.2},
				{"s": "hotel", "side": 0, "p": 0.025, "off": [1.8, 2.4], "col": 0.25},
				{"s": "neon_sign", "side": 0, "every": 24, "off": [1.25, 1.4], "col": 0.05},
				{"s": "lamp_neon", "side": 0, "every": 6, "off": [1.18, 1.2]},
				{"s": ["bb_neon", "bb_apex", "bb_volt"], "side": 1, "every": 90, "off": [1.9, 2.1], "col": 0.15},
			]},
			"strip": {"ground_l": ["#10102a", "#0c0c24"], "ground_r": ["#10102a", "#0c0c24"], "rules": [
				{"s": ["tower_a", "tower_b", "tower_c"], "side": 0, "p": 0.2, "off": [1.6, 2.8], "col": 0.25},
				{"s": "lamp_neon", "side": 0, "every": 5, "off": [1.18, 1.2]},
				{"s": "neon_sign", "side": 0, "p": 0.05, "off": [1.25, 1.5], "col": 0.05},
				{"s": "guardrail", "side": 0, "every": 2, "off": [1.14, 1.14], "col": 0.03},
				{"s": ["bb_volt", "bb_arcade"], "side": -1, "every": 110, "off": [1.9, 2.1], "col": 0.15},
			]},
		},
	},
	"desert": {
		"name": "DESERT RUN",
		"sky": ["#3a2a8a", "#5a3a9a", "#9a4a9a", "#d85a7a", "#f07a5a", "#ff9a50", "#ffb860", "#ffd078", "#ffe49a"],
		"sun": {"on": true, "x": 0.7, "r": 46, "c1": "#fff3b0", "c2": "#ffa040", "stripes": false},
		"stars": 0.0, "bg": "desert", "bg_speed": [0.012, 0.04, 0.008],
		"ground_l": ["#e3a85a", "#d99a4a"], "ground_r": ["#e3a85a", "#d99a4a"], "sea_left": false,
		"road": ["#4a4448", "#443e42"], "rumble": ["#fff3d6", "#c4572b"], "lane": "#ffd166", "edge": "#fff3d6",
		"fog": "#f0a070", "fog_density": 2.5, "tint": "#ffe3c4", "wet": 0.0, "night": 0.0, "headlights": false,
		"curve_sign": "sign_curve_r",
		"zones": {
			"default": {"rules": [
				{"s": "cactus_a", "side": 0, "p": 0.1, "off": [1.3, 3.0], "col": 0.05, "sv": [0.8, 1.3]},
				{"s": "rock_a", "side": 0, "p": 0.04, "off": [1.3, 2.4], "col": 0.1},
			]},
			"flats": {"rules": [
				{"s": "cactus_a", "side": 0, "p": 0.1, "off": [1.3, 3.0], "col": 0.05, "sv": [0.8, 1.3]},
				{"s": "cactus_b", "side": 0, "p": 0.08, "off": [1.25, 2.6]},
				{"s": "rock_a", "side": 0, "p": 0.05, "off": [1.3, 2.4], "col": 0.1},
				{"s": "pole", "side": 0, "every": 10, "off": [1.25, 1.25], "col": 0.03},
				{"s": "tree_dead", "side": 0, "p": 0.03, "off": [1.5, 3.0], "col": 0.04},
				{"s": "bb_cola", "side": 1, "every": 230, "off": [1.9, 2.1], "col": 0.15},
			]},
			"mesas": {"ground_l": ["#d4884a", "#c87c40"], "ground_r": ["#d4884a", "#c87c40"], "rules": [
				{"s": "mesa", "side": 0, "p": 0.04, "off": [2.6, 4.4]},
				{"s": "rock_b", "side": 0, "p": 0.06, "off": [1.3, 2.6], "col": 0.1, "sv": [0.9, 1.5]},
				{"s": "cactus_a", "side": 0, "p": 0.07, "off": [1.3, 3.0], "col": 0.05},
				{"s": "pole", "side": 0, "every": 10, "off": [1.25, 1.25], "col": 0.03},
			]},
		},
	},
	"country": {
		"name": "COUNTRYSIDE",
		"sky": ["#3a7fd0", "#4a90e0", "#5ca2ec", "#74b4f0", "#8cc4f4", "#a8d4f6", "#c4e2f8", "#dff0fa"],
		"sun": {"on": true, "x": 0.75, "r": 22, "c1": "#fff8d0", "c2": "#ffe890", "stripes": false},
		"stars": 0.0, "bg": "country", "bg_speed": [0.012, 0.045, 0.012],
		"ground_l": ["#38c872", "#2fb866"], "ground_r": ["#38c872", "#2fb866"], "sea_left": false,
		"road": ["#4a4a58", "#444452"], "rumble": ["#fff3d6", "#c9252f"], "lane": "#fff3d6", "edge": "#fff3d6",
		"fog": "#dff0fa", "fog_density": 2.5, "tint": "#ffffff", "wet": 0.0, "night": 0.0, "headlights": false,
		"curve_sign": "sign_curve_r",
		"zones": {
			"default": {"rules": [
				{"s": "oak_a", "side": 0, "p": 0.12, "off": [1.4, 3.0], "col": 0.06, "sv": [0.9, 1.3]},
				{"s": "fence", "side": 0, "every": 2, "off": [1.15, 1.15], "col": 0.02},
			]},
			"fields": {"ground_r": ["#d9b84a", "#cfae40"], "rules": [
				{"s": "oak_a", "side": 0, "p": 0.1, "off": [1.4, 3.0], "col": 0.06, "sv": [0.9, 1.3]},
				{"s": "bush", "side": 0, "p": 0.07, "off": [1.25, 2.2]},
				{"s": "flowers", "side": -1, "p": 0.08, "off": [1.25, 2.4]},
				{"s": "haybale", "side": 1, "p": 0.05, "off": [1.3, 2.4], "col": 0.06},
				{"s": "fence", "side": 0, "every": 2, "off": [1.15, 1.15], "col": 0.02},
				{"s": ["windmill_0"], "side": -1, "every": 210, "off": [2.0, 3.0], "col": 0.2},
			]},
			"village": {"rules": [
				{"s": ["cottage_a", "cottage_b"], "side": 0, "p": 0.1, "off": [1.5, 2.3], "col": 0.2},
				{"s": "oak_a", "side": 0, "p": 0.08, "off": [1.4, 2.6], "col": 0.06},
				{"s": "flowers", "side": 0, "p": 0.08, "off": [1.2, 1.8]},
				{"s": "fence", "side": 0, "every": 2, "off": [1.15, 1.15], "col": 0.02},
				{"s": "barn", "side": 1, "every": 150, "off": [2.0, 2.6], "col": 0.25},
				{"s": "bb_cola", "side": -1, "every": 200, "off": [1.9, 2.1], "col": 0.15},
			]},
		},
	},
	"midnight": {
		"name": "MIDNIGHT EXPRESS",
		"sky": ["#02020c", "#05051a", "#0a0a2c", "#10103e", "#1a1460", "#2a1a70", "#3a2080"],
		"sun": {"on": true, "x": 0.36, "r": 20, "c1": "#e8f0ff", "c2": "#a8b8e8", "stripes": false},
		"stars": 1.0, "bg": "midnight", "bg_speed": [0.008, 0.03, 0.01],
		"ground_l": ["#0a0a1e", "#08081a"], "ground_r": ["#0a0a1e", "#08081a"], "sea_left": false,
		"road": ["#1c1c2c", "#181826"], "rumble": ["#a0a8d8", "#3a3a6a"], "lane": "#d8e0ff", "edge": "#d8e0ff",
		"fog": "#1a1460", "fog_density": 3.5, "tint": "#a0a6dc", "wet": 0.7, "night": 0.7, "headlights": true,
		"curve_sign": "sign_chevron",
		"zones": {
			"default": {"rules": [
				{"s": "post", "side": 0, "every": 2, "off": [1.08, 1.08], "col": 0.02},
				{"s": "lamp_white", "side": 1, "every": 14, "off": [1.2, 1.2]},
			]},
			"highway": {"rules": [
				{"s": "post", "side": 0, "every": 2, "off": [1.08, 1.08], "col": 0.02},
				{"s": "guardrail", "side": -1, "every": 2, "off": [1.14, 1.14], "col": 0.03},
				{"s": "lamp_white", "side": 1, "every": 14, "off": [1.2, 1.2]},
				{"s": "tower_radio", "side": -1, "every": 260, "off": [2.2, 3.0], "col": 0.1},
				{"s": "tree_dead", "side": 0, "p": 0.04, "off": [1.5, 2.8], "col": 0.04},
				{"s": "rock_a", "side": 1, "p": 0.02, "off": [1.4, 2.4], "col": 0.1},
			]},
			"outskirts": {"rules": [
				{"s": "post", "side": 0, "every": 2, "off": [1.08, 1.08], "col": 0.02},
				{"s": "lamp_sodium", "side": 0, "every": 9, "off": [1.18, 1.2]},
				{"s": "tree_dead", "side": 0, "p": 0.05, "off": [1.5, 2.8], "col": 0.04},
				{"s": ["shop", "tower_a"], "side": 1, "p": 0.03, "off": [1.8, 2.6], "col": 0.2},
				{"s": "bb_volt", "side": -1, "every": 180, "off": [1.9, 2.1], "col": 0.15},
				{"s": "guardrail", "side": 1, "every": 2, "off": [1.14, 1.14], "col": 0.03},
			]},
		},
	},
}

static var _cache: Dictionary = {}


static func ids() -> PackedStringArray:
	return PackedStringArray(["coast", "alpine", "neon", "desert", "country", "midnight"])


static func get_env(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var key: String = id if DATA.has(id) else "coast"
	if key != id:
		push_warning("Environments: unknown environment '%s', using coast" % id)
	var src: Dictionary = DATA[key]
	var env: Dictionary = {}
	env["id"] = key
	env["name"] = src["name"]
	var sky: Array = []
	for h in src["sky"]:
		sky.append(Color.html(h))
	env["sky"] = sky
	var sun_src: Dictionary = src["sun"]
	env["sun"] = {
		"on": sun_src["on"], "x": sun_src["x"], "r": sun_src["r"],
		"c1": Color.html(sun_src["c1"]), "c2": Color.html(sun_src["c2"]), "stripes": sun_src["stripes"],
	}
	env["stars"] = float(src["stars"])
	env["bg"] = src["bg"]
	env["bg_speed"] = src["bg_speed"]
	env["ground_l"] = _pair(src["ground_l"])
	env["ground_r"] = _pair(src["ground_r"])
	env["sea_left"] = src["sea_left"]
	env["road"] = _pair(src["road"])
	env["rumble"] = _pair(src["rumble"])
	env["lane"] = Color.html(src["lane"])
	env["edge"] = Color.html(src["edge"])
	env["fog"] = Color.html(src["fog"])
	env["fog_density"] = float(src["fog_density"])
	env["tint"] = Color.html(src["tint"])
	env["wet"] = float(src["wet"])
	env["night"] = float(src["night"])
	env["headlights"] = src["headlights"]
	env["curve_sign"] = src["curve_sign"]
	# zones: assign a stable integer index to each zone name ("default" is always index 0)
	var zone_names: Array = ["default"]
	var zones_src: Dictionary = src["zones"]
	for zn in zones_src.keys():
		if zn != "default":
			zone_names.append(zn)
	var zones: Array = []
	for zn in zone_names:
		var zsrc: Dictionary = zones_src[zn] if zones_src.has(zn) else zones_src["default"]
		var z: Dictionary = {"name": zn}
		z["ground_l"] = _pair(zsrc["ground_l"]) if zsrc.has("ground_l") else env["ground_l"]
		z["ground_r"] = _pair(zsrc["ground_r"]) if zsrc.has("ground_r") else env["ground_r"]
		z["rules"] = zsrc["rules"]
		zones.append(z)
	env["zone_names"] = zone_names
	env["zones"] = zones
	_cache[id] = env
	return env


static func zone_index(env: Dictionary, zone_name: String) -> int:
	var names: Array = env["zone_names"]
	var i: int = names.find(zone_name)
	return i if i >= 0 else 0


static func _pair(a: Array) -> Array:
	return [Color.html(a[0]), Color.html(a[1])]
