#!/usr/bin/python3
"""Makes the images of the panels and the lock screen from one wallpaper.

    make-art.py WALLPAPER OUTPUT_DIR
    make-art.py --gradient OUTPUT_DIR

The crops are measured on a 1920x1080 image; other sizes are fitted to 16:9 first.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

W, H = 1920, 1080


def gradient():
    top, bottom = (24, 22, 38), (94, 72, 140)
    column = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / (H - 1)
        column.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return column.resize((W, H))


def crop(image, box, size):
    k = image.width / W
    return image.crop(tuple(round(v * k) for v in box)).resize(size, Image.LANCZOS)


def masked(image, draw):
    """Applies a mask drawn at four times the size, for smooth edges."""
    big = Image.new("L", (image.width * 4, image.height * 4), 0)
    draw(ImageDraw.Draw(big), big.width, big.height)
    image = image.convert("RGBA")
    image.putalpha(big.resize(image.size, Image.LANCZOS))
    return image


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    source, out = sys.argv[1:]
    if source == "--gradient":
        image = gradient()
    else:
        image = ImageOps.exif_transpose(Image.open(source)).convert("RGB")
        width = max(W, image.width)
        image = ImageOps.fit(image, (width, round(width * H / W)), Image.LANCZOS)
    screen = image.resize((W, H), Image.LANCZOS)
    r = 16 * 8

    def top_right(d, w, h):
        d.rectangle((0, 0, w, h), fill=255)
        d.rectangle((w - r, 0, w, r), fill=0)
        d.pieslice((w - 2 * r, 0, w, 2 * r), 270, 360, fill=255)

    def top(d, w, h):
        d.rounded_rectangle((0, 0, w - 1, h + 2 * r), r, fill=255)

    def circle(d, w, h):
        d.ellipse((4, 4, w - 5, h - 5), fill=255)

    for d in ("panel", "bloqueo"):
        os.makedirs(os.path.join(out, d), exist_ok=True)

    def save(img, name, **options):
        img.save(os.path.join(out, name), **options)

    save(ImageEnhance.Brightness(screen.filter(ImageFilter.GaussianBlur(14))).enhance(.55), "bloqueo.png")
    save(screen, "bloqueo/fondo.jpg", quality=93)
    save(masked(crop(image, (733, 200, 1283, 393.3), (660, 232)), top_right), "panel/cabecera.png")
    save(masked(crop(image, (440, 226.7, 1506.7, 426.7), (1600, 300)), top), "panel/cabecera-ancha.png")
    save(masked(crop(image, (656.4, 223.9, 1085.8, 653.3), (640, 640)), circle), "panel/esfera.png")
    save(crop(image, (370, 215, 650, 495), (320, 320)), "panel/perfil.jpg", quality=92)


if __name__ == "__main__":
    main()
