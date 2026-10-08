"""Draws the SNAKE//SHIFT app icon (cute mascot on a neon-purple background).

    python tools/make_icon.py

Writes assets/icon/*.png: the full icon, the Android adaptive foreground / background / monochrome layers and
the project icon. Everything is drawn 4x oversized and scaled down so edges stay smooth.
"""
import math
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icon")
SS = 4  # supersampling

CYAN = (85, 230, 255)
CYAN_DARK = (40, 150, 230)
CYAN_MID = (64, 196, 248)
PINK = (255, 143, 184)
HOT_PINK = (255, 122, 217)
GOLD = (255, 214, 90)
INK = (22, 14, 52)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def blank(size):
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


class Canvas:
    """Draws in a 1000x1000 design space onto an RGBA image."""

    def __init__(self, size, scale=1.0, center=(500, 520)):
        self.size = size
        self.k = size / 1000.0 * scale
        self.ox = size / 2 - center[0] * self.k
        self.oy = size / 2 - center[1] * self.k
        self.img = blank(size)

    def p(self, x, y):
        return (self.ox + x * self.k, self.oy + y * self.k)

    def box(self, cx, cy, rx, ry):
        a = self.p(cx - rx, cy - ry)
        b = self.p(cx + rx, cy + ry)
        return [a[0], a[1], b[0], b[1]]

    def layer(self):
        return blank(self.size), None

    def ellipse(self, cx, cy, rx, ry, color, alpha=255, blur=0.0):
        layer = blank(self.size)
        ImageDraw.Draw(layer).ellipse(self.box(cx, cy, rx, ry), fill=color + (alpha,))
        if blur > 0:
            layer = layer.filter(ImageFilter.GaussianBlur(blur * self.k))
        self.img = Image.alpha_composite(self.img, layer)

    def circle(self, cx, cy, r, color, alpha=255, blur=0.0):
        self.ellipse(cx, cy, r, r, color, alpha, blur)

    def arc(self, cx, cy, rx, ry, start, end, color, width, alpha=255):
        layer = blank(self.size)
        ImageDraw.Draw(layer).arc(self.box(cx, cy, rx, ry), start, end, fill=color + (alpha,), width=max(1, int(width * self.k)))
        self.img = Image.alpha_composite(self.img, layer)

    def star(self, cx, cy, r, color, alpha=255, glow=True):
        pts = []
        for i in range(8):
            ang = -math.pi / 2 + i * math.pi / 4
            rad = r if i % 2 == 0 else r * 0.28
            pts.append(self.p(cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        if glow:
            g = blank(self.size)
            ImageDraw.Draw(g).polygon(pts, fill=color + (140,))
            self.img = Image.alpha_composite(self.img, g.filter(ImageFilter.GaussianBlur(r * 0.35 * self.k)))
        layer = blank(self.size)
        ImageDraw.Draw(layer).polygon(pts, fill=color + (alpha,))
        self.img = Image.alpha_composite(self.img, layer)


def draw_mascot(c, mono=False):
    """The coiled snake mascot with a big glossy head. In mono mode only the silhouette is drawn."""
    if mono:
        white = (255, 255, 255)
        c.ellipse(500, 765, 330, 120, white)
        c.ellipse(525, 655, 255, 100, white)
        for i in range(6):
            t = i / 5
            c.circle(800 + t * 85, 735 - t * 105, 50 - t * 28, white)
        c.circle(500, 460, 275, white)
        c.circle(170, 705, 44, white)
        # punch the face out so the themed icon still reads as a face
        hole = blank(c.size)
        d = ImageDraw.Draw(hole)
        for x in (400, 600):
            d.ellipse(c.box(x, 470, 62, 62), fill=(255, 255, 255, 255))
        d.arc(c.box(470, 575, 34, 28), 20, 160, fill=(255, 255, 255, 255), width=int(14 * c.k))
        d.arc(c.box(530, 575, 34, 28), 20, 160, fill=(255, 255, 255, 255), width=int(14 * c.k))
        alpha = ImageChops.subtract(c.img.getchannel("A"), hole.getchannel("A"))
        c.img.putalpha(alpha)
        return

    # soft ground shadow
    c.ellipse(500, 870, 330, 44, (0, 0, 20), 120, blur=18)

    # lower coil
    c.ellipse(500, 770, 336, 126, CYAN_DARK)
    c.ellipse(500, 758, 330, 118, lerp(CYAN_MID, CYAN_DARK, 0.45))
    for x in (330, 430, 530, 630):
        c.ellipse(x, 805, 34, 17, (205, 248, 255), 120)
    for x in (260, 390, 620, 745):
        c.circle(x, 735, 15, lerp(CYAN_DARK, INK, 0.25), 150)

    # tail curl
    for i in range(7):
        t = i / 6
        c.circle(790 + t * 95, 745 - t * 120 - math.sin(t * 3.0) * 20, 56 - t * 36, lerp(CYAN_MID, CYAN, t))
    c.circle(878, 625, 14, (255, 255, 255), 160)

    # middle coil
    c.ellipse(522, 662, 262, 106, lerp(CYAN_MID, CYAN_DARK, 0.5))
    c.ellipse(522, 650, 256, 100, CYAN_MID)
    for x in (370, 470, 570, 670):
        c.ellipse(x, 705, 26, 12, (210, 250, 255), 110)

    # head: rim, body, light lower face, gloss
    c.circle(500, 468, 292, CYAN_DARK, 255)
    c.circle(500, 455, 282, CYAN)
    c.ellipse(500, 575, 210, 140, (225, 252, 255), 70, blur=22)
    c.ellipse(390, 300, 105, 52, (255, 255, 255), 55, blur=14)
    c.circle(330, 292, 30, (255, 255, 255), 190)

    # blush
    for x in (293, 707):
        c.circle(x, 568, 50, PINK, 150, blur=5)
        c.circle(x, 568, 38, PINK, 170)

    # eyes: white, big dark pupil, two shines (the "cute" part)
    for x in (398, 602):
        c.circle(x, 472, 84, (20, 30, 90), 60, blur=4)
        c.circle(x, 468, 78, (255, 255, 255))
        c.circle(x + 10, 474, 52, INK)
        c.circle(x + 10, 474, 40, (44, 28, 96))
        c.circle(x - 10, 450, 20, (255, 255, 255))
        c.circle(x + 28, 494, 9, (255, 255, 255), 220)

    # tiny "w" smile and tongue tip
    c.arc(468, 585, 34, 28, 15, 165, (110, 24, 68), 14)
    c.arc(532, 585, 34, 28, 15, 165, (110, 24, 68), 14)
    c.ellipse(500, 640, 17, 22, (255, 95, 134))

    # a glowing energy orb to chase
    c.circle(170, 705, 78, HOT_PINK, 120, blur=22)
    c.circle(170, 705, 46, HOT_PINK)
    c.circle(170, 705, 30, (255, 190, 235))
    c.circle(158, 692, 11, (255, 255, 255), 230)


def sparkles(c):
    c.star(838, 235, 62, GOLD)
    c.star(165, 300, 40, (255, 255, 255), 230)
    c.star(905, 470, 26, HOT_PINK)


def background(size, rounded):
    """Purple-to-indigo gradient with a cyan glow behind the mascot and a few stars."""
    big = size * SS
    base = Image.new("RGBA", (big, big))
    px = base.load()
    top, bottom = (118, 72, 255), (24, 8, 78)
    for y in range(big):
        row = lerp(top, bottom, (y / big) ** 0.85) + (255,)
        for x in range(big):
            px[x, y] = row
    glow = blank(big)
    ImageDraw.Draw(glow).ellipse([big * 0.12, big * 0.18, big * 0.88, big * 0.86], fill=CYAN + (110,))
    base = Image.alpha_composite(base, glow.filter(ImageFilter.GaussianBlur(big * 0.14)))
    stars = blank(big)
    d = ImageDraw.Draw(stars)
    for fx, fy, r in [(0.10, 0.12, 5), (0.30, 0.07, 4), (0.62, 0.10, 6), (0.88, 0.16, 4), (0.07, 0.45, 4),
                      (0.94, 0.58, 5), (0.15, 0.90, 4), (0.84, 0.90, 6), (0.52, 0.95, 4)]:
        rr = r * big / 1000
        d.ellipse([big * fx - rr, big * fy - rr, big * fx + rr, big * fy + rr], fill=(255, 255, 255, 200))
    base = Image.alpha_composite(base, stars)
    if rounded:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=int(big * 0.22), fill=255)
        base.putalpha(mask)
    return base.resize((size, size), Image.LANCZOS)


def mascot_layer(size, scale, mono=False, with_sparkles=True):
    c = Canvas(size * SS, scale=scale)
    draw_mascot(c, mono)
    if with_sparkles and not mono:
        sparkles(c)
    return c.img.resize((size, size), Image.LANCZOS)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    img.save(path)
    print("wrote", os.path.relpath(path))


def main():
    # Full-bleed icon (legacy launchers, store listing, project icon)
    full = background(1024, True)
    full = Image.alpha_composite(full, mascot_layer(1024, 0.92))
    save(full, "icon_1024.png")
    save(full.resize((512, 512), Image.LANCZOS), "icon_512.png")
    save(full.resize((256, 256), Image.LANCZOS), "icon_256.png")
    save(full.resize((192, 192), Image.LANCZOS), "icon_192.png")
    # Adaptive icon layers (432 px, the visible area is the centre ~66%)
    save(mascot_layer(432, 0.76, with_sparkles=False), "adaptive_foreground_432.png")
    save(background(432, False), "adaptive_background_432.png")
    save(mascot_layer(432, 0.76, mono=True), "adaptive_monochrome_432.png")


if __name__ == "__main__":
    main()
