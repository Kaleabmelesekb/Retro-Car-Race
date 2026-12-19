"""Rear-view pixel-art cars for APEX '89 (player/rival models + traffic). All original designs."""
from PIL import Image
from lib.canvas import Canvas
from lib.pal import *

CW, CH = 72, 48
CX, G = 36, 44  # centre column, ground row

GLASS = rgb("#1a1a52")
GLASS_HI = rgb("#3a4fa8")
TIRE = rgb("#15151f")
TIRE_HI = rgb("#2e2e40")
CHROME = rgb("#c8cfe8")
LIGHT_ON = rgb("#ff3040")
LIGHT_DIM = rgb("#a01526")


def pal(body, trim=CHARCOAL, stripe=None):
    return {"body": body, "dark": shade(body, 0.72), "light": shade(body, 1.28), "trim": trim, "stripe": stripe}


# Each model: geometry + two paints. a = default, b = rival alt livery.
MODELS = {
    "aurelia": dict(  # classic European sports coupe: round lights, centre stripe, chrome pipes
        W=50, ww=8, wh=10, clear=4, bump_h=7, deck_h=9, taper=3, cbw=34, ctw=26, ch=11, rake=0,
        lights="round", spoiler=None, stripe="centre", exhaust=[-8, 8], extra=None,
        paints={"a": pal(rgb("#e8431f"), stripe=CREAM), "b": pal(CREAM, stripe=rgb("#e8431f"))}),
    "hikari": dict(  # 1980s Japanese sports car: black lower valance, full-width light bar, lip spoiler
        W=52, ww=9, wh=10, clear=4, bump_h=8, deck_h=8, taper=2, cbw=36, ctw=28, ch=10, rake=0,
        lights="bar", spoiler="lip", stripe="hband", exhaust=[-12, 12], extra="valance",
        paints={"a": pal(CREAM, stripe=CYAN), "b": pal(rgb("#2a2f8f"), stripe=ORANGE)}),
    "thunder": dict(  # American muscle: wide, flat deck, fastback, twin stripes, fat pipes
        W=58, ww=10, wh=11, clear=4, bump_h=8, deck_h=8, taper=2, cbw=40, ctw=32, ch=10, rake=0,
        lights="square4", spoiler=None, stripe="twin", exhaust=[-15, -9, 9, 15], extra="chrome_bumper",
        paints={"a": pal(rgb("#1d2160"), stripe=ORANGE), "b": pal(ORANGE, stripe=CHARCOAL)}),
    "wisp": dict(  # lightweight racing coupe: narrow, tall bubble cabin, wing
        W=42, ww=7, wh=10, clear=4, bump_h=6, deck_h=8, taper=3, cbw=30, ctw=22, ch=13, rake=0,
        lights="slim", spoiler="wing", stripe="none", exhaust=[0], extra=None,
        paints={"a": pal(rgb("#22c46c"), stripe=CREAM), "b": pal(CREAM, stripe=rgb("#22c46c"))}),
    "vortex": dict(  # exotic supercar: very low and wide, huge wing, diffuser
        W=60, ww=11, wh=10, clear=3, bump_h=6, deck_h=7, taper=5, cbw=30, ctw=20, ch=9, rake=0,
        lights="split", spoiler="bigwing", stripe="none", exhaust=[-5, 5], extra="diffuser",
        paints={"a": pal(MAGENTA, stripe=CYAN), "b": pal(rgb("#27e0f5"), stripe=MAGENTA)}),
    "ridge": dict(  # rally hatch: tall stance, mud flaps, roof scoop and light pod
        W=48, ww=9, wh=12, clear=6, bump_h=8, deck_h=9, taper=2, cbw=38, ctw=34, ch=13, rake=0,
        lights="square", spoiler="rallywing", stripe="roof", exhaust=[-14], extra="rally",
        paints={"a": pal(rgb("#1f7fe0"), stripe=CREAM), "b": pal(ORANGE, stripe=CREAM)}),
}
MODEL_ORDER = ["aurelia", "hikari", "thunder", "wisp", "vortex", "ridge"]


