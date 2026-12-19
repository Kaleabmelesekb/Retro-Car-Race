"""Horizontally tileable parallax layers (640 px wide) for each environment: far / near / clouds."""
import math
import random
import numpy as np
from PIL import Image
from lib.canvas import Canvas
from lib.pal import *

W = 640


def pnoise(seed, octaves, w=W):
    rng = np.random.RandomState(seed)
    x = np.arange(w)
    out = np.zeros(w)
    for f, a in octaves:
        out += a * np.sin(2 * np.pi * f * x / w + rng.rand() * 2 * np.pi)
    out -= out.min()
    out /= max(1e-6, out.max())
    return out


def fill_profile(cv, tops, bottom, base, light=None, dark=None, edge=None):
    n = cv.w
    for x in range(n):
        y0 = int(tops[x])
        slope = int(tops[(x + 5) % n]) - int(tops[(x - 5) % n])
        col = base
        if light is not None and slope > 4:
            col = light
        elif dark is not None and slope < -4:
            col = dark
        cv.vline(x, y0, bottom, col)
        if edge is not None:
            cv.px(x, y0, edge)


def horizon_fade(cv, col, rows=3):
    """Soften the base of a layer into haze colour: banded (no smooth gradient)."""
    for i in range(rows):
        a = int(150 * (1 - i / rows))
        y = cv.h - 1 - i
        for x in range(cv.w):
            p = cv.im.getpixel((x, y))
            if p[3] > 0:
                cv.px(x, y, tuple(int(p[k] + (col[k] - p[k]) * a / 255) for k in range(3)) + (255,))


# ------------------------------------------------------------------ COAST
def coast_far():
    cv = Canvas(W, 56)
    n = pnoise(1, [(2, 1.0), (3, 0.6)])
    tops = np.full(W, 55.0)
    # a few distant islands (gaussian bumps)
    for cx, wd, ht in ((90, 70, 26), (250, 46, 16), (420, 90, 34), (560, 40, 14)):
        for x in range(W):
            d = min(abs(x - cx), W - abs(x - cx))
            tops[x] = min(tops[x], 55 - ht * math.exp(-(d / wd) ** 2 * 2.2) * (0.85 + 0.15 * n[x]))
    fill_profile(cv, tops, 55, rgb("#6a2a8f"), light=rgb("#8a3aa8"), dark=rgb("#4b1c70"), edge=rgb("#ff7bbd"))
    # sea band under islands (hazy magenta)
    cv.rect(0, 50, W - 1, 55, rgb("#7a2a9a"))
    for x in range(0, W, 6):
        cv.hline(x, x + 2, 52, rgb("#ff9ac8"))
    return cv


