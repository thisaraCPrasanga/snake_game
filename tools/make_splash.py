"""Draws the Snake Shift boot splash (assets/sprites/splash.png): the sticker-style logo on a transparent background.

    python tools/make_splash.py

The picture is square with the logo inside the middle circle, so it also survives the round mask that Android 12+ puts on
the launch icon. Colours match scripts/ui/title_art.gd. Everything is drawn 3x oversized and scaled down for smooth edges.
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FONT = os.path.join(ROOT, "assets", "fonts", "Quicksand.ttf")
OUT = os.path.join(ROOT, "assets", "sprites", "splash.png")
SIZE = 720
SCALE = 3
LINES = [
    ("Snake", (0xff, 0xf6, 0xa8), (0xff, 0xb2, 0x1f), (0xd9, 0x6a, 0x00), (0x8f, 0x3d, 0x0c)),
    ("Shift", (0xff, 0xff, 0xff), (0xff, 0x8f, 0xb8), (0xe0, 0x40, 0x7f), (0x9c, 0x1f, 0x58)),
]
FONT_PX = 168
LINE_STEP = 176
DEPTH = 14


def load_font(px):
    font = ImageFont.truetype(FONT, px)
    try:
        font.set_variation_by_axes([700])
    except Exception:
        pass
    return font


def gradient(width, height, top, bottom):
    img = Image.new("RGB", (width, height))
    px = img.load()
    for y in range(height):
        t = y / max(1, height - 1)
        row = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(width):
            px[x, y] = row
    return img


def main():
    big = SIZE * SCALE
    canvas = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    font = load_font(FONT_PX * SCALE)
    total_h = LINE_STEP * SCALE * (len(LINES) - 1)
    shadow = Image.new("L", (big, big), 0)
    for index, (text, top, bottom, rim, deep) in enumerate(LINES):
        box = font.getbbox(text)
        width, height = box[2] - box[0], box[3] - box[1]
        x = (big - width) // 2 - box[0]
        y = big // 2 - total_h // 2 + index * LINE_STEP * SCALE - height // 2 - box[1]
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).text((x, y), text, font=font, fill=255)
        ImageDraw.Draw(shadow).text((x, y + (DEPTH + 10) * SCALE), text, font=font, fill=255)
        # thick extruded edge underneath: the mask stacked downwards in the dark colour
        deep_layer = Image.new("RGBA", (big, big), deep + (255,))
        extrude = Image.new("L", (big, big), 0)
        for d in range(DEPTH * SCALE, 0, -SCALE // 2 or 1):
            extrude = ImageChops.lighter(extrude, ImageChops.offset(mask, 0, d))
        canvas.paste(deep_layer, (0, 0), extrude)
        # rim: the face grown by a few pixels
        grown = mask.filter(ImageFilter.MaxFilter(2 * 4 * SCALE // 2 * 2 + 1))
        canvas.paste(Image.new("RGBA", (big, big), rim + (255,)), (0, 0), grown)
        # face: vertical gradient inside the letters
        face_top = y + box[1]
        face = gradient(big, big, top, bottom)
        ys = max(0, face_top)
        band = gradient(big, height + 8 * SCALE, top, bottom)
        face = Image.new("RGB", (big, big), bottom)
        face.paste(band, (0, ys))
        canvas.paste(face.convert("RGBA"), (0, 0), mask)
        # glossy highlight on the upper part of the letters
        gloss = Image.new("L", (big, big), 0)
        ImageDraw.Draw(gloss).rectangle((0, ys, big, ys + height * 0.38), fill=70)
        gloss = ImageChops.multiply(gloss, mask)
        canvas.paste(Image.new("RGBA", (big, big), (255, 255, 255, 255)), (0, 0), gloss)
    soft = shadow.filter(ImageFilter.GaussianBlur(10 * SCALE)).point(lambda v: int(v * 0.35))
    under = Image.new("RGBA", (big, big), (20, 40, 90, 0))
    under.putalpha(soft)
    result = Image.alpha_composite(under, canvas).resize((SIZE, SIZE), Image.LANCZOS)
    result.save(OUT)
    print("wrote", os.path.normpath(OUT), result.size)


if __name__ == "__main__":
    main()
