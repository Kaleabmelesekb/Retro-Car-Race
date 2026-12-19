"""APEX '89 master palette. Every generated sprite and every in-game colour comes from here."""


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c0, c1, t):
    return tuple(int(round(c0[i] + (c1[i] - c0[i]) * t)) for i in range(4))


def shade(c, f):
    """f<1 darkens, f>1 lightens (towards white)."""
    if f <= 1:
        return (int(c[0] * f), int(c[1] * f), int(c[2] * f), c[3])
    t = f - 1.0
    return (int(c[0] + (255 - c[0]) * t), int(c[1] + (255 - c[1]) * t), int(c[2] + (255 - c[2]) * t), c[3])


CLEAR = (0, 0, 0, 0)

# midnight family
MIDNIGHT = rgb("#0b0b2b")
NAVY = rgb("#14123d")
INDIGO = rgb("#232067")
DUSK = rgb("#3b2a86")
PURPLE = rgb("#5b1a7a")
# sunset family
ORANGE = rgb("#ff7a29")
ORANGE_D = rgb("#d94f1c")
ORANGE_L = rgb("#ffb347")
GOLD = rgb("#ffd166")
# neon
MAGENTA = rgb("#ff2d95")
MAGENTA_D = rgb("#a3126a")
PINK = rgb("#ff7bbd")
CYAN = rgb("#25e8ff")
CYAN_D = rgb("#138fb0")
CYAN_L = rgb("#a8f6ff")
# neutrals
CREAM = rgb("#fff3d6")
CREAM_D = rgb("#d9c9a3")
WHITE = rgb("#ffffff")
ASPHALT = rgb("#2b2b36")
ASPHALT_L = rgb("#3a3a48")
CHARCOAL = rgb("#1c1c26")
GREY = rgb("#6d7391")
GREY_D = rgb("#4a4f6e")
GREY_L = rgb("#9aa1c4")
SNOW = rgb("#eaf6ff")
# greens
GREEN = rgb("#20c26a")
GREEN_D = rgb("#0f8f52")
GREEN_DD = rgb("#0a5f3c")
LIME = rgb("#7de35b")
# earth
BROWN = rgb("#7a4a2a")
BROWN_D = rgb("#5a3320")
BROWN_L = rgb("#9b6a3c")
SAND = rgb("#f2c279")
SAND_D = rgb("#d99a4a")
CLAY = rgb("#c4572b")
CLAY_D = rgb("#8f3a22")
WOOD = rgb("#b57842")
RED = rgb("#ff3b3b")
RED_D = rgb("#b01e2e")
YELLOW = rgb("#ffe14d")
OUTLINE = rgb("#0b0b2b")
