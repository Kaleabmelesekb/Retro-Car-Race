"""Roadside scenery sprites for APEX '89. Each entry: name -> (image, meta).
meta: scale (world-size multiplier vs. px), mirror (also emit *_f), glow [(x, y, r, colour)], anim frames."""
import math
import random
from PIL import Image
from lib.canvas import Canvas
from lib.pal import *
from lib import font5x7

REG = {}


def reg(name, **meta):
    def deco(fn):
        REG[name] = (fn, meta)
        return fn
    return deco


def bez(p0, p1, p2, n=14):
    pts = []
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def thick_path(cv, pts, w0, w1, col):
    n = len(pts) - 1
    for i in range(n):
        w = w0 + (w1 - w0) * i / max(1, n - 1)
        a, b = pts[i], pts[i + 1]
        cv.line([a, b], col, width=max(1, int(round(w))))


def rock_poly(cv, pts, base, light, dark):
    cv.poly(pts, base)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    cx = sum(xs) / len(xs)
    top = min(ys)
    # lit facet on the upper-left, shaded facet on the right
    cv.poly([pts[0]] + [p for p in pts[1:len(pts) // 2 + 1]] + [(cx, top + (max(ys) - top) * 0.45)], light)
    cv.poly([(cx + 2, top + (max(ys) - top) * 0.4)] + pts[len(pts) // 2:], dark)


# ================================================================= trees
@reg("palm_a", scale=2.0, mirror=True)
def palm_a():
    cv = Canvas(80, 112)
    trunk = bez((36, 106), (34, 70), (44, 30), 18)
    thick_path(cv, trunk, 5, 3, BROWN)
    thick_path(cv, [(x - 1, y) for x, y in trunk], 2, 1, BROWN_L)
    for i in range(0, len(trunk) - 1):
        x, y = trunk[i]
        cv.hline(x - 3, x + 2, y, BROWN_D)
    cx, cy = 44, 30
    fronds = [(-34, -10, -40, 14), (-28, -22, -30, 22), (-14, -30, -8, -18), (10, -30, 16, -16), (28, -22, 32, 20), (34, -10, 40, 16), (0, -34, 0, -24)]
    for ox, oy, ex, ey in fronds:
        mid = (cx + ox * 0.6, cy + oy)
        end = (cx + ex, cy + ey)
        pts = bez((cx, cy), mid, end, 12)
        thick_path(cv, [(x, y + 2) for x, y in pts], 4, 1, GREEN_DD)
        thick_path(cv, pts, 3, 1, GREEN_D)
        thick_path(cv, [(x, y - 1) for x, y in pts[:8]], 1, 1, GREEN)
    cv.circle(cx - 3, cy + 3, 2, BROWN_D)
    cv.circle(cx + 3, cy + 4, 2, BROWN)
    cv.circle(cx, cy + 1, 3, GREEN_DD)
    cv.outline(OUTLINE)
    return cv


@reg("pine_a", scale=2.0, mirror=False)
def pine_a(snow=False):
    cv = Canvas(52, 96)
    cx = 26
    cv.rect(cx - 2, 78, cx + 1, 93, BROWN_D)
    cv.vline(cx - 2, 78, 93, BROWN)
    tiers = 5
    for i in range(tiers):
        top = 4 + i * 15
        bot = top + 26 - (0 if i < tiers - 1 else 4)
        hw = 8 + i * 4
        cv.poly([(cx, top), (cx + hw, bot), (cx - hw, bot)], GREEN_DD)
        cv.poly([(cx, top), (cx - hw, bot), (cx - 1, bot)], GREEN_D)
        cv.poly([(cx, top + 2), (cx - hw + 3, bot - 2), (cx - hw + 8, bot - 2), (cx - 1, top + 8)], GREEN)
        if snow:
            cv.poly([(cx, top), (cx + hw // 2 + 1, top + (bot - top) // 2 - 2), (cx + 2, top + 9), (cx - 3, top + 12), (cx - hw // 2 - 1, top + (bot - top) // 2 - 2)], SNOW)
            cv.hline(cx - hw + 2, cx + hw - 2, bot - 1, SNOW if i % 2 == 0 else GREEN_DD)
    cv.outline(OUTLINE)
    return cv


@reg("pine_snow", scale=2.0, mirror=False)
def pine_snow():
    return pine_a(snow=True)


@reg("oak_a", scale=2.0, mirror=True)
def oak_a():
    cv = Canvas(72, 88)
    cv.rect(30, 52, 38, 85, BROWN)
    cv.vline(30, 52, 85, BROWN_L)
    cv.rect(36, 56, 38, 85, BROWN_D)
    cv.poly([(34, 60), (22, 46), (24, 44), (34, 54)], BROWN)
    cv.poly([(35, 58), (48, 44), (46, 42), (35, 52)], BROWN_D)
    blobs = [(36, 28, 20), (20, 38, 14), (52, 38, 14), (28, 20, 13), (46, 20, 13), (36, 44, 12)]
    for x, y, r in blobs:
        cv.circle(x + 2, y + 3, r, GREEN_DD)
    for x, y, r in blobs:
        cv.circle(x, y, r, GREEN_D)
    for x, y, r in blobs:
        cv.circle(x - 3, y - 4, int(r * 0.7), GREEN)
    rng = random.Random(7)
    for _ in range(18):
        cv.px(rng.randint(14, 58), rng.randint(8, 50), LIME)
    cv.outline(OUTLINE)
    return cv


@reg("bush", scale=2.0, mirror=True)
def bush():
    cv = Canvas(40, 24)
    for x, y, r in ((12, 15, 8), (22, 13, 9), (30, 16, 7)):
        cv.circle(x, y + 1, r, GREEN_DD)
    for x, y, r in ((12, 14, 7), (22, 12, 8), (30, 15, 6)):
        cv.circle(x, y, r, GREEN_D)
    for x, y, r in ((11, 12, 4), (21, 9, 5), (29, 13, 3)):
        cv.circle(x, y, r, GREEN)
    cv.outline(OUTLINE)
    return cv


@reg("flowers", scale=2.0, mirror=True)
def flowers():
    cv = Canvas(44, 22)
    rng = random.Random(3)
    cv.ellipse(2, 12, 41, 20, GREEN_D)
    for _ in range(14):
        x, y = rng.randint(4, 38), rng.randint(8, 17)
        col = rng.choice([MAGENTA, GOLD, CREAM, PINK])
        cv.px(x, y, col)
        cv.px(x, y + 1, GREEN_DD)
    cv.outline(OUTLINE)
    return cv


@reg("tree_dead", scale=2.0, mirror=True)
def tree_dead():
    cv = Canvas(60, 80)
    cv.rect(28, 40, 33, 77, GREY_D)
    cv.vline(28, 40, 77, GREY)
    for pts in ([(30, 50), (14, 34), (10, 20)], [(31, 44), (46, 30), (50, 14)], [(30, 36), (24, 18), (28, 6)], [(14, 34), (6, 34)], [(46, 30), (54, 34)]):
        cv.line(pts, GREY_D, width=2)
        cv.line([(x - 1, y) for x, y in pts], GREY)
    cv.outline(OUTLINE)
    return cv


# ================================================================= desert / rocks
@reg("cactus_a", scale=2.0, mirror=True)
def cactus_a():
    cv = Canvas(48, 80)
    cx = 24
    cv.rect(cx - 5, 10, cx + 4, 77, GREEN_D)
    cv.ellipse(cx - 5, 5, cx + 4, 16, GREEN_D)
    cv.vline(cx - 4, 12, 76, GREEN)
    cv.vline(cx + 3, 12, 76, GREEN_DD)
    cv.rect(cx - 16, 40, cx - 5, 45, GREEN_D)
    cv.rect(cx - 17, 22, cx - 12, 45, GREEN_D)
    cv.ellipse(cx - 17, 18, cx - 12, 26, GREEN_D)
    cv.vline(cx - 16, 24, 44, GREEN)
    cv.rect(cx + 4, 32, cx + 15, 37, GREEN_D)
    cv.rect(cx + 11, 16, cx + 16, 37, GREEN_D)
    cv.ellipse(cx + 11, 12, cx + 16, 20, GREEN_D)
    cv.vline(cx + 12, 18, 36, GREEN)
    cv.vline(cx + 15, 18, 36, GREEN_DD)
    for y in range(14, 76, 6):
        cv.px(cx - 6, y, CREAM)
        cv.px(cx + 5, y + 2, CREAM)
    cv.px(cx, 6, MAGENTA)
    cv.px(cx + 1, 6, PINK)
    cv.outline(OUTLINE)
    return cv


@reg("cactus_b", scale=2.0, mirror=True)
def cactus_b():
    cv = Canvas(36, 34)
    cv.ellipse(5, 6, 30, 30, GREEN_D)
    cv.ellipse(8, 8, 20, 26, GREEN)
    for x in (10, 15, 20, 25):
        cv.vline(x, 9, 28, GREEN_DD)
    cv.px(17, 5, MAGENTA)
    cv.px(18, 5, GOLD)
    cv.px(17, 4, PINK)
    cv.outline(OUTLINE)
    return cv


@reg("rock_a", scale=2.0, mirror=True)
def rock_a():
    cv = Canvas(56, 36)
    pts = [(3, 32), (6, 18), (16, 8), (30, 4), (44, 12), (52, 24), (50, 32)]
    rock_poly(cv, pts, GREY_D, GREY_L, rgb("#383c58"))
    cv.hline(8, 44, 32, rgb("#2b2e46"))
    cv.outline(OUTLINE)
    return cv


@reg("rock_b", scale=2.0, mirror=True)
def rock_b():
    cv = Canvas(44, 48)
    pts = [(4, 44), (3, 24), (12, 8), (24, 3), (36, 12), (40, 28), (38, 44)]
    rock_poly(cv, pts, BROWN_L, rgb("#c58f55"), BROWN_D)
    cv.outline(OUTLINE)
    return cv


@reg("mesa", scale=2.4, mirror=True)
def mesa():
    cv = Canvas(176, 112)
    strata = [CLAY, rgb("#d9733a"), CLAY_D, rgb("#e08a4a"), CLAY, SAND_D]
    top = 10
    x_l, x_r = 30, 146
    layers = len(strata)
    ph = (108 - top) // layers
    for i, col in enumerate(strata):
        y0 = top + i * ph
        y1 = y0 + ph
        inset0 = int(i * 3.4) * -1 + (0 if i else 6)
        left0 = x_l - 8 * i + (8 if i == 0 else 0)
        right0 = x_r + 8 * i - (8 if i == 0 else 0)
        left1 = x_l - 8 * (i + 1)
        right1 = x_r + 8 * (i + 1)
        cv.poly([(left0, y0), (right0, y0), (right1, y1), (left1, y1)], col)
        cv.poly([(right0 - 26, y0), (right0, y0), (right1, y1), (right1 - 30, y1)], shade(col, 0.78))
        cv.hline(left0, right0, y0, shade(col, 1.22))
    cv.hline(x_l + 8, x_r - 8, top, shade(CLAY, 1.4))
    # scree skirt
    cv.poly([(x_l - 8 * layers, 108), (x_l - 8 * layers + 18, 100), (x_r + 8 * layers - 18, 100), (x_r + 8 * layers, 108)], SAND_D)
    cv.outline(OUTLINE)
    return cv


@reg("cliff", scale=2.4, mirror=True)
def cliff():
    cv = Canvas(160, 120)
    pts = [(6, 116), (10, 60), (30, 26), (56, 12), (84, 8), (110, 20), (138, 44), (152, 116)]
    cv.poly(pts, GREY_D)
    cv.poly([(84, 8), (110, 20), (138, 44), (152, 116), (112, 116), (104, 60)], rgb("#383c58"))
    cv.poly([(30, 26), (56, 12), (84, 8), (70, 60), (40, 116), (10, 116), (10, 60)], GREY)
    rng = random.Random(11)
    for _ in range(26):
        x = rng.randint(14, 146)
        y0 = rng.randint(30, 100)
        cv.vline(x, y0, y0 + rng.randint(6, 18), rgb("#30334e"))
    cv.poly([(56, 12), (84, 8), (110, 20), (96, 30), (84, 22), (66, 34), (42, 28), (30, 26)], SNOW)
    cv.poly([(110, 20), (122, 30), (112, 36), (100, 30)], rgb("#cfe3f5"))
    cv.outline(OUTLINE)
    return cv


@reg("haybale", scale=2.0, mirror=True)
def haybale():
    cv = Canvas(36, 30)
    cv.ellipse(4, 4, 30, 26, GOLD)
    cv.ellipse(8, 8, 26, 22, SAND)
    cv.circle(17, 15, 4, GOLD)
    cv.circle(17, 15, 2, SAND_D)
    cv.outline(OUTLINE)
    return cv


# ================================================================= street furniture
def _lamp(head, glow, arm_col=GREY_L):
    cv = Canvas(52, 112)
    cv.rect(10, 12, 13, 109, GREY_D)
    cv.vline(10, 12, 109, GREY)
    cv.rect(7, 104, 16, 109, GREY_D)
    cv.line([(12, 14), (14, 6), (24, 4), (40, 6)], GREY_D, width=3)
    cv.line([(12, 14), (14, 5), (24, 3), (40, 5)], arm_col, width=1)
    cv.rect(34, 6, 46, 10, head[0])
    cv.rect(35, 10, 45, 11, head[1])
    cv.outline(OUTLINE)
    return cv, [(40, 14, 22, glow)]


@reg("lamp_sodium", scale=2.0, mirror=True)
def lamp_sodium():
    cv, g = _lamp((ORANGE_L, GOLD), ORANGE_L)
    lamp_sodium.glow = g
    return cv


@reg("lamp_neon", scale=2.0, mirror=True)
def lamp_neon():
    cv, g = _lamp((CYAN, CYAN_L), CYAN)
    lamp_neon.glow = g
    return cv


@reg("lamp_white", scale=2.0, mirror=True)
def lamp_white():
    cv, g = _lamp((CREAM, WHITE), CREAM)
    lamp_white.glow = g
    return cv


@reg("pole", scale=2.0, mirror=True)
def pole():
    cv = Canvas(44, 104)
    cv.rect(19, 4, 22, 101, BROWN_D)
    cv.vline(19, 4, 101, BROWN)
    cv.rect(6, 14, 36, 16, BROWN_D)
    cv.rect(10, 24, 32, 25, BROWN_D)
    for x in (7, 14, 28, 35):
        cv.rect(x, 12, x, 13, CREAM)
    cv.line([(6, 16), (2, 26)], GREY_D)
    cv.line([(36, 16), (40, 26)], GREY_D)
    cv.outline(OUTLINE)
    return cv


@reg("post", scale=2.0, mirror=False)
def post():
    cv = Canvas(12, 30)
    cv.rect(4, 2, 7, 27, CREAM)
    cv.rect(4, 2, 7, 7, ORANGE)
    cv.px(5, 4, CREAM)
    cv.outline(OUTLINE)
    return cv


@reg("guardrail", scale=2.0, mirror=False)
def guardrail():
    cv = Canvas(72, 22)
    for x in (6, 34, 62):
        cv.rect(x, 8, x + 2, 20, GREY_D)
    cv.rect(0, 6, 71, 12, GREY_L)
    cv.hline(0, 71, 6, CREAM)
    cv.hline(0, 71, 11, GREY)
    cv.hline(0, 71, 12, GREY_D)
    for x in range(4, 70, 14):
        cv.px(x, 9, GREY_D)
    cv.rect(0, 4, 71, 5, MAGENTA_D if False else GREY_D)
    cv.outline(OUTLINE)
    return cv


@reg("fence", scale=2.0, mirror=False)
def fence():
    cv = Canvas(72, 26)
    for x in range(4, 70, 16):
        cv.rect(x, 4, x + 3, 23, WOOD)
        cv.vline(x, 4, 23, BROWN_L)
        cv.vline(x + 3, 4, 23, BROWN)
    cv.rect(0, 9, 71, 11, WOOD)
    cv.rect(0, 17, 71, 19, WOOD)
    cv.hline(0, 71, 9, BROWN_L)
    cv.hline(0, 71, 17, BROWN_L)
    cv.hline(0, 71, 11, BROWN)
    cv.hline(0, 71, 19, BROWN)
    cv.outline(OUTLINE)
    return cv


@reg("stand", scale=2.0, mirror=True)
def stand():
    cv = Canvas(128, 80)
    cv.rect(4, 66, 123, 74, GREY_D)
    rng = random.Random(5)
    cols = [MAGENTA, CYAN, GOLD, CREAM, ORANGE, PINK, LIME]
    for row in range(4):
        y = 14 + row * 13
        cv.rect(4, y + 8, 123, y + 11, GREY if row % 2 else GREY_L)
        for x in range(8, 120, 6):
            c = rng.choice(cols)
            cv.rect(x, y, x + 3, y + 7, c)
            cv.rect(x + 1, y - 2, x + 2, y - 1, rgb("#f2c9a0"))
    cv.rect(0, 4, 127, 7, MAGENTA)
    cv.rect(0, 8, 127, 9, MAGENTA_D)
    cv.rect(2, 4, 3, 70, GREY_D)
    cv.rect(124, 4, 125, 70, GREY_D)
    cv.outline(OUTLINE)
    return cv


# ================================================================= signs & billboards
def _sign_post(cv, x, y0, y1):
    cv.rect(x, y0, x + 1, y1, GREY_D)
    cv.vline(x, y0, y1, GREY)


@reg("sign_curve_r", scale=2.0, mirror=True)
def sign_curve_r(flip=False):
    cv = Canvas(48, 80)
    _sign_post(cv, 23, 30, 77)
    cv.poly([(24, 2), (44, 22), (24, 42), (4, 22)], GOLD)
    cv.poly([(24, 5), (41, 22), (24, 39), (7, 22)], CHARCOAL)
    cv.poly([(24, 7), (39, 22), (24, 37), (9, 22)], GOLD)
    # arrow bending right
    cv.line([(15, 30), (17, 20), (27, 14)], CHARCOAL, width=3)
    cv.poly([(26, 8), (34, 14), (26, 20)], CHARCOAL)
    cv.outline(OUTLINE)
    return cv


@reg("sign_chevron", scale=2.0, mirror=True)
def sign_chevron():
    cv = Canvas(40, 80)
    _sign_post(cv, 19, 24, 77)
    cv.rect(3, 2, 36, 28, CHARCOAL)
    cv.rect(5, 4, 34, 26, MAGENTA)
    for i, x in enumerate((9, 18, 27)):
        cv.line([(x, 9), (x + 6, 15), (x, 21)], CREAM, width=2)
    cv.outline(OUTLINE)
    return cv


@reg("sign_speed", scale=2.0, mirror=False)
def sign_speed():
    cv = Canvas(40, 80)
    _sign_post(cv, 19, 30, 77)
    cv.circle(20, 18, 16, RED)
    cv.circle(20, 18, 12, CREAM)
    font5x7.draw_text(cv, 12, 14, "80", CHARCOAL, 1)
    cv.outline(OUTLINE)
    return cv


def _billboard(bg, border, lines, accent):
    cv = Canvas(120, 90)
    for x in (26, 92):
        cv.rect(x, 56, x + 3, 87, GREY_D)
        cv.vline(x, 56, 87, GREY)
    cv.rect(4, 6, 115, 58, CHARCOAL)
    cv.rect(6, 8, 113, 56, border)
    cv.rect(8, 10, 111, 54, bg)
    # catwalk lamps
    for x in (20, 60, 100):
        cv.rect(x, 3, x + 3, 5, GREY_L)
    y = 14
    for text, scale, col in lines:
        w = font5x7.text_width(text, scale)
        font5x7.draw_text(cv, 60 - w // 2, y, text, col, scale)
        y += 7 * scale + 4
    cv.hline(12, 107, 51, accent)
    cv.outline(OUTLINE)
    return cv


@reg("bb_apex", scale=2.0, mirror=False)
def bb_apex():
    return _billboard(MIDNIGHT, CYAN, [("APEX", 3, ORANGE), ("'89", 3, CYAN)], MAGENTA)


@reg("bb_cola", scale=2.0, mirror=False)
def bb_cola():
    return _billboard(rgb("#c9252f"), CREAM, [("TURBO", 2, CREAM), ("COLA", 3, CREAM)], CREAM)


@reg("bb_neon", scale=2.0, mirror=False)
def bb_neon():
    return _billboard(NAVY, MAGENTA, [("NEON", 3, MAGENTA), ("CITY", 3, CYAN)], CYAN)


@reg("bb_coast", scale=2.0, mirror=False)
def bb_coast():
    return _billboard(rgb("#ff9448"), CREAM, [("SUNSET", 2, MIDNIGHT), ("COAST", 3, MAGENTA_D)], MAGENTA)


@reg("bb_volt", scale=2.0, mirror=False)
def bb_volt():
    return _billboard(YELLOW, CHARCOAL, [("VOLT", 3, CHARCOAL), ("ENERGY", 2, RED_D)], CHARCOAL)


@reg("bb_arcade", scale=2.0, mirror=False)
def bb_arcade():
    return _billboard(PURPLE, GOLD, [("ARCADE", 2, GOLD), ("OPEN 24H", 2, CYAN)], GOLD)


# ================================================================= buildings
def _windows(cv, x0, y0, x1, y1, seed, lit_cols, lit_prob=0.5, dark=None, ww=3, wh=4, gx=2, gy=3):
    rng = random.Random(seed)
    dark = dark or INDIGO
    y = y0
    while y + wh <= y1:
        x = x0
        while x + ww <= x1:
            if rng.random() < lit_prob:
                col = rng.choice(lit_cols)
            else:
                col = dark
            cv.rect(x, y, x + ww - 1, y + wh - 1, col)
            x += ww + gx
        y += wh + gy


def _tower(w, h, seed, neon, body=NAVY, lit=(GOLD, CYAN, CREAM, MAGENTA), glow_col=CYAN, step=False, rooftop=True):
    cv = Canvas(w + 8, h + 14)
    x0, x1 = 4, w + 3
    cv.rect(x0, 14, x1, h + 13, body)
    cv.vline(x0, 14, h + 13, shade(body, 1.5))
    cv.vline(x1, 14, h + 13, shade(body, 0.6))
    cv.rect(x1 - 5, 14, x1 - 1, h + 13, shade(body, 0.75))
    if step:
        cv.rect(x0 + 8, 6, x1 - 8, 14, body)
        cv.vline(x0 + 8, 6, 14, shade(body, 1.5))
    _windows(cv, x0 + 4, 20, x1 - 4, h + 6, seed, list(lit), 0.55)
    cv.rect(x0, 14, x1, 15, neon)  # roof neon band
    cv.rect(x0, h + 11, x1, h + 12, neon)
    cv.vline(x0 + 1, 16, h + 10, neon)
    if rooftop:
        cv.rect((x0 + x1) // 2 - 1, 0, (x0 + x1) // 2, 13, GREY_D)
        cv.px((x0 + x1) // 2, 0, RED)
        cv.px((x0 + x1) // 2 - 1, 0, RED)
    cv.outline(OUTLINE)
    glow = [((x0 + x1) // 2, 0, 8, RED), (x0 + 1, h // 2, 18, glow_col)]
    return cv, glow


@reg("tower_a", scale=2.4, mirror=False)
def tower_a():
    cv, g = _tower(64, 130, 1, CYAN)
    tower_a.glow = g
    return cv


@reg("tower_b", scale=2.4, mirror=False)
def tower_b():
    cv, g = _tower(84, 100, 2, MAGENTA, body=rgb("#1b1550"), glow_col=MAGENTA, step=True)
    tower_b.glow = g
    return cv


@reg("tower_c", scale=2.4, mirror=False)
def tower_c():
    cv, g = _tower(52, 150, 3, GOLD, body=rgb("#10103a"), glow_col=GOLD)
    tower_c.glow = g
    return cv


@reg("shop", scale=2.2, mirror=True)
def shop():
    cv = Canvas(88, 60)
    cv.rect(4, 14, 83, 56, rgb("#2c2468"))
    cv.vline(4, 14, 56, shade(rgb("#2c2468"), 1.5))
    cv.rect(4, 8, 83, 15, MAGENTA_D)
    cv.hline(4, 83, 8, MAGENTA)
    cv.rect(10, 26, 36, 54, rgb("#0e1a40"))
    cv.rect(11, 27, 35, 53, CYAN_D)
    cv.rect(11, 27, 35, 36, CYAN)
    cv.rect(46, 26, 78, 54, rgb("#0e1a40"))
    cv.rect(47, 27, 77, 53, rgb("#7a2a8a"))
    cv.rect(47, 27, 77, 36, MAGENTA)
    cv.rect(38, 32, 44, 56, CHARCOAL)
    font5x7.draw_text(cv, 26, 1 + 7, "", WHITE, 1)
    font5x7.draw_text(cv, 30, 9, "OPEN", CREAM, 1)
    cv.outline(OUTLINE)
    shop.glow = [(23, 30, 16, CYAN), (62, 30, 16, MAGENTA)]
    return cv


@reg("hotel", scale=2.4, mirror=False)
def hotel():
    cv = Canvas(96, 132)
    body = rgb("#241c5c")
    cv.rect(4, 22, 91, 128, body)
    cv.vline(4, 22, 128, shade(body, 1.5))
    cv.rect(80, 22, 91, 128, shade(body, 0.7))
    _windows(cv, 10, 40, 76, 120, 9, [GOLD, CREAM, CYAN], 0.45, ww=4, wh=5, gx=3, gy=4)
    cv.rect(4, 22, 91, 24, ORANGE)
    cv.rect(18, 4, 78, 22, CHARCOAL)
    cv.rect(20, 6, 76, 20, MAGENTA_D)
    font5x7.draw_text(cv, 24, 9, "HOTEL", PINK, 2)
    cv.outline(OUTLINE)
    hotel.glow = [(48, 14, 30, MAGENTA)]
    return cv


@reg("neon_sign", scale=2.0, mirror=True)
def neon_sign():
    cv = Canvas(64, 96)
    cv.rect(30, 30, 33, 92, GREY_D)
    cv.rect(6, 6, 57, 34, CHARCOAL)
    cv.rect(8, 8, 55, 32, NAVY)
    font5x7.draw_text(cv, 12, 12, "BAR", MAGENTA, 3)
    cv.rect(8, 8, 55, 9, CYAN)
    cv.rect(8, 31, 55, 32, CYAN)
    cv.outline(OUTLINE)
    neon_sign.glow = [(32, 20, 22, MAGENTA)]
    return cv


@reg("cottage_a", scale=2.2, mirror=True)
def cottage_a():
    cv = Canvas(88, 72)
    cv.rect(8, 30, 79, 66, CREAM)
    cv.vline(8, 30, 66, WHITE)
    cv.rect(66, 30, 79, 66, CREAM_D)
    cv.poly([(2, 34), (44, 6), (85, 34)], CLAY)
    cv.poly([(44, 6), (85, 34), (70, 34), (44, 14)], CLAY_D)
    for y in range(12, 34, 4):
        inset = int((y - 6) * 1.5)
        cv.hline(44 - inset + 4, 44 + inset - 4, y, shade(CLAY, 0.82))
    cv.rect(62, 12, 68, 24, BROWN_L)
    cv.rect(61, 10, 69, 12, BROWN_D)
    cv.rect(36, 42, 50, 66, BROWN)
    cv.rect(37, 43, 49, 65, WOOD)
    cv.px(47, 55, GOLD)
    for x in (16, 58):
        cv.rect(x, 40, x + 9, 52, BROWN_D)
        cv.rect(x + 1, 41, x + 8, 51, CYAN_D)
        cv.vline(x + 4, 41, 51, BROWN_D)
        cv.hline(x + 1, x + 8, 46, BROWN_D)
    cv.rect(14, 53, 27, 55, GREEN_D)
    cv.outline(OUTLINE)
    return cv


@reg("cottage_b", scale=2.2, mirror=True)
def cottage_b():
    cv = Canvas(72, 76)
    cv.rect(6, 34, 65, 70, rgb("#f3e2b8"))
    cv.vline(6, 34, 70, CREAM)
    cv.poly([(2, 38), (36, 6), (69, 38)], rgb("#8a3a2a"))
    cv.poly([(36, 6), (69, 38), (56, 38), (36, 14)], rgb("#5d2820"))
    cv.rect(28, 46, 43, 70, BROWN)
    cv.rect(29, 47, 42, 69, WOOD)
    for x in (12, 50):
        cv.rect(x, 44, x + 8, 56, BROWN_D)
        cv.rect(x + 1, 45, x + 7, 55, CYAN_D)
    cv.rect(31, 24, 40, 33, BROWN_D)
    cv.rect(32, 25, 39, 32, GOLD)
    cv.outline(OUTLINE)
    return cv


@reg("barn", scale=2.2, mirror=True)
def barn():
    cv = Canvas(104, 84)
    cv.rect(8, 30, 95, 78, rgb("#c4482b"))
    cv.vline(8, 30, 78, rgb("#e0623c"))
    cv.rect(82, 30, 95, 78, rgb("#9a3322"))
    cv.poly([(4, 34), (30, 8), (73, 8), (99, 34)], rgb("#7a2a26"))
    cv.poly([(30, 8), (73, 8), (99, 34), (86, 34), (66, 14)], rgb("#5a1d1d"))
    cv.rect(34, 44, 68, 78, CREAM)
    cv.rect(36, 46, 66, 76, rgb("#c4482b"))
    cv.line([(36, 46), (66, 76)], CREAM, width=2)
    cv.line([(36, 76), (66, 46)], CREAM, width=2)
    cv.rect(36, 46, 66, 47, CREAM)
    cv.rect(46, 20, 56, 28, CREAM)
    cv.outline(OUTLINE)
    return cv


def _windmill(angle):
    cv = Canvas(96, 120)
    cv.poly([(34, 112), (62, 112), (56, 38), (40, 38)], CREAM)
    cv.poly([(50, 112), (62, 112), (56, 38), (48, 38)], CREAM_D)
    cv.poly([(32, 40), (48, 22), (64, 40)], CLAY)
    cv.rect(44, 72, 52, 112, BROWN)
    cv.rect(42, 54, 54, 62, CYAN_D)
    cx, cy = 48, 36
    for k in range(4):
        a = angle + k * math.pi / 2
        ex, ey = cx + math.cos(a) * 40, cy + math.sin(a) * 40
        cv.line([(cx, cy), (ex, ey)], BROWN_D, width=2)
        # sail
        nx, ny = -math.sin(a), math.cos(a)
        p1 = (cx + math.cos(a) * 12 + nx * 2, cy + math.sin(a) * 12 + ny * 2)
        p2 = (ex + nx * 2, ey + ny * 2)
        p3 = (ex + nx * 9, ey + ny * 9)
        p4 = (cx + math.cos(a) * 12 + nx * 9, cy + math.sin(a) * 12 + ny * 9)
        cv.poly([p1, p2, p3, p4], CREAM)
    cv.circle(cx, cy, 4, BROWN_D)
    cv.circle(cx, cy, 2, GOLD)
    cv.outline(OUTLINE)
    return cv


@reg("windmill_0", scale=2.4, mirror=False)
def windmill_0():
    return _windmill(0.2)


@reg("windmill_1", scale=2.4, mirror=False)
def windmill_1():
    return _windmill(0.2 + math.pi / 8)


@reg("windmill_2", scale=2.4, mirror=False)
def windmill_2():
    return _windmill(0.2 + math.pi / 4)


@reg("chalet", scale=2.2, mirror=True)
def chalet():
    cv = Canvas(96, 80)
    cv.rect(10, 34, 85, 74, rgb("#a8683a"))
    for y in range(36, 74, 5):
        cv.hline(10, 85, y, rgb("#8a4f2c"))
    cv.vline(10, 34, 74, rgb("#c68450"))
    cv.poly([(4, 38), (48, 8), (91, 38)], rgb("#5a3320"))
    cv.poly([(4, 38), (48, 8), (91, 38), (86, 36), (48, 12), (9, 36)], SNOW)
    cv.rect(40, 46, 56, 74, BROWN_D)
    cv.rect(18, 44, 32, 58, BROWN_D)
    cv.rect(19, 45, 31, 57, GOLD)
    cv.rect(64, 44, 78, 58, BROWN_D)
    cv.rect(65, 45, 77, 57, GOLD)
    cv.rect(66, 18, 74, 30, GREY_D)
    cv.outline(OUTLINE)
    chalet.glow = [(25, 51, 12, ORANGE_L), (71, 51, 12, ORANGE_L)]
    return cv


@reg("tower_radio", scale=2.4, mirror=False)
def tower_radio():
    cv = Canvas(56, 160)
    cv.line([(10, 156), (27, 6)], GREY_D, width=2)
    cv.line([(44, 156), (28, 6)], GREY_D, width=2)
    for y in range(20, 156, 14):
        f = (y - 6) / 150.0
        xl, xr = 27 - 17 * f, 28 + 16 * f
        cv.line([(xl, y), (xr, y + 7)], GREY, width=1)
        cv.line([(xr, y), (xl, y + 7)], GREY, width=1)
        cv.hline(xl, xr, y, GREY)
    cv.circle(27, 5, 2, RED)
    cv.circle(27, 70, 2, RED)
    cv.outline(OUTLINE)
    tower_radio.glow = [(27, 5, 14, RED), (27, 70, 10, RED)]
    return cv


@reg("arch_palm_sign", scale=2.0, mirror=False)
def arch_palm_sign():
    cv = Canvas(64, 64)
    cv.rect(28, 20, 35, 60, GREY_D)
    cv.rect(8, 6, 55, 24, CHARCOAL)
    cv.rect(10, 8, 53, 22, ORANGE)
    font5x7.draw_text(cv, 14, 11, "EXIT", MIDNIGHT, 2)
    cv.outline(OUTLINE)
    return cv


# ================================================================= build
def build_all():
    out = []
    for name, (fn, meta) in REG.items():
        cv = fn()
        glow = getattr(fn, "glow", None) or meta.get("glow") or []
        im, _ = cv.crop_to_content(pad=0)
        bb = cv.bbox()
        # glow positions are in canvas coords; shift to cropped coords
        l, t = (bb[0], bb[1]) if bb else (0, 0)
        glow = [(gx - l, gy - t, r, c) for gx, gy, r, c in glow]
        out.append((name, im, dict(meta, glow=glow)))
        if meta.get("mirror"):
            w = im.width
            out.append((name + "_f", im.transpose(Image.FLIP_LEFT_RIGHT), dict(meta, glow=[(w - 1 - gx, gy, r, c) for gx, gy, r, c in glow], mirror=False)))
    return out


if __name__ == "__main__":
    items = build_all()
    # contact sheet
    pad = 6
    maxw = 1500
    x = y = pad
    rowh = 0
    placed = []
    for name, im, meta in items:
        if name.endswith("_f"):
            continue
        if x + im.width + pad > maxw:
            x = pad
            y += rowh + pad
            rowh = 0
        placed.append((im, x, y))
        x += im.width + pad
        rowh = max(rowh, im.height)
    sheet = Image.new("RGBA", (maxw, y + rowh + pad), (34, 30, 80, 255))
    for im, px_, py_ in placed:
        sheet.alpha_composite(im, (px_, py_))
    sheet.save("/home/claude/retro-car-race/docs/_scenery_preview.png")
    print(len(items), "sprites", sheet.size)
