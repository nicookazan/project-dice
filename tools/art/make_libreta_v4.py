"""Arte de la libreta de la mesa (boceto A, 28/11/2026): papel, iconos de origen y letra pixel.

Escribe en assets/art/pixel-v3/ui/:
  libreta-v4.png            cuaderno de almacén en la grilla lógica (162×326; en el juego se ve ×2)
  libreta-iconos-v4.png     siete iconos de 5×5, en blanco para teñirlos: gema, elemento, material, moneda, sticker,
                            mejora de número y jefe
  letra-libreta.png/.fnt    letra proporcional de 22 px (7 px lógicos de mayúscula), con acentos y eñe
  letra-libreta-negrita.*   la misma en negrita
  py -3.13 tools/art/make_libreta_v4.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

import fuente_pixel as fuente
from pixel_lib import Canvas, hexc

SALIDA = Path(__file__).resolve().parents[2] / "assets" / "art" / "pixel-v3" / "ui"
W, H = 162, 326


def papel() -> Canvas:
    c = Canvas(W, H)
    # tapa de cuero, hojas apiladas y hoja de arriba
    c.rect(3, 8, W - 3, H - 8, hexc("1c0d07"))
    c.rect(2, 7, W - 4, H - 10, hexc("6a3a18"))
    c.rect(0, 5, W - 6, H - 8, hexc("2a1a14"))
    c.rect(1, 6, W - 8, H - 10, hexc("d8c49a"))
    c.rect(1, 6, W - 9, H - 12, hexc("f4e8c8"))
    for y in range(80, H - 12, 11):
        c.rect(3, y, W - 13, 1, hexc("d4ccb4"))
    c.rect(11, 14, 1, H - 24, hexc("d8908a"))
    # espiral
    for x in range(12, W - 18, 11):
        c.rect(x, 9, 4, 4, hexc("2a1a14"))
        c.rect(x + 1, 0, 2, 11, hexc("8c96ac"))
        c.rect(x + 1, 0, 1, 11, hexc("dce2ec"))
        c.rect(x + 3, 1, 1, 9, hexc("444c60"))
    # esquina doblada
    for i in range(10):
        c.rect(W - 18 + i, H - 7 - i, 10 - i, 1, hexc("b89c6c"))
    return c


# 5×5: la forma dice el tipo de origen aunque no se distinga el color. El orden es el de NotebookArt.ICONS.
ICONOS = [
    "..#../.###./#####/.###./..#..",  # gema
    "..#../..##./.###./#####/.###.",  # elemento
    "...../.####/#####/####./.....",  # material
    ".###./##.##/#.#.#/##.##/.###.",  # moneda
    "####./#####/#####/#####/#####",  # sticker
    "..#../.###./#.#.#/..#../..#..",  # mejora de número
    "#...#/.#.#./..#../.#.#./#...#",  # jefe
]


def iconos() -> Canvas:
    c = Canvas(len(ICONOS) * 5, 5)
    for n, dibujo in enumerate(ICONOS):
        for y, fila in enumerate(dibujo.split("/")):
            for x, p in enumerate(fila):
                if p == "#":
                    c.put(n * 5 + x, y, (255, 255, 255))
    return c


def letra(nombre: str, negrita: bool) -> None:
    """Atlas y descripción BMFont. Cada píxel lógico ocupa 2×2: la letra se usa a su tamaño, sin escalar."""
    chars = sorted(set(fuente.GLIFOS) - {"ı"} | set(fuente.ACENTOS) | {"ñ", "Ñ", "ü"})
    ancho_atlas = 512
    x = y = 1
    alto = fuente.ALTO * 2
    puestos = []
    for ch in chars:
        w = max(1, fuente.ancho(ch, negrita)) * 2
        if x + w + 2 > ancho_atlas:
            x, y = 1, y + alto + 2
        puestos.append((ch, x, y, w))
        x += w + 2
    atlas = Image.new("RGBA", (ancho_atlas, y + alto + 2), (255, 255, 255, 0))
    for ch, x, y, w in puestos:
        for px, py in fuente.pixeles(ch, negrita):
            atlas.paste((255, 255, 255, 255), (x + px * 2, y + py * 2, x + px * 2 + 2, y + py * 2 + 2))
    atlas.save(SALIDA / (nombre + ".png"))
    lineas = [
        'info face="%s" size=22 bold=%d italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=0,0' % (nombre, negrita),
        "common lineHeight=22 base=18 scaleW=%d scaleH=%d pages=1 packed=0" % atlas.size,
        'page id=0 file="%s.png"' % nombre,
        "chars count=%d" % len(puestos),
    ]
    for ch, x, y, w in puestos:
        # El avance es el ancho del dibujo más 1 px lógico de separación.
        avance = w + 2
        visible = 0 if ch == " " else w
        lineas.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15"
                      % (ord(ch), x, y, visible, alto, avance))
    (SALIDA / (nombre + ".fnt")).write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
    print(nombre, len(puestos), "letras", atlas.size)


if __name__ == "__main__":
    papel().save(str(SALIDA / "libreta-v4.png"))
    iconos().save(str(SALIDA / "libreta-iconos-v4.png"))
    letra("letra-libreta", False)
    letra("letra-libreta-negrita", True)
