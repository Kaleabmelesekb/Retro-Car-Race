"""Logo, app icon and font atlas."""
from PIL import Image
from lib.canvas import Canvas
from lib.pal import *
from lib import font5x7


def make_logo():
    text = "APEX '89"
    scale = 8
    w = font5x7.text_width(text, scale, 1)
    h = 7 * scale
    pad = 12
    cv = Canvas(w + pad * 2 + 40, h + pad * 2)
    # sunset gradient fill by row bands
    bands = [GOLD, GOLD, ORANGE_L, ORANGE, ORANGE, MAGENTA, MAGENTA, MAGENTA_D]
    tmp = Canvas(cv.w, cv.h)
    font5x7.draw_text(tmp, pad, pad, text, WHITE, scale)
    px = tmp.im.load()
    for y in range(cv.h):
        by = (y - pad) / float(h)
        idx = max(0, min(len(bands) - 1, int(by * len(bands))))
        for x in range(cv.w):
            if px[x, y][3] > 0:
                px[x, y] = bands[idx]
    # speed slits through the lower half (classic arcade logo cut)
    for y in range(pad + h // 2 + 2, pad + h, 5):
        for x in range(cv.w):
            if px[x, y][3] > 0:
                px[x, y] = CLEAR
    # italic shear
    out = Canvas(cv.w, cv.h)
    for y in range(cv.h):
        sh = int((cv.h - y) * 0.28)
        out.im.alpha_composite(tmp.im.crop((0, y, cv.w, y + 1)), (sh, y))
    # cyan outline (2px) then midnight drop shadow
    out.outline(CYAN, diagonal=True)
    out.outline(CYAN_D, diagonal=True)
    shadow = Canvas(cv.w + 6, cv.h + 6)
    sm = out.im.copy()
    px2 = sm.load()
    for y in range(sm.height):
        for x in range(sm.width):
            if px2[x, y][3] > 0:
                px2[x, y] = MIDNIGHT
    shadow.im.alpha_composite(sm, (4, 4))
    shadow.im.alpha_composite(out.im, (0, 0))
    im, _ = shadow.crop_to_content()
    return im


def make_icon(size=128):
    s = 64
    cv = Canvas(s, s, MIDNIGHT)
    # sky bands
    cols = [rgb("#14123d"), rgb("#2a1670"), rgb("#5b1a7a"), rgb("#a3126a"), rgb("#e8431f"), rgb("#ff7a29")]
    for i, c in enumerate(cols):
        cv.rect(0, i * 6, s - 1, i * 6 + 5, c)
    # sun with slits
    cv.circle(32, 30, 17, GOLD)
    cv.circle(32, 30, 17, GOLD)
    for y in range(30, 48, 3):
        cv.rect(10, y, 54, y, cols[min(5, y // 6)])
    cv.rect(0, 38, s - 1, s - 1, rgb("#0a5f3c"))
    cv.rect(0, 38, s - 1, 39, GREEN)
    # road in perspective
    cv.poly([(30, 38), (34, 38), (62, 63), (2, 63)], ASPHALT)
    cv.poly([(30, 38), (31, 38), (14, 63), (2, 63)], CREAM)
    cv.poly([(33, 38), (34, 38), (62, 63), (50, 63)], CREAM)
    for y0 in range(42, 63, 7):
        cv.rect(31, y0, 32, y0 + 2 + (y0 - 42) // 6, CREAM)
    # car
    cv.rect(24, 50, 39, 58, MAGENTA)
    cv.rect(27, 46, 36, 50, MAGENTA_D)
    cv.rect(28, 47, 35, 49, rgb("#1a1a52"))
    cv.rect(25, 53, 28, 54, RED)
    cv.rect(35, 53, 38, 54, RED)
    cv.rect(23, 57, 27, 60, CHARCOAL)
    cv.rect(36, 57, 40, 60, CHARCOAL)
    cv.outline(OUTLINE)
    return cv.im.resize((size, size), Image.NEAREST)