def coast_near():
    cv = Canvas(W, 44)
    n = pnoise(2, [(3, 1.0), (7, 0.5)])
    tops = 36 - n * 14
    fill_profile(cv, tops, 43, rgb("#0f6e4a"), light=rgb("#18a868"), dark=rgb("#0a4a36"))
    rng = random.Random(4)
    for _ in range(16):
        x = rng.randint(0, W - 1)
        y = int(tops[x])
        h = rng.randint(10, 18)
        cv.line([(x, y), (x + rng.randint(-2, 2), y - h)], rgb("#0a3a2a"), width=1)
        for dx, dy in ((-4, 1), (-3, -1), (3, -1), (4, 1), (0, -2)):
            cv.px(x + dx, y - h + dy, rgb("#0f8f52"))
            cv.px(x + dx * 2 // 1, y - h + dy + 1, rgb("#0a5f3c"))
    return cv


def coast_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(9)
    for _ in range(14):
        cx, cy = rng.randint(0, W - 1), rng.randint(6, 46)
        wd, ht = rng.randint(40, 110), rng.randint(3, 6)
        for off in (-W, 0, W):
            cv.ellipse(cx + off - wd // 2, cy, cx + off + wd // 2, cy + ht, rgb("#ff8f6e"))
            cv.ellipse(cx + off - wd // 2 + 6, cy, cx + off + wd // 2 - 6, cy + ht // 2, rgb("#ffc590"))
            cv.hline(cx + off - wd // 3, cx + off + wd // 3, cy + ht - 1, rgb("#c4457a"))
    return cv


# ------------------------------------------------------------------ ALPINE
def alpine_far():
    cv = Canvas(W, 96)
    n = pnoise(5, [(3, 1.0), (7, 0.6), (13, 0.35), (29, 0.12)])
    ridge = 1.0 - np.abs(n * 2 - 1)  # sharper peaks
    tops = 95 - (ridge ** 1.2) * 84
    base = rgb("#5d6a9a")
    for x in range(W):
        y0 = int(tops[x])
        nxt, prv = int(tops[(x + 1) % W]), int(tops[(x - 1) % W])
        lit = nxt - prv > 0  # left-facing slope lit by sunset
        cv.vline(x, y0, 95, rgb("#c27a9a") if lit else rgb("#434c78"))
        # snow cap
        cap = y0 + max(2, int((95 - y0) * 0.28))
        cv.vline(x, y0, min(cap, 95), rgb("#ffe6ee") if lit else rgb("#cfd8f0"))
        # snow ragged edge
        if (x * 7 + y0) % 5 == 0:
            cv.px(x, min(cap + 1, 95), rgb("#cfd8f0"))
        cv.px(x, y0, WHITE)
    horizon_fade(cv, rgb("#8a6aa8"), 6)
    return cv


def alpine_near():
    cv = Canvas(W, 52)
    rng = random.Random(6)
    cv.rect(0, 44, W - 1, 51, rgb("#0a4a36"))
    xs = sorted(rng.randint(0, W - 1) for _ in range(120))
    for x in xs:
        h = rng.randint(14, 34)
        hw = h // 3 + 1
        col = rng.choice([rgb("#0a5f3c"), rgb("#0f7a4a"), rgb("#0a4a36")])
        for off in (-W, 0, W):
            cv.poly([(x + off, 50 - h), (x + off + hw, 50), (x + off - hw, 50)], col)
            cv.poly([(x + off, 50 - h), (x + off - hw, 50), (x + off - 1, 50)], shade(col, 1.25))
    horizon_fade(cv, rgb("#6a4a98"), 4)
    return cv


def alpine_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(13)
    for _ in range(9):
        cx, cy = rng.randint(0, W - 1), rng.randint(8, 44)
        wd, ht = rng.randint(50, 120), rng.randint(4, 7)
        for off in (-W, 0, W):
            cv.ellipse(cx + off - wd // 2, cy, cx + off + wd // 2, cy + ht, rgb("#f0d8ea"))
            cv.ellipse(cx + off - wd // 3, cy - 2, cx + off + wd // 4, cy + ht - 2, WHITE)
            cv.hline(cx + off - wd // 3, cx + off + wd // 3, cy + ht, rgb("#a58ac8"))
    return cv


# ------------------------------------------------------------------ NEON DISTRICT
def _skyline(cv, seed, body, lit, hmin, hmax, wmin, wmax, neon=None, density=0.5, antenna=True):
    rng = random.Random(seed)
    x = 0
    while x < W:
        bw = rng.randint(wmin, wmax)
        bh = rng.randint(hmin, hmax)
        top = cv.h - 1 - bh
        for off in (0, -W):
            xx = x + off
            cv.rect(xx, top, xx + bw - 1, cv.h - 1, body)
            cv.vline(xx, top, cv.h - 1, shade(body, 1.4))
            if neon is not None and rng.random() < 0.5:
                cv.hline(xx, xx + bw - 1, top, neon)
            wy = top + 3
            while wy < cv.h - 4:
                wx = xx + 2
                while wx < xx + bw - 3:
                    if rng.random() < density:
                        cv.px(wx, wy, rng.choice(lit))
                    wx += 3
                wy += 4
            if antenna and rng.random() < 0.25:
                cv.vline(xx + bw // 2, top - 8, top - 1, GREY_D)
                cv.px(xx + bw // 2, top - 9, RED)
        x += bw + rng.randint(0, 2)


def neon_far():
    cv = Canvas(W, 100)
    _skyline(cv, 21, rgb("#1a1650"), [CYAN, MAGENTA, GOLD, CREAM], 34, 94, 12, 30, neon=CYAN, density=0.38)
    horizon_fade(cv, rgb("#6a2a9a"), 8)
    return cv


def neon_near():
    cv = Canvas(W, 56)
    _skyline(cv, 22, rgb("#0f0e34"), [MAGENTA, CYAN, ORANGE_L], 18, 50, 16, 36, neon=MAGENTA, density=0.42, antenna=False)
    return cv


def neon_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(17)
    for _ in range(8):
        cx, cy = rng.randint(0, W - 1), rng.randint(6, 46)
        wd = rng.randint(60, 140)
        for off in (-W, 0, W):
            cv.ellipse(cx + off - wd // 2, cy, cx + off + wd // 2, cy + 4, rgb("#3a2480"))
            cv.hline(cx + off - wd // 3, cx + off + wd // 3, cy + 4, MAGENTA_D)
    return cv


# ------------------------------------------------------------------ DESERT
def desert_far():
    cv = Canvas(W, 80)
    rng = random.Random(31)
    base = rgb("#b04a38")
    for cx in range(40, W, 140):
        cx += rng.randint(-20, 20)
        bw, bh = rng.randint(50, 90), rng.randint(26, 58)
        for off in (-W, 0, W):
            x0 = cx + off - bw // 2
            cv.poly([(x0 + 6, 79 - bh), (x0 + bw - 6, 79 - bh), (x0 + bw + 8, 79), (x0 - 8, 79)], base)
            cv.poly([(x0 + bw * 2 // 3, 79 - bh), (x0 + bw - 6, 79 - bh), (x0 + bw + 8, 79), (x0 + bw * 2 // 3 + 8, 79)], rgb("#8a3a30"))
            cv.hline(x0 + 6, x0 + bw - 6, 79 - bh, rgb("#e0825a"))
            for yy in range(79 - bh + 8, 79, 9):
                cv.hline(x0 - 6, x0 + bw + 6, yy, rgb("#963f34"))
    cv.rect(0, 76, W - 1, 79, rgb("#c4623e"))
    horizon_fade(cv, rgb("#f0a070"), 6)
    return cv


def desert_near():
    cv = Canvas(W, 40)
    n = pnoise(41, [(2, 1.0), (5, 0.4)])
    tops = 30 - n * 16
    fill_profile(cv, tops, 39, rgb("#e3a85a"), light=rgb("#f6cd85"), dark=rgb("#c07f3c"), edge=rgb("#ffe0a0"))
    return cv


def desert_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(43)
    for _ in range(6):
        cx, cy = rng.randint(0, W - 1), rng.randint(8, 40)
        wd = rng.randint(80, 160)
        for off in (-W, 0, W):
            cv.ellipse(cx + off - wd // 2, cy, cx + off + wd // 2, cy + 3, rgb("#ffc890"))
            cv.hline(cx + off - wd // 3, cx + off + wd // 3, cy + 1, rgb("#ffe6c0"))
    return cv


# ------------------------------------------------------------------ COUNTRYSIDE
def country_far():
    cv = Canvas(W, 72)
    n = pnoise(51, [(2, 1.0), (4, 0.7), (9, 0.2)])
    tops = 70 - n * 34
    fill_profile(cv, tops, 71, rgb("#4aa99a"), light=rgb("#6ac6aa"), dark=rgb("#378a86"), edge=rgb("#9ae6c0"))
    # tiny distant windmill & steeple
    for cx in (140, 400):
        y = int(tops[cx])
        cv.rect(cx - 1, y - 8, cx + 1, y, rgb("#d0e8e0"))
        cv.line([(cx, y - 8), (cx - 5, y - 13)], rgb("#d0e8e0"))
        cv.line([(cx, y - 8), (cx + 5, y - 3)], rgb("#d0e8e0"))
    cv.poly([(300, int(tops[300]) - 12), (303, int(tops[300])), (297, int(tops[300]))], rgb("#e8f2ee"))
    horizon_fade(cv, rgb("#bfe8e0"), 6)
    return cv


def country_near():
    cv = Canvas(W, 48)
    n = pnoise(52, [(3, 1.0), (6, 0.5), (14, 0.15)])
    tops = 36 - n * 18
    fill_profile(cv, tops, 47, rgb("#1fa85c"), light=rgb("#38c872"), dark=rgb("#15884a"), edge=rgb("#7de35b"))
    rng = random.Random(53)
    for _ in range(46):  # tree row dots
        x = rng.randint(0, W - 1)
        y = int(tops[x])
        r = rng.randint(2, 4)
        cv.circle(x, y - r + 1, r, rgb("#0f7a40"))
        cv.px(x - 1, y - r, rgb("#35c070"))
    # field stripes
    for x in range(0, W, 8):
        y = int(tops[x]) + 6
        cv.hline(x, x + 4, y, rgb("#e0c040"))
    return cv


def country_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(57)
    for _ in range(9):
        cx, cy = rng.randint(0, W - 1), rng.randint(6, 42)
        for off in (-W, 0, W):
            for k in range(rng.randint(3, 5)):
                r = rng.randint(5, 10)
                cv.circle(cx + off + k * 9, cy + rng.randint(-2, 2), r, WHITE)
            cv.hline(cx + off - 4, cx + off + 40, cy + 8, rgb("#bcd8f0"))
    return cv


# ------------------------------------------------------------------ MIDNIGHT EXPRESS
def midnight_far():
    cv = Canvas(W, 64)
    n = pnoise(61, [(2, 1.0), (5, 0.5), (11, 0.2)])
    tops = 60 - n * 18
    fill_profile(cv, tops, 63, rgb("#0d0c30"), edge=rgb("#2a2470"))
    rng = random.Random(62)
    # distant city: clustered tiny lights along the ridge
    for cx in (70, 190, 330, 480, 590):
        for _ in range(90):
            x = (cx + int(rng.gauss(0, 30))) % W
            y = int(tops[x]) + rng.randint(-8, 4)
            cv.px(x, y, rng.choice([CYAN, GOLD, CREAM, MAGENTA, CYAN_L]))
    for cx in (120, 360, 520):
        y = int(tops[cx])
        cv.vline(cx, y - 18, y, rgb("#1c1860"))
        cv.px(cx, y - 19, RED)
    return cv


def midnight_near():
    cv = Canvas(W, 40)
    n = pnoise(63, [(4, 1.0), (9, 0.5), (21, 0.2)])
    tops = 30 - n * 16
    fill_profile(cv, tops, 39, rgb("#07071c"), edge=rgb("#1a1660"))
    return cv


def midnight_clouds():
    cv = Canvas(W, 56)
    rng = random.Random(67)
    for _ in range(7):
        cx, cy = rng.randint(0, W - 1), rng.randint(6, 44)
        wd = rng.randint(80, 180)
        for off in (-W, 0, W):
            cv.ellipse(cx + off - wd // 2, cy, cx + off + wd // 2, cy + 4, rgb("#1a1456"))
            cv.hline(cx + off - wd // 3, cx + off + wd // 3, cy, rgb("#6a2a9a"))
    return cv


THEMES = {
    "coast": (coast_far, coast_near, coast_clouds),
    "alpine": (alpine_far, alpine_near, alpine_clouds),
    "neon": (neon_far, neon_near, neon_clouds),
    "desert": (desert_far, desert_near, desert_clouds),
    "country": (country_far, country_near, country_clouds),
    "midnight": (midnight_far, midnight_near, midnight_clouds),
}


def build_all():
    out = {}
    for tid, fns in THEMES.items():
        for layer, fn in zip(("far", "near", "clouds"), fns):
            out[f"bg_{tid}_{layer}"] = fn().im
    return out


if __name__ == "__main__":
    allbg = build_all()
    # preview: stack each theme's layers over a flat sky colour
    sky = {"coast": "#2a1060", "alpine": "#4a5fb0", "neon": "#14123d", "desert": "#e87a50", "country": "#5ab0f0", "midnight": "#0b0b2b"}
    rows = []
    for tid in THEMES:
        im = Image.new("RGBA", (W, 130), rgb(sky[tid]))
        im.alpha_composite(allbg[f"bg_{tid}_clouds"], (0, 20))
        far, near = allbg[f"bg_{tid}_far"], allbg[f"bg_{tid}_near"]
        im.alpha_composite(far, (0, 130 - far.height - 6))
        im.alpha_composite(near, (0, 130 - near.height))
        rows.append(im)
    sheet = Image.new("RGBA", (W, 130 * len(rows)))
    for i, r in enumerate(rows):
        sheet.paste(r, (0, i * 130))
    sheet.save("/home/claude/retro-car-race/docs/_bg_preview.png")
    print("ok")
