"""Generates Masroofy's launcher / splash artwork.

Geometry mirrors lib/ui/common/app_logo.dart (100-unit canvas).
Run:  python tool/generate_icon.py   (requires Pillow)
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon")

TEAL_DARK = (11, 79, 74)
TEAL = (15, 118, 110)
TEAL_BRIGHT = (20, 184, 166)
GOLD = (242, 179, 61)
WHITE = (255, 255, 255)

SS = 4  # supersampling factor for smooth edges


def gradient(size):
    """Diagonal 3-stop gradient (top-left → bottom-right)."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    stops = [TEAL_DARK, TEAL, TEAL_BRIGHT]
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            if t < 0.5:
                a, b, k = stops[0], stops[1], t / 0.5
            else:
                a, b, k = stops[1], stops[2], (t - 0.5) / 0.5
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))
    return img


def glyph(size, scale=1.0, shadow=True):
    """Transparent layer with the wallet glyph, centred, scaled by [scale]."""
    big = size * SS
    u = big / 100 * scale
    off = (big - 100 * u) / 2  # keep centred when scaled

    def p(v):
        return off + v * u

    layer = Image.new("RGBA", (big, big), (0, 0, 0, 0))

    # Gold card, rotated -10° around (50, 34).
    card = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    ImageDraw.Draw(card).rounded_rectangle(
        [p(50 - 22), p(34 - 10), p(50 + 20), p(34 + 12)],
        radius=5 * u, fill=GOLD + (255,))
    card = card.rotate(10, resample=Image.BICUBIC, center=(p(50), p(34)))
    layer.alpha_composite(card)

    d = ImageDraw.Draw(layer)
    if shadow:
        sh = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle(
            [p(20), p(39), p(80), p(81)], radius=11 * u, fill=(0, 0, 0, 70))
        sh = sh.filter(ImageFilter.GaussianBlur(3 * u))
        layer.alpha_composite(sh)
        d = ImageDraw.Draw(layer)

    d.rounded_rectangle([p(20), p(36), p(80), p(78)], radius=11 * u, fill=WHITE + (255,))
    d.rounded_rectangle([p(58), p(49), p(84), p(65)], radius=8 * u, fill=TEAL + (255,))
    r = 3.4 * u
    d.ellipse([p(67) - r, p(57) - r, p(67) + r, p(57) + r], fill=GOLD + (255,))
    return layer.resize((size, size), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    size = 1024

    bg = gradient(size)
    bg.save(os.path.join(OUT, "app_icon_background.png"))

    # Full icon (iOS + legacy Android): opaque, full bleed.
    full = bg.convert("RGBA")
    full.alpha_composite(glyph(size, scale=1.0))
    full.convert("RGB").save(os.path.join(OUT, "app_icon.png"))

    # Adaptive foreground: full-size glyph; flutter_launcher_icons adds a 16% inset
    # so the glyph ends up comfortably inside the 66% safe zone.
    glyph(size, scale=1.0).save(os.path.join(OUT, "app_icon_foreground.png"))

    # Monochrome (Android 13 themed icons): white glyph silhouette.
    mono = glyph(size, scale=1.0, shadow=False)
    alpha = mono.split()[3]
    white = Image.new("RGBA", (size, size), WHITE + (0,))
    white.putalpha(alpha)
    white.save(os.path.join(OUT, "app_icon_monochrome.png"))

    # Splash: rounded logo on transparent background.
    splash = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size * SS - 1, size * SS - 1], radius=int(size * SS * 0.26), fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    logo = bg.convert("RGBA")
    logo.alpha_composite(glyph(size, scale=1.0))
    splash.paste(logo, (0, 0), mask)
    splash.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "splash_logo.png"))

    # Android 12 splash: glyph that fits the circular mask.
    glyph(size, scale=0.56).resize((640, 640), Image.LANCZOS).save(
        os.path.join(OUT, "splash_android12.png"))

    print("Icons written to", OUT)


if __name__ == "__main__":
    sys.exit(main())
