"""Draws the Google Play store graphics into store/: the full-square app icon (Play rounds it itself) and the
1024 x 500 feature graphic. Uses the same artwork code as the app icon and the splash.

    python tools/make_store_graphics.py
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_icon  # noqa: E402  (draws the mascot and the icon background)
import make_splash  # noqa: E402  (font loading and the logo colours)

OUT = os.path.join(HERE, "..", "store")
W, H = 1024, 500
SS = 2  # draw at 2x and scale down for smooth edges


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sky(w, h):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        row = lerp((84, 196, 240), (214, 241, 253), (y / h) ** 0.9)
        for x in range(w):
            px[x, y] = row
    return img.convert("RGBA")


def soft_ellipse(size, box, color, blur):
    layer = Image.new("RGBA", size, (color[0], color[1], color[2], 0))
    ImageDraw.Draw(layer).ellipse(box, fill=color)
    return layer.filter(ImageFilter.GaussianBlur(blur)) if blur else layer


def sticker_text(canvas, text, center, font_px, top, bottom, rim, deep, depth=9):
    """The sticker-style lettering used in the game's logo: gradient face, rim, extruded edge, soft shadow."""
    big = canvas.size
    font = make_splash.load_font(font_px)
    box = font.getbbox(text)
    x = center[0] - (box[2] - box[0]) // 2 - box[0]
    y = center[1] - (box[3] - box[1]) // 2 - box[1]
    mask = Image.new("L", big, 0)
    ImageDraw.Draw(mask).text((x, y), text, font=font, fill=255)
    shadow = Image.new("L", big, 0)
    ImageDraw.Draw(shadow).text((x + 4 * SS, y + (depth + 12) * SS), text, font=font, fill=255)
    shadow = shadow.filter(ImageFilter.GaussianBlur(9 * SS)).point(lambda v: int(v * 0.32))
    under = Image.new("RGBA", big, (20, 50, 100, 0))
    under.putalpha(shadow)
    canvas.alpha_composite(under)
    extrude = Image.new("L", big, 0)
    for d in range(depth * SS, 0, -1):
        extrude = ImageChops.lighter(extrude, ImageChops.offset(mask, 0, d))
    canvas.paste(Image.new("RGBA", big, deep + (255,)), (0, 0), extrude)
    grown = mask.filter(ImageFilter.MaxFilter(2 * 4 * SS + 1))
    canvas.paste(Image.new("RGBA", big, rim + (255,)), (0, 0), grown)
    face = Image.new("RGB", big, bottom)
    top_y = y + box[1]
    band = Image.new("RGB", (big[0], box[3] - box[1] + 8), top)
    bpx = band.load()
    for yy in range(band.height):
        row = lerp(top, bottom, yy / max(1, band.height - 1))
        for xx in range(band.width):
            bpx[xx, yy] = row
    face.paste(band, (0, max(0, top_y)))
    canvas.paste(face.convert("RGBA"), (0, 0), mask)
    gloss = Image.new("L", big, 0)
    ImageDraw.Draw(gloss).rectangle((0, max(0, top_y), big[0], max(0, top_y) + (box[3] - box[1]) * 0.38), fill=70)
    gloss = ImageChops.multiply(gloss, mask)
    canvas.paste(Image.new("RGBA", big, (255, 255, 255, 255)), (0, 0), gloss)


def feature_graphic():
    w, h = W * SS, H * SS
    canvas = sky(w, h)
    for box, blur in [((40, 40, 420, 190), 26), ((560, 20, 1000, 160), 30), ((300, 110, 560, 230), 22)]:
        canvas.alpha_composite(soft_ellipse((w, h), tuple(v * SS for v in box), (255, 255, 255, 190), blur * SS))
    # rolling meadow along the bottom
    canvas.alpha_composite(soft_ellipse((w, h), (-200 * SS, 400 * SS, 560 * SS, 640 * SS), (112, 214, 76, 255), 0))
    canvas.alpha_composite(soft_ellipse((w, h), (300 * SS, 430 * SS, 1300 * SS, 700 * SS), (84, 190, 58, 255), 0))
    # the mascot on the right, on a soft glow
    canvas.alpha_composite(soft_ellipse((w, h), (610 * SS, 70 * SS, 960 * SS, 420 * SS), (255, 255, 255, 120), 40 * SS))
    mascot_size = 520 * SS
    mascot = make_icon.mascot_layer(mascot_size, 0.86, with_sparkles=True)
    canvas.alpha_composite(mascot, (int(785 * SS - mascot_size / 2), int(238 * SS - mascot_size / 2)))
    # the logo on the left
    sticker_text(canvas, "Snake", (320 * SS, 150 * SS), 150 * SS, (255, 246, 168), (255, 178, 31), (217, 106, 0), (143, 61, 12))
    sticker_text(canvas, "Shift", (320 * SS, 300 * SS), 150 * SS, (255, 255, 255), (255, 143, 184), (224, 64, 127), (156, 31, 88))
    # tagline on the meadow
    font = make_splash.load_font(36 * SS)
    text = "Eat dots. Grow big. Stay safe!"
    box = font.getbbox(text)
    tx, ty = 320 * SS - (box[2] - box[0]) // 2 - box[0], 420 * SS
    d = ImageDraw.Draw(canvas)
    d.text((tx + 2 * SS, ty + 3 * SS), text, font=font, fill=(40, 100, 30, 255))
    d.text((tx, ty), text, font=font, fill=(255, 255, 255, 255))
    return canvas.resize((W, H), Image.LANCZOS).convert("RGB")


def main():
    os.makedirs(OUT, exist_ok=True)
    # full-square icon: Play applies its own rounded mask, so there must be no transparent corners
    full = make_icon.background(1024, False)
    full = Image.alpha_composite(full, make_icon.mascot_layer(1024, 0.92))
    icon = full.resize((512, 512), Image.LANCZOS).convert("RGB")
    icon.save(os.path.join(OUT, "play_icon_512.png"))
    graphic = feature_graphic()
    graphic.save(os.path.join(OUT, "play_feature_graphic_1024x500.png"))
    print("wrote store/play_icon_512.png", icon.size, "and store/play_feature_graphic_1024x500.png", graphic.size)


if __name__ == "__main__":
    main()
