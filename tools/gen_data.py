#!/usr/bin/env python3
"""Writes data/*.tres (vehicles, tracks, championship). Edit the tables here (or the .tres files directly)."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from lib import road_ref

VEHICLES = [
    dict(id="aurelia", display_name="AURELIA CORSA", category="EUROPEAN SPORTS COUPE", model="aurelia", engine="aurelia", cost=0,
         description="Balanced and graceful. A classic coupe that forgives mistakes and rewards smooth lines.",
         top_speed=285, accel=0.58, brake=0.66, handling=0.70, drift=0.60, offroad=0.40, half_width=0.135, mass=1.0, gears=6),
    dict(id="hikari", display_name="HIKARI GT-X", category="JAPANESE 80s SPORTS CAR", model="hikari", engine="hikari", cost=0,
         description="Tail-happy and playful. Slides early, holds long drifts and fires out of corners with a big exit boost.",
         top_speed=272, accel=0.66, brake=0.70, handling=0.84, drift=0.90, offroad=0.35, half_width=0.14, mass=0.95, gears=6),
    dict(id="wisp", display_name="WISP LITE", category="LIGHTWEIGHT RACING COUPE", model="wisp", engine="wisp", cost=1200,
         description="Featherweight and razor sharp. Brilliant brakes and grip, but it runs out of top speed first.",
         top_speed=252, accel=0.84, brake=0.90, handling=0.96, drift=0.50, offroad=0.30, half_width=0.105, mass=0.75, gears=6),
    dict(id="ridge", display_name="RIDGEBACK RALLY", category="RETRO RALLY CAR", model="ridge", engine="ridge", cost=2200,
         description="Built for loose surfaces. Slides forever, shrugs off the grass and shrugs off the occasional bump.",
         top_speed=246, accel=0.72, brake=0.64, handling=0.78, drift=0.96, offroad=0.92, half_width=0.125, mass=1.05, gears=5),
    dict(id="thunder", display_name="THUNDERCLAP V8", category="AMERICAN MUSCLE CAR", model="thunder", engine="thunder", cost=3500,
         description="Brutal acceleration and a deep rumble. Heavy in the corners: brake early and steer with intent.",
         top_speed=292, accel=0.92, brake=0.52, handling=0.50, drift=0.68, offroad=0.30, half_width=0.15, mass=1.35, gears=5),
    dict(id="vortex", display_name="VORTEX ZERO", category="EXOTIC SUPERCAR", model="vortex", engine="vortex", cost=6000,
         description="The fastest thing on the road. Twitchy at full speed, so every correction has to be precise.",
         top_speed=332, accel=0.78, brake=0.82, handling=0.64, drift=0.55, offroad=0.22, half_width=0.155, mass=1.1, gears=7),
]

# Layout strings: see tools/lib/road_ref.py for the grammar. lap length target ~1800-2400 segments.
TRACKS = [
    dict(id="coast", display_name="SUNSET COAST", subtitle="PALM-LINED SEA ROAD", environment="coast", laps=3, rivals=7, traffic=0.0, difficulty=1,
         par_lap_time=66, scenery_seed=11, music="coast", unlock_after="",
         description="Warm tarmac, orange skies and long, flowing sweepers along the ocean. The perfect warm-up.",
         layout="""Z beach; S 40; C 80 2 0; S 30; C 100 -2.5 10; S 40; H 120 14;
Z town; C 100 3 -6; S 50; C 80 -3 0; C 90 3.5 0; S 80; H 100 -12;
Z cliffs; C 110 -4 8; S 30; C 90 4.5 16; S 40; C 120 -3.5 -12; S 50; C 70 4 0; S 40;
Z beach; C 100 2.5 0; S 60; H 140 20; C 100 -3 -20; S 60; C 90 3 0; S 90"""),
    dict(id="alpine", display_name="ALPINE PASS", subtitle="SNOW-CAPPED SWITCHBACKS", environment="alpine", laps=3, rivals=7, traffic=0.15, difficulty=2,
         par_lap_time=78, scenery_seed=22, music="alpine", unlock_after="coast",
         description="Tight hairpins, steep climbs and guardrails on the cliff edge. Brake early, drift late.",
         layout="""Z forest; W 0.9; S 30; C 90 3 14; S 20; C 80 -4 12; S 30; C 100 4.5 16; H 120 -30;
Z cliffs; W 0.85; C 80 -5 0; S 20; C 90 5 10; C 80 -5 -4; S 30; H 100 24; C 100 4 12;
Z snow; C 90 -4.5 -16; S 30; C 70 5.5 0; C 70 -5.5 0; S 40; H 110 -22; C 100 3.5 0;
Z forest; W 1.0; S 50; C 80 -3 10; S 40; C 90 4 -12; S 60; H 90 12; C 90 -3 -12; S 70"""),
    dict(id="neon", display_name="NEON DISTRICT", subtitle="CITY LIGHTS NEVER SLEEP", environment="neon", laps=3, rivals=7, traffic=0.35, difficulty=3,
         par_lap_time=74, scenery_seed=33, music="neon", unlock_after="alpine",
         description="A rain-bright downtown boulevard with traffic. Wide lanes, sudden chicanes, and light everywhere.",
         layout="""Z downtown; W 1.1; S 60; C 80 3 0; S 40; C 80 -3 0; S 30; C 60 4 0; C 60 -4 0; S 80;
