"""Tiny pixel-art canvas. No anti-aliasing anywhere: everything lands on the pixel grid."""
from PIL import Image, ImageDraw
from .pal import CLEAR, OUTLINE


class Canvas:
    def __init__(self, w, h, bg=CLEAR):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), bg)
        self.d = ImageDraw.Draw(self.im)

    # --- primitives (all inclusive of end pixels) ---
    def px(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((x, y), c)

    def rect(self, x0, y0, x1, y1, c):
        if x1 < x0 or y1 < y0:
            return
        self.d.rectangle([int(x0), int(y0), int(x1), int(y1)], fill=c)

    def ellipse(self, x0, y0, x1, y1, c):
        self.d.ellipse([int(x0), int(y0), int(x1), int(y1)], fill=c)

    def circle(self, cx, cy, r, c):
        self.d.ellipse([int(cx - r), int(cy - r), int(cx + r), int(cy + r)], fill=c)

    def poly(self, pts, c):
        self.d.polygon([(int(x), int(y)) for x, y in pts], fill=c)

    def line(self, pts, c, width=1):
        self.d.line([(int(x), int(y)) for x, y in pts], fill=c, width=width)

    def hline(self, x0, x1, y, c):
        self.rect(x0, y, x1, y, c)

    def vline(self, x, y0, y1, c):
        self.rect(x, y0, x, y1, c)

    def paste(self, other, x, y):
        self.im.alpha_composite(other.im if isinstance(other, Canvas) else other, (int(x), int(y)))

    # --- post passes ---
    def outline(self, c=OUTLINE, diagonal=False):
        """Add a 1px outline around every opaque pixel (outside only)."""
        src = self.im.copy()
        sp = src.load()
        dp = self.im.load()
        for y in range(self.h):
            for x in range(self.w):
                if sp[x, y][3] != 0:
                    continue
                hit = False
                nb = [(1, 0), (-1, 0), (0, 1), (0, -1)]
                if diagonal:
                    nb += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
                for dx, dy in nb:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and sp[nx, ny][3] > 128:
                        hit = True
                        break
                if hit:
                    dp[x, y] = c

    def bbox(self):
        return self.im.getbbox()

    def crop_to_content(self, pad=0):
        bb = self.im.getbbox()
        if bb is None:
            return self.im.copy(), (0, 0)
        l, t, r, b = bb
        l, t, r, b = max(0, l - pad), max(0, t - pad), min(self.w, r + pad), min(self.h, b + pad)
        return self.im.crop((l, t, r, b)), (l, t)

    def mirrored(self):
        return self.im.transpose(Image.FLIP_LEFT_RIGHT)
