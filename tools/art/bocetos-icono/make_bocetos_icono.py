"""Bocetos del ícono del juego. Uso: py -3.13 tools/art/bocetos-icono/make_bocetos_icono.py

Reusa el arte del juego en su propia grilla de píxeles (dado marfil, guardián del ojo, vaso de cuero); los originales
solo se leen. Salida en esta carpeta: A.png … H.png (512 px) y hoja.png.
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "..", "..", "..", "assets", "art")


def load(path):
    return Image.open(os.path.join(ART, path)).convert("RGBA")


def die(value):
    """Cara del dado marfil a 1× de su grilla (52×53), sin el halo de la hoja."""
    x, y = [(80, 56), (560, 56), (1040, 56), (80, 536), (560, 536), (1040, 536)][value - 1]
    face = load("dice-faces-v1/negro-v1.png").crop((x, y, x + 416, y + 424)).resize((52, 53), Image.NEAREST)
    face.putalpha(face.getchannel("A").point(lambda a: 255 if a > 150 else 0))
    return face


def blank_die():
    """El 1 sin su punto: se tapa con los píxeles de al lado, fila por fila."""
    face = die(1)
    px = face.load()
    for y in range(20, 39):
        for x in range(17, 35):
            px[x, y] = px[x - 9 if x < 26 else x + 9, y]
    return face


def guardian():
    sprite = load("pixel-v3/guardianes/guardian-ojo-v3.png")
    return sprite.crop(sprite.getbbox())


def cup():
    sprite = load("pixel-v3/vaso-v3.png")
    return sprite.crop(sprite.getbbox())


def tile(size, fill, rim, light, felt=False):
    """Fondo: cuadrado de esquinas escalonadas con borde oscuro y filete dorado."""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = size // 7
    d.rounded_rectangle((0, 0, size - 1, size - 1), r, fill=rim)
    d.rounded_rectangle((2, 2, size - 3, size - 3), r - 2, fill=light)
    d.rounded_rectangle((4, 4, size - 5, size - 5), r - 4, fill=fill)
    if felt:
        px = im.load()
        weave = tuple(max(c - 12, 0) for c in fill[:3]) + (255,)
        for y in range(size):
            for x in range(size):
                if px[x, y] == fill and ((x + y) % 8 == 0 or (x - y) % 8 == 0):
                    px[x, y] = weave
    return im


def put(base, sprite, x, y, shadow=0):
    if shadow:
        dark = Image.new("RGBA", sprite.size, (20, 4, 12, 0))
        dark.putalpha(sprite.getchannel("A").point(lambda a: a * 120 // 255))
        base.alpha_composite(dark, (x + shadow, y + shadow))
    base.alpha_composite(sprite, (x, y))


def eye(face):
    """Ojo de Dios dibujado en la grilla del dado, con la paleta del guardián."""
    d = ImageDraw.Draw(face)
    cx, cy = 26, 29
    top, bottom = [], []
    for i in range(-15, 16):
        k = 1 - (i / 15.0) ** 2
        top.append((cx + i, round(cy - 9 * k)))
        bottom.append((cx + i, round(cy + 8 * k)))
    d.polygon(top + bottom[::-1], fill=(236, 224, 200, 255))
    d.ellipse((cx - 7, cy - 8, cx + 7, cy + 7), fill=(180, 24, 44, 255))
    d.ellipse((cx - 6, cy - 7, cx + 6, cy + 6), fill=(206, 154, 40, 255))
    d.ellipse((cx - 4, cy - 5, cx + 4, cy + 4), fill=(240, 202, 82, 255))
    d.rectangle((cx - 1, cy - 6, cx + 1, cy + 5), fill=(9, 4, 14, 255))
    d.point((cx - 3, cy - 4), fill=(255, 255, 255, 255))
    d.line(top, fill=(61, 32, 3, 255), width=2)
    d.line(bottom, fill=(61, 32, 3, 255), width=1)
    return face


BORDO, GOLD, EDGE = (139, 28, 48, 255), (222, 170, 52, 255), (46, 14, 10, 255)
NIGHT, NAVY = (22, 15, 44, 255), (30, 44, 86, 255)


def icon_a():
    im = tile(64, BORDO, EDGE, GOLD, felt=True)
    put(im, die(5), 6, 5, shadow=3)
    return im


def icon_b():
    im = tile(64, NIGHT, EDGE, GOLD)
    put(im, eye(blank_die()), 6, 5, shadow=3)
    return im


def icon_c():
    im = tile(112, NIGHT, EDGE, GOLD)
    g = guardian()
    put(im, g, (112 - g.width) // 2, (112 - g.height) // 2)
    return im


def icon_d():
    im = tile(128, NIGHT, EDGE, GOLD)
    g = guardian()
    put(im, g, (128 - g.width) // 2, 7)
    put(im, die(6), 38, 68, shadow=3)
    return im


def icon_e():
    im = tile(128, BORDO, EDGE, GOLD, felt=True)
    c = cup()
    put(im, c, 48, 14, shadow=4)
    put(im, die(5).rotate(14, Image.NEAREST, expand=True), 9, 60, shadow=3)
    return im


def icon_f():
    """Aureola dorada detrás de un dado: los rayos del guardián, redibujados en la grilla del dado."""
    im = tile(96, NAVY, EDGE, GOLD)
    d = ImageDraw.Draw(im)
    for n in range(16):
        a = n * math.tau / 16 + math.tau / 32
        far = 43 if n % 2 == 0 else 39
        d.line((48 + 30 * math.cos(a), 48 + 30 * math.sin(a), 48 + far * math.cos(a), 48 + far * math.sin(a)),
               fill=(255, 226, 130, 255) if n % 2 == 0 else GOLD, width=2)
    d.ellipse((12, 12, 83, 83), outline=GOLD, width=3)
    put(im, die(1), 22, 21, shadow=3)
    return im


def combo(cup_at, die_at, angle):
    """D + E: el ojo de Dios detrás; el vaso y el dado por delante."""
    im = tile(164, NIGHT, EDGE, GOLD)
    g = guardian()
    put(im, g, (164 - g.width) // 2, 7)
    put(im, cup(), *cup_at, shadow=4)
    front = die(5).rotate(angle, Image.NEAREST, expand=True) if angle else die(5)
    put(im, front, *die_at, shadow=3)
    return im


def icon_g():
    return combo((77, 65), (15, 91), 14)


def icon_h():
    return combo((55, 65), (34, 103), 0)


ICONS = [("A", "El dado marfil", icon_a), ("B", "El ojo en el dado", icon_b), ("C", "Dios", icon_c),
         ("D", "Dios y el dado", icon_d), ("E", "Vaso y dado", icon_e), ("F", "Dado con aureola", icon_f),
         ("G", "Ojo, vaso y dado al costado", icon_g), ("H", "Ojo, vaso y dado al centro", icon_h)]
SMALL = [64, 48, 32, 16]


def resized(icon, size):
    return icon.resize((size, size), Image.NEAREST if size % icon.width == 0 else Image.LANCZOS)


def main():
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
    sheet = Image.new("RGBA", (1200, (len(ICONS) + 1) // 2 * 400), (236, 232, 224, 255))
    d = ImageDraw.Draw(sheet)
    for n, (key, name, make) in enumerate(ICONS):
        icon = make()
        big = resized(icon.resize((icon.width * 8, icon.height * 8), Image.NEAREST), 512)
        big.save(os.path.join(HERE, key + ".png"))
        x, y = (n % 2) * 600, (n // 2) * 400
        d.text((x + 24, y + 14), f"{key} · {name}", font=font, fill=(30, 22, 20, 255))
        sheet.alpha_composite(resized(big, 256), (x + 24, y + 56))
        # Tamaños chicos: arriba sobre barra de tareas oscura, como se van a ver de verdad.
        d.rectangle((x + 308, y + 200, x + 576, y + 312), fill=(32, 32, 36, 255))
        at = x + 324
        for size in SMALL:
            sheet.alpha_composite(resized(big, size), (at, y + 256 - size // 2))
            at += size + 20
    sheet.convert("RGB").save(os.path.join(HERE, "hoja.png"))


if __name__ == "__main__":
    main()
