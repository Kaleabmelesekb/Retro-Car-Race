"""Python reference implementation of the track layout DSL (mirrors scripts/rendering/road.gd build_layout).

Layout grammar (tokens separated by ';' or newlines):
    S n                straight, n segments
    C n curve [hill]   curve (+ right / - left) eased in/out over n segments, optional hill (+up) over the same run
    H n hill           hill only
    R e h l curve hill raw run: enter / hold / leave segments
    W factor           target road width factor (eased in gradually)
    Z name             scenery zone for the following segments
    U kind             surface kind for the following segments (0 normal, 1 bridge, 2 rough)
"""
import math

SEG_LEN = 200.0
HILL_UNIT = 100.0
START_FLAT = 50


def ease_in(a, b, p):
    return a + (b - a) * p * p


def ease_out(a, b, p):
    return a + (b - a) * (1 - (1 - p) ** 2)


def ease_in_out(a, b, p):
    return a + (b - a) * (-math.cos(p * math.pi) / 2 + 0.5)


def build(layout):
    segs = []  # dicts: curve, y, width, zone, surface
    state = {"zone": "default", "surface": 0, "w_target": 1.0, "w": 1.0}

    def last_y():
        return segs[-1]["y"] if segs else 0.0

    def add_seg(curve, y):
        state["w"] += (state["w_target"] - state["w"]) * 0.04
        segs.append({"curve": curve, "y": y, "width": state["w"], "zone": state["zone"], "surface": state["surface"]})

    def add_road(enter, hold, leave, curve, hill):
        start_y = last_y()
        end_y = start_y + hill * HILL_UNIT
        total = enter + hold + leave
        for n in range(enter):
            add_seg(ease_in(0, curve, n / max(1, enter)), ease_in_out(start_y, end_y, n / total))
        for n in range(hold):
            add_seg(curve, ease_in_out(start_y, end_y, (enter + n) / total))
        for n in range(leave):
            add_seg(ease_in_out(curve, 0, n / max(1, leave)), ease_in_out(start_y, end_y, (enter + hold + n) / total))

    add_road(0, START_FLAT, 0, 0, 0)
    for raw in layout.replace("\n", ";").split(";"):
        tok = raw.split()
        if not tok:
            continue
        c = tok[0].upper()
        a = [] if c == "Z" else [float(x) for x in tok[1:]]
        if c == "S":
            add_road(0, int(a[0]), 0, 0, 0)
        elif c == "C":
            n = int(a[0])
            add_road(n // 4, n - 2 * (n // 4), n // 4, a[1], a[2] if len(a) > 2 else 0)
        elif c == "H":
            n = int(a[0])
            add_road(n // 4, n - 2 * (n // 4), n // 4, 0, a[1])
        elif c == "R":
            add_road(int(a[0]), int(a[1]), int(a[2]), a[3], a[4])
        elif c == "W":
            state["w_target"] = a[0]
        elif c == "Z":
            state["zone"] = tok[1]
        elif c == "U":
            state["surface"] = int(a[0])
        else:
            raise ValueError("bad token " + raw)
    # close the circuit: return to y=0 and straighten out
    final_n = 60
    y0 = last_y()
    for n in range(final_n):
        state["w"] += (1.0 - state["w"]) * 0.12  # width converges faster so the lap seam is clean
        segs.append({"curve": 0.0, "y": ease_in_out(y0, 0.0, (n + 1) / final_n), "width": state["w"],
                     "zone": state["zone"], "surface": state["surface"]})
    return segs


def stats(segs):
    ys = [s["y"] for s in segs]
    curv = [abs(s["curve"]) for s in segs]
    return dict(length=len(segs), min_y=min(ys), max_y=max(ys), max_curve=max(curv), mean_curve=sum(curv) / len(curv),
                zones=sorted(set(s["zone"] for s in segs)))