def _trap(cv, cx, y_top, y_bot, w_top, w_bot, c):
    cv.poly([(cx - w_top // 2, y_top), (cx + w_top // 2 - 1, y_top), (cx + w_bot // 2 - 1, y_bot), (cx - w_bot // 2, y_bot)], c)


def draw_car(m, paint="a", turn=0.0):
    """turn in [-1, 1]: negative = steering left. Returns (RGBA image, meta dict)."""
    p = m["paints"][paint]
    cv = Canvas(CW, CH)
    W, ww, wh = m["W"], m["ww"], m["wh"]
    body_bot = G - m["clear"]
    bump_top = body_bot - m["bump_h"] + 1
    deck_top = bump_top - m["deck_h"]
    cab_bot = deck_top
    cab_top = cab_bot - m["ch"]
    lx, rx = CX - W // 2, CX + W // 2 - 1  # body left/right
    lights = []
    exhaust = []

    # --- tires
    for side in (-1, 1):
        x0 = lx + 1 if side < 0 else rx - ww
        cv.rect(x0, G - wh + 1, x0 + ww - 1, G, TIRE)
        cv.vline(x0 + (1 if side < 0 else ww - 2), G - wh + 2, G - 1, TIRE_HI)
        cv.hline(x0, x0 + ww - 1, G, TIRE_HI if False else TIRE)

    # --- cabin (behind deck so deck overlaps its base)
    t = abs(turn)
    side = 0 if t < 0.05 else (3 if t < 0.6 else 5)
    # side slab shows the flank of the car on the outside of the turn
    if side:
        s = 1 if turn < 0 else -1  # turning left -> we see the car's right flank
        x_edge = rx + 1 if s > 0 else lx - 1
        pts = [(x_edge, deck_top + 1), (x_edge + s * side, deck_top + 3), (x_edge + s * side, body_bot - 1), (x_edge, body_bot)]
        cv.poly(pts, p["dark"])
        # cabin flank
        cx0 = CX + s * (m["cbw"] // 2 - 1)
        cv.poly([(cx0, cab_top + 2), (cx0 + s * (side - 1), cab_top + 3), (cx0 + s * (side - 1), cab_bot), (cx0, cab_bot)], shade(p["body"], 0.6))
    _trap(cv, CX, cab_top, cab_bot, m["ctw"], m["cbw"], p["body"])
    # roof highlight and glass
    cv.hline(CX - m["ctw"] // 2 + 2, CX + m["ctw"] // 2 - 3, cab_top, p["light"])
    gi = 3
    _trap(cv, CX, cab_top + 2, cab_bot - 1, max(4, m["ctw"] - 2 * gi), m["cbw"] - 2 * gi, GLASS)
    gx0 = CX - (m["ctw"] - 2 * gi) // 2 + 1
    cv.line([(gx0, cab_top + 3), (gx0 + 3, cab_top + 3)], GLASS_HI)
    cv.px(gx0 + 1, cab_top + 4, GLASS_HI)
    # centre pillar for hatch-like cars
    if m["extra"] == "rally":
        cv.vline(CX, cab_top + 2, cab_bot - 1, p["body"])
        # roof scoop
        cv.rect(CX - 4, cab_top - 3, CX + 3, cab_top - 1, CHARCOAL)
        cv.hline(CX - 3, CX + 2, cab_top - 2, GREY_D)
        # roof light pod
        for lxp in (-11, -5, 5, 10):
            cv.rect(CX + lxp - 1, cab_top - 2, CX + lxp + 1, cab_top, YELLOW)
            cv.px(CX + lxp, cab_top - 3, CREAM)
    if p["stripe"] and m["stripe"] == "roof":
        cv.hline(CX - m["ctw"] // 2 + 1, CX + m["ctw"] // 2 - 2, cab_top + 1, p["stripe"])
    if p["stripe"] and m["stripe"] in ("centre", "twin"):
        # stripe over the roof
        if m["stripe"] == "centre":
            cv.rect(CX - 2, cab_top, CX + 1, cab_top + 1, p["stripe"])
        else:
            cv.rect(CX - 5, cab_top, CX - 3, cab_top + 1, p["stripe"])
            cv.rect(CX + 2, cab_top, CX + 4, cab_top + 1, p["stripe"])

    # --- rear deck (trunk) with taper
    for yy in range(deck_top, bump_top):
        f = (yy - deck_top) / max(1, m["deck_h"] - 1)
        inset = int(round(m["taper"] * (1 - f)))
        cv.hline(lx + inset, rx - inset, yy, p["body"])
    cv.hline(lx + m["taper"], rx - m["taper"], deck_top, p["light"])  # top highlight
    cv.vline(lx + m["taper"] - (1 if m["taper"] else 0), deck_top + 1, deck_top + 2, p["light"])
    # shaded flanks of deck
    cv.vline(lx, bump_top - 3, bump_top - 1, p["dark"])
    cv.vline(rx, bump_top - 3, bump_top - 1, p["dark"])

    # --- bumper / lower valance
    bump_col = p["body"]
    if m["extra"] in ("valance", "diffuser"):
        bump_col = CHARCOAL
    if m["extra"] == "chrome_bumper":
        bump_col = p["dark"]
    cv.rect(lx, bump_top, rx, body_bot, bump_col)
    cv.hline(lx, rx, bump_top, shade(bump_col, 1.18))
    cv.hline(lx + 1, rx - 1, body_bot, shade(bump_col, 0.6))
    if m["extra"] == "chrome_bumper":
        cv.rect(lx + 2, bump_top + 2, rx - 2, bump_top + 3, CHROME)
    if m["extra"] == "diffuser":
        for fx in range(lx + 6, rx - 5, 5):
            cv.vline(fx, bump_top + 2, body_bot, rgb("#0a0a14"))
        cv.hline(lx + 4, rx - 4, bump_top + 1, GREY_D)
    if m["extra"] == "rally":
        # mud flaps
        for side_x in (lx + 1, rx - 3):
            cv.rect(side_x, body_bot - 1, side_x + 2, G - 3, rgb("#0d0d16"))
        cv.rect(CX - 8, bump_top + 1, CX + 7, bump_top + 2, GREY_D)

    # --- stripes on deck
    if p["stripe"]:
        s0 = p["stripe"]
        if m["stripe"] == "centre":
            cv.rect(CX - 2, deck_top, CX + 1, bump_top - 1, s0)
        elif m["stripe"] == "twin":
            cv.rect(CX - 6, deck_top, CX - 4, bump_top - 1, s0)
            cv.rect(CX + 3, deck_top, CX + 5, bump_top - 1, s0)
        elif m["stripe"] == "hband":
            cv.hline(lx + m["taper"], rx - m["taper"], deck_top + 2, s0)
            cv.hline(lx + m["taper"], rx - m["taper"], deck_top + 3, shade(s0, 0.75))

    # --- tail lights
    ly1 = bump_top - 1
    L = m["lights"]
    if L == "round":
        for sx in (-1, 1):
            c0 = CX + sx * (W // 2 - 8)
            cv.circle(c0, ly1 - 3, 3, CHARCOAL)
            cv.circle(c0, ly1 - 3, 2, LIGHT_ON)
            cv.px(c0 - 1, ly1 - 4, CREAM)
            lights.append((c0 - 2, ly1 - 5, c0 + 2, ly1 - 1))
    elif L == "bar":
        y0 = deck_top + 4
        cv.rect(lx + 2, y0, rx - 2, y0 + 3, CHARCOAL)
        cv.rect(lx + 3, y0 + 1, CX - 5, y0 + 2, LIGHT_ON)
        cv.rect(CX + 4, y0 + 1, rx - 3, y0 + 2, LIGHT_ON)
        cv.rect(CX - 4, y0 + 1, CX + 3, y0 + 2, LIGHT_DIM)
        lights.append((lx + 3, y0, CX - 5, y0 + 3))
        lights.append((CX + 4, y0, rx - 3, y0 + 3))
    elif L == "square4":
        for sx in (-1, 1):
            for k in (0, 1):
                x0 = CX + sx * (W // 2 - 6 - k * 6) - 2
                cv.rect(x0, ly1 - 4, x0 + 4, ly1 - 1, CHARCOAL)
                cv.rect(x0 + 1, ly1 - 3, x0 + 3, ly1 - 2, LIGHT_ON)
                lights.append((x0, ly1 - 4, x0 + 4, ly1 - 1))
    elif L == "slim":
        cv.rect(lx + 3, ly1 - 3, rx - 3, ly1 - 2, LIGHT_ON)
        cv.hline(lx + 3, rx - 3, ly1 - 4, p["dark"])
        lights.append((lx + 3, ly1 - 3, CX - 3, ly1 - 2))
        lights.append((CX + 2, ly1 - 3, rx - 3, ly1 - 2))
    elif L == "split":
        for sx in (-1, 1):
            x0 = CX + sx * (W // 2 - 14) - 6 if sx < 0 else CX + (W // 2 - 14) - 6 + 0
        # two angular clusters
        for x0, x1 in ((lx + 4, lx + 17), (rx - 17, rx - 4)):
            cv.rect(x0, ly1 - 3, x1, ly1 - 1, CHARCOAL)
            cv.rect(x0 + 1, ly1 - 2, x1 - 1, ly1 - 2, LIGHT_ON)
            cv.px(x0, ly1 - 4, CHARCOAL)
            lights.append((x0, ly1 - 3, x1, ly1 - 1))
    elif L == "square":
        for sx in (-1, 1):
            x0 = CX + sx * (W // 2 - 7) - 3
            cv.rect(x0, ly1 - 5, x0 + 5, ly1 - 1, CHARCOAL)
            cv.rect(x0 + 1, ly1 - 4, x0 + 4, ly1 - 2, LIGHT_ON)
            lights.append((x0, ly1 - 5, x0 + 5, ly1 - 1))

    # --- licence plate
    if m["lights"] not in ("bar",) and m["extra"] != "diffuser":
        py = bump_top + 1
        cv.rect(CX - 4, py, CX + 3, py + 2, CREAM)
        cv.hline(CX - 3, CX + 2, py + 1, GREY_D)
    elif m["lights"] == "bar":
        cv.rect(CX - 4, bump_top + 2, CX + 3, bump_top + 4, CREAM)
        cv.hline(CX - 3, CX + 2, bump_top + 3, GREY_D)

    # --- spoilers
    sp = m["spoiler"]
    if sp == "lip":
        cv.hline(lx + 2, rx - 2, deck_top - 1, p["dark"])
        cv.hline(lx + 3, rx - 3, deck_top - 2, CHARCOAL)
    elif sp in ("wing", "bigwing", "rallywing"):
        ww2 = W + (4 if sp == "bigwing" else -4 if sp == "wing" else 0)
        wy = deck_top - (2 if sp != "bigwing" else 3)
        x0, x1 = CX - ww2 // 2, CX + ww2 // 2 - 1
        thick = 2 if sp != "bigwing" else 3
        cv.rect(x0, wy - thick + 1, x1, wy, CHARCOAL)
        cv.hline(x0, x1, wy - thick + 1, p["stripe"] or GREY)
        cv.rect(x0, wy - thick - 1 if sp == "bigwing" else wy - thick, x0, wy + 2, CHARCOAL)
        cv.rect(x1, wy - thick - 1 if sp == "bigwing" else wy - thick, x1, wy + 2, CHARCOAL)
        for ux in (CX - ww2 // 4, CX + ww2 // 4):
            cv.rect(ux, wy + 1, ux + 1, deck_top + 1, GREY_D)

    # --- exhausts
    for ex in m["exhaust"]:
        cx0 = CX + ex
        cv.ellipse(cx0 - 2, body_bot - 1, cx0 + 1, body_bot + 2, CHROME)
        cv.ellipse(cx0 - 1, body_bot, cx0, body_bot + 1, rgb("#0a0a14"))
        exhaust.append((cx0, body_bot + 1))

    # --- steering shear (cabin leans out of the turn)
    im = cv.im
    if t >= 0.05:
        maxs = 2 if t < 0.6 else 4
        out = Image.new("RGBA", (CW, CH), CLEAR)
        top = cab_top - 4
        for y in range(CH):
            if y > body_bot or y < top:
                f = 0.0
            else:
                f = (body_bot - y) / float(body_bot - top)
            sh = int(round((-1 if turn < 0 else 1) * maxs * f))
            row = im.crop((0, y, CW, y + 1))
            out.alpha_composite(row, (sh, y))
        im = out
        def sh_at(y):
            f = 0.0 if (y > body_bot or y < top) else (body_bot - y) / float(body_bot - top)
            return int(round((-1 if turn < 0 else 1) * maxs * f))
        lights = [(a + sh_at(b), b, c + sh_at(d), d) for a, b, c, d in lights]
        exhaust = [(a + sh_at(b), b) for a, b in exhaust]
    cv2 = Canvas(CW, CH)
    cv2.im = im
    cv2.d = __import__("PIL.ImageDraw", fromlist=["ImageDraw"]).Draw(im)
    cv2.outline(OUTLINE)
    return cv2.im, {"lights": lights, "exhaust": exhaust}


# ------------------------------------------------------------------ traffic
TRAFFIC_PAINTS = {
    "a": rgb("#e8d8b0"),   # cream
    "b": rgb("#1f9fb5"),   # teal
    "c": rgb("#e0a82e"),   # gold
    "d": rgb("#4b3d9c"),   # violet
}
TRAFFIC = {
    "sedan": dict(W=44, ww=7, wh=9, bump_h=6, deck_h=7, cbw=34, ctw=28, ch=11),
    "hatch": dict(W=40, ww=7, wh=9, bump_h=6, deck_h=6, cbw=34, ctw=32, ch=14),
    "van": dict(W=46, ww=7, wh=10, bump_h=6, deck_h=20, cbw=44, ctw=44, ch=0),
    "truck": dict(W=52, ww=9, wh=12, bump_h=6, deck_h=30, cbw=50, ctw=50, ch=0),
}


def draw_traffic(kind, paint):
    m = TRAFFIC[kind]
    col = TRAFFIC_PAINTS[paint]
    body, dark, light = col, shade(col, 0.7), shade(col, 1.25)
    cv = Canvas(72, 72)
    cx, g = 36, 68
    W = m["W"]
    lx, rx = cx - W // 2, cx + W // 2 - 1
    body_bot = g - 4
    bump_top = body_bot - m["bump_h"] + 1
    deck_top = bump_top - m["deck_h"]
    lights = []
    for side in (-1, 1):
        x0 = lx + 1 if side < 0 else rx - m["ww"]
        cv.rect(x0, g - m["wh"] + 1, x0 + m["ww"] - 1, g, TIRE)
        cv.vline(x0 + 1 if side < 0 else x0 + m["ww"] - 2, g - m["wh"] + 2, g - 1, TIRE_HI)
    if m["ch"] > 0:
        _trap(cv, cx, deck_top - m["ch"], deck_top, m["ctw"], m["cbw"], body)
        _trap(cv, cx, deck_top - m["ch"] + 2, deck_top - 1, m["ctw"] - 6, m["cbw"] - 6, GLASS)
        cv.hline(cx - m["ctw"] // 2 + 2, cx + m["ctw"] // 2 - 3, deck_top - m["ch"], light)
        cv.line([(cx - m["ctw"] // 2 + 4, deck_top - m["ch"] + 3), (cx - m["ctw"] // 2 + 7, deck_top - m["ch"] + 3)], GLASS_HI)
    cv.rect(lx, deck_top, rx, bump_top - 1, body)
    cv.hline(lx, rx, deck_top, light)
    cv.vline(lx, deck_top + 1, bump_top - 1, dark)
    cv.vline(rx, deck_top + 1, bump_top - 1, dark)
    if kind in ("van", "truck"):
        # box body: panel lines, door split, roof highlight
        cv.vline(cx, deck_top + 2, bump_top - 2, dark)
        cv.vline(cx - 1, deck_top + 2, bump_top - 2, light)
        for yy in range(deck_top + 4, bump_top - 3, 7):
            cv.hline(lx + 2, rx - 2, yy, dark)
        cv.rect(cx - 5, deck_top + 5, cx - 2, deck_top + 8, shade(body, 1.1))
        if kind == "truck":
            cv.rect(lx + 2, deck_top + 2, rx - 2, deck_top + 3, shade(body, 1.15))
            cv.rect(lx - 1, deck_top + 10, lx, bump_top - 3, dark)
            cv.rect(rx, deck_top + 10, rx + 1, bump_top - 3, dark)
    cv.rect(lx, bump_top, rx, body_bot, CHARCOAL)
    cv.hline(lx, rx, bump_top, GREY_D)
    # lights
    ly = bump_top - 4
    for x0 in (lx + 2, rx - 6):
        cv.rect(x0, ly, x0 + 4, ly + 3, CHARCOAL)
        cv.rect(x0 + 1, ly + 1, x0 + 3, ly + 2, LIGHT_ON)
        lights.append((x0, ly, x0 + 4, ly + 3))
    cv.rect(cx - 4, bump_top + 1, cx + 3, bump_top + 3, CREAM)
    cv.hline(cx - 3, cx + 2, bump_top + 2, GREY_D)
    cv.outline(OUTLINE)
    return cv.im, {"lights": lights, "exhaust": []}


def build_all():
    """Returns list of (name, image, meta)."""
    out = []
    steps = {"c": 0.0, "l1": -0.4, "l2": -1.0, "r1": 0.4, "r2": 1.0}
    for name in MODEL_ORDER:
        m = MODELS[name]
        for paint in ("a", "b"):
            for key, tv in steps.items():
                if paint == "b" and key in ("l2", "r2"):
                    continue
                im, meta = draw_car(m, paint, tv)
                out.append((f"car_{name}_{paint}_{key}", im, meta))
    for kind in TRAFFIC:
        for paint in TRAFFIC_PAINTS:
            im, meta = draw_traffic(kind, paint)
            out.append((f"tr_{kind}_{paint}", im, meta))
    return out


if __name__ == "__main__":
    import sys
    sheet = Image.new("RGBA", (CW * 5 + 20, (CH + 4) * 8), (24, 22, 60, 255))
    y = 0
    for name in MODEL_ORDER:
        for paint in ("a",):
            x = 0
            for key, tv in {"l2": -1.0, "l1": -0.4, "c": 0.0, "r1": 0.4, "r2": 1.0}.items():
                im, _ = draw_car(MODELS[name], paint, tv)
                sheet.alpha_composite(im, (x, y))
                x += CW + 4
            y += CH + 4
    sheet = sheet.crop((0, 0, sheet.width, y)).resize((sheet.width * 3, y * 3), Image.NEAREST)
    sheet.save("/home/claude/retro-car-race/docs/_cars_preview.png")
    t = Image.new("RGBA", (72 * 8, 72 * 2), (24, 22, 60, 255))
    i = 0
    for kind in TRAFFIC:
        for paint in ("a", "b"):
            im, _ = draw_traffic(kind, paint)
            t.alpha_composite(im, (i * 72, 0))
            i += 1
    t.resize((t.width * 2, t.height * 2), Image.NEAREST).save("/home/claude/retro-car-race/docs/_traffic_preview.png")
    print("ok")