Z strip; H 90 16; C 100 3.5 8; S 40; C 100 -3.5 -8; S 60; C 80 5 0; S 20; C 80 -5 0; S 60; H 100 -16;
Z downtown; C 120 3 0; S 100; C 70 -4.5 0; S 30; C 70 4.5 0; S 60; H 80 10; C 90 -3.5 -10; S 70;
Z strip; C 100 4 0; S 40; C 60 -5 0; S 120"""),
    dict(id="desert", display_name="DESERT RUN", subtitle="SUN-BAKED HIGHWAY", environment="desert", laps=3, rivals=7, traffic=0.1, difficulty=3,
         par_lap_time=82, scenery_seed=44, music="desert", unlock_after="neon",
         description="Endless straights between red mesas, broken by blind crests and a few savage bends.",
         layout="""Z flats; S 120; H 80 22; C 120 2 -22; S 100; C 100 -3 0; S 80; H 100 -18;
Z mesas; C 90 4 10; S 60; H 90 26; C 80 -4.5 -26; S 60; C 120 3 0; S 90; C 70 -5 0; S 40;
Z flats; H 120 14; S 70; C 100 3.5 -14; S 120; C 90 -3 0; S 100; H 100 16; H 100 -16; S 60;
Z mesas; C 100 4 0; S 60; C 80 -4 0; S 130"""),
    dict(id="country", display_name="COUNTRYSIDE", subtitle="WINDMILLS AND WHEAT", environment="country", laps=3, rivals=7, traffic=0.2, difficulty=4,
         par_lap_time=76, scenery_seed=55, music="country", unlock_after="desert",
         description="Rolling green hills, wooden fences and sleepy villages. Roller-coaster crests hide the next corner.",
         layout="""Z fields; S 40; H 80 14; H 80 -14; C 90 3 0; S 40; H 90 18; C 80 -4 -18; S 30;
Z village; W 0.95; C 70 4 0; C 70 -4 0; S 40; H 90 12; C 100 3.5 -12; S 60;
Z fields; H 80 20; H 80 -20; C 90 -4.5 0; S 30; C 90 4.5 0; S 50; H 120 16; C 100 -3 -16; S 70;
Z village; C 80 5 0; S 30; C 70 -5 0; S 50; H 90 10; H 90 -10; C 120 3 0; S 90"""),
    dict(id="midnight", display_name="MIDNIGHT EXPRESS", subtitle="DARK HIGHWAY, DISTANT CITY", environment="midnight", laps=3, rivals=7, traffic=0.3, difficulty=5,
         par_lap_time=88, scenery_seed=66, music="midnight", unlock_after="country",
         description="Wet tarmac, a dark horizon and a skyline far away. Fast, long and unforgiving.",
         layout="""Z highway; U 1; S 100; C 120 2.5 0; S 60; H 120 24; C 110 -3.5 -24; S 50; U 0;
Z outskirts; C 90 4.5 0; C 90 -4.5 0; S 70; H 100 -16; C 120 3.5 16; S 60; C 80 -5.5 0; S 40; C 80 5.5 0; S 60;
Z highway; U 1; C 160 3 0; S 120; H 100 18; C 110 -4 -18; S 90; C 100 4 0; S 60; U 0;
Z outskirts; C 90 -5 10; S 30; C 90 5 -10; S 60; H 120 -12; C 100 3 12; S 140"""),
]

CHAMPIONSHIP = dict(id="apex_cup", display_name="APEX CUP", track_ids=["coast", "alpine", "neon", "desert", "country", "midnight"],
                    points=[10, 8, 6, 5, 4, 3, 2, 1], reward_car="vortex", reward_credits=5000, win_bonus_credits=1500)


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


FLOAT_KEYS = {"top_speed", "accel", "brake", "handling", "drift", "offroad", "half_width", "mass", "par_lap_time", "traffic"}


def write_tres(path, script_path, script_class, base_type, props):
    lines = ['[gd_resource type="%s" script_class="%s" load_steps=2 format=3]' % (base_type, script_class), "",
             '[ext_resource type="Script" path="%s" id="1_script"]' % script_path, "", "[resource]", 'script = ExtResource("1_script")']
    for k, v in props.items():
        if k in FLOAT_KEYS:
            v = float(v)
        if isinstance(v, bool):
            lines.append("%s = %s" % (k, "true" if v else "false"))
        elif isinstance(v, str):
            lines.append("%s = %s" % (k, q(v)))
        elif isinstance(v, int):
            lines.append("%s = %d" % (k, v))
        elif isinstance(v, float):
            lines.append("%s = %s" % (k, repr(v)))
        elif isinstance(v, list) and v and isinstance(v[0], str):
            lines.append("%s = PackedStringArray(%s)" % (k, ", ".join(q(x) for x in v)))
        elif isinstance(v, list):
            lines.append("%s = PackedInt32Array(%s)" % (k, ", ".join(str(x) for x in v)))
        else:
            raise TypeError(k)
    open(path, "w").write("\n".join(lines) + "\n")


def main():
    for v in VEHICLES:
        write_tres(os.path.join(ROOT, "data/vehicles", v["id"] + ".tres"), "res://scripts/core/vehicle_data.gd", "VehicleData", "Resource", v)
    report = []
    for t in TRACKS:
        segs = road_ref.build(t["layout"])
        st = road_ref.stats(segs)
        report.append((t["id"], st))
        write_tres(os.path.join(ROOT, "data/tracks", t["id"] + ".tres"), "res://scripts/core/track_data.gd", "TrackData", "Resource", t)
    write_tres(os.path.join(ROOT, "data/championships", CHAMPIONSHIP["id"] + ".tres"), "res://scripts/core/championship_data.gd", "ChampionshipData", "Resource", CHAMPIONSHIP)
    for tid, st in report:
        print("%-9s len=%4d  y=[%7.0f, %7.0f]  maxcurve=%.1f  meancurve=%.2f  zones=%s" % (tid, st["length"], st["min_y"], st["max_y"], st["max_curve"], st["mean_curve"], ",".join(st["zones"])))


if __name__ == "__main__":
    main()
