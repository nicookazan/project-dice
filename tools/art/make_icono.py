"""Ícono del juego (boceto H, aprobado por el autor el 03/12/2026): el ojo de Dios detrás, el vaso y el dado delante.

Uso: py -3.13 tools/art/make_icono.py → assets/art/icono/icono-v1.png (1024) e icono-v1.ico.
La composición está en bocetos-icono/make_bocetos_icono.py; el arte original solo se lee.
"""
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "art", "bocetos-icono"))
from make_bocetos_icono import icon_h, resized  # noqa: E402

SIZES = [16, 24, 32, 48, 64, 128, 256]


def main():
    out = os.path.join(ROOT, "assets", "art", "icono")
    os.makedirs(out, exist_ok=True)
    icon = icon_h()
    big = icon.resize((icon.width * 8, icon.height * 8), Image.NEAREST)
    resized(big, 1024).save(os.path.join(out, "icono-v1.png"))
    frames = [resized(big, size) for size in SIZES]
    frames[-1].save(os.path.join(out, "icono-v1.ico"), sizes=[(s, s) for s in SIZES], append_images=frames[:-1])


if __name__ == "__main__":
    main()
