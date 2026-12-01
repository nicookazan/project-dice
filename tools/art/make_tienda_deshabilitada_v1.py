"""Sección de componentes deshabilitada (vasos, 01/12/2026): assets/art/pixel-v3/tienda-componentes-deshabilitada-v1.png.

Con los cuatro vasos que arrancan con mejoras, la sección de componentes del maletín queda deshabilitada. Este dibujo va
encima de `tienda-secciones-v4.png`, en la grilla lógica (720×450, el juego lo dibuja ×2): el paño de esa sección,
con su perspectiva (el costado izquierdo inclinado) y sus tachas, oscurecido, y la palabra DESHABILITADA en la letra
pixel del juego (tools/art/fuente_pixel.py, en negrita), con sombra. El marco dorado no se toca.
El recorte empieza en ORIGEN (lógico): main.gd lo ubica en ORIGEN × 2.
Uso: py -3.13 tools/art/make_tienda_deshabilitada_v1.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import fuente_pixel as fp  # noqa: E402

ART = os.path.join(ROOT, "assets", "art", "pixel-v3")
ORIGEN = (258, 118)
TAM = (202, 104)
TEXTO = "DESHABILITADA"
TINTA = (188, 172, 150)
SOMBRA = (14, 6, 10)

if __name__ == "__main__":
    base = np.array(Image.open(os.path.join(ART, "tienda-secciones-v4.png")).convert("RGBA")).astype(int)
    x0, y0 = ORIGEN
    w, h = TAM
    crop = base[y0:y0 + h, x0:x0 + w]
    r, g, b = crop[..., 0], crop[..., 1], crop[..., 2]
    gold = (r > 150) & (g > 100)                               # marco, tachas y esquineros
    seed = (170 - y0, 360 - x0)
    labels, _ = ndimage.label(~gold)
    felt = labels == labels[seed]
    felt = ndimage.binary_fill_holes(felt)                    # las tachas y los esquineros quedan adentro
    out = np.zeros((h, w, 4), np.uint8)
    dark = (crop[..., :3] * 0.34 + np.array([6, 2, 6])).clip(0, 255)
    out[felt, :3] = dark[felt]
    out[felt, 3] = 255
    # letra pixel en negrita, centrada en el paño, con sombra un píxel abajo a la derecha
    tw = fp.ancho(TEXTO, negrita=True)
    ys, xs = np.nonzero(felt)
    cx, cy = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2
    ox, oy = cx - tw // 2, cy - 6
    puntos = list(fp.pixeles(TEXTO, negrita=True))
    for px, py in puntos:
        out[oy + py + 1, ox + px + 1, :3] = SOMBRA
        out[oy + py + 1, ox + px + 1, 3] = 255
    for px, py in puntos:
        out[oy + py, ox + px, :3] = TINTA
        out[oy + py, ox + px, 3] = 255
    Image.fromarray(out, "RGBA").save(os.path.join(ART, "tienda-componentes-deshabilitada-v1.png"))
    print("ok", ORIGEN, TAM, int(felt.sum()))
