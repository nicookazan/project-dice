"""Vasos nuevos (tema 5, aprobados el 01/12/2026): assets/art/pixel-v3/vasos/.

Parte de los bocetos aprobados (tools/art/bocetos-vasos/bocetos.py y ronda2.py) sin cambiar el dibujo. Todos tienen
la silueta del vaso actual (72×94 lógicos, el juego los dibuja ×2 con NEAREST), así sirven el brillo
`vaso-brillo-v3.png` y el aro de `bar_props`.

Por vaso (ids de scripts/cups.gd):
  - vaso-<id>-v1.png        hoja de cuadros en grilla (columnas × filas de 72×94), a 10 cuadros por segundo.
  - vaso-<id>-calmo-v1.png  lo que se ve con «Reducir destellos» (un cuadro, o una hoja más tranquila en elementos).
  - vaso-<id>-frente-v1.png pared delantera (lo que tapa a los dados que entran o se sacuden), cuadro por cuadro con
                            la misma grilla que la hoja, recortada con la geometría del interior y no por color (la
                            bobina no tiene paño verde). `-frente-calmo-v1.png`: la de la versión tranquila.
  materials (Barril): 1 cuadro.  mixed (Remendado): 24.  elements (Brasas): 150 (15 × 10).  electrician (Bobina): 12.
Uso: py -3.13 tools/art/make_vasos_v1.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "bocetos-vasos"))
import bocetos as b  # noqa: E402
import ronda2 as r  # noqa: E402

OUT = os.path.join(ROOT, "assets", "art", "pixel-v3", "vasos")
W, H = 72, 94


def sheet(frames: list[Image.Image], cols: int) -> Image.Image:
    rows = (len(frames) + cols - 1) // cols
    out = Image.new("RGBA", (cols * W, rows * H), (0, 0, 0, 0))
    for n, im in enumerate(frames):
        out.alpha_composite(im, ((n % cols) * W, (n // cols) * H))
    return out


def front_mask() -> np.ndarray:
    """Pared delantera: por columna, todo lo que queda por debajo del fondo del interior (como vaso-frente-v3)."""
    mask = np.ones((H, W), bool)
    for i in range(W):
        x = i * 2 + 1.0
        bottom = -1
        for j in range(H):
            y = j * 2 + 1.0
            if ((x - 72) / 61) ** 2 + ((y - 18) / 10.5) ** 2 <= 1: bottom = j
        if bottom >= 0: mask[:bottom + 1, i] = False
        else: mask[:9, i] = False
    return mask


def front(im: Image.Image, mask: np.ndarray) -> Image.Image:
    a = np.array(im)
    a[~mask, 3] = 0
    return Image.fromarray(a, "RGBA")


def save(name: str, im: Image.Image) -> None:
    im.save(os.path.join(OUT, name))


def elements() -> tuple[list[Image.Image], list[Image.Image]]:
    rim = b.rim_ramp(b.CHAR, -0.1)
    frames = []
    for f in range(len(r.GLOW) * r.BEAT):
        e, step = divmod(f, r.BEAT)
        m = max(0.0, (step - r.HOLD) / (r.BEAT - r.HOLD))
        g = r.mix(r.GLOW[e][1], r.GLOW[(e + 1) % len(r.GLOW)][1], m)
        k = r.pulse(f)
        frames.append(r.cup(lambda p: r.brasas(p, g, k, f), rim))
    # «Reducir destellos»: el mismo pasaje de color, sin latido ni chispas (intensidad fija), a un tercio de cuadros.
    calm = []
    for f in range(0, len(r.GLOW) * r.BEAT, 3):
        e, step = divmod(f, r.BEAT)
        m = max(0.0, (step - r.HOLD) / (r.BEAT - r.HOLD))
        g = r.mix(r.GLOW[e][1], r.GLOW[(e + 1) % len(r.GLOW)][1], m)
        calm.append(r.cup(lambda p: r.brasas(p, g, 0.7, -1000), rim))
    return frames, calm


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    mask = front_mask()

    barril = r.cup(b.m1_barril, b.rim_ramp(b.COPPER))
    save("vaso-materials-v1.png", barril)
    save("vaso-materials-calmo-v1.png", barril)
    save("vaso-materials-frente-v1.png", front(barril, mask))
    save("vaso-materials-frente-calmo-v1.png", front(barril, mask))

    rim_gold = b.rim_ramp(b.GOLD, -0.1)
    mixed = [r.cup(lambda p: r.remendado(p, -0.3 + 1.9 * f / (r.GLINT - 1)), rim_gold) for f in range(r.GLINT)]
    save("vaso-mixed-v1.png", sheet(mixed, 12))
    save("vaso-mixed-calmo-v1.png", mixed[0])                     # reflejo fijo, sin destello
    save("vaso-mixed-frente-v1.png", sheet([front(im, mask) for im in mixed], 12))
    save("vaso-mixed-frente-calmo-v1.png", front(mixed[0], mask))

    base = r.cup(b.l1_bobina, b.rim_ramp(b.IRON), r.copper_inside)
    bobina = [r.sparks(base, f) for f in range(r.SPARK_FRAMES)]
    save("vaso-electrician-v1.png", sheet(bobina, 12))
    save("vaso-electrician-calmo-v1.png", base)                     # sin chispas
    save("vaso-electrician-frente-v1.png", sheet([front(im, mask) for im in bobina], 12))
    save("vaso-electrician-frente-calmo-v1.png", front(base, mask))

    brasas, calm = elements()
    save("vaso-elements-v1.png", sheet(brasas, 15))
    save("vaso-elements-calmo-v1.png", sheet(calm, 10))
    save("vaso-elements-frente-v1.png", sheet([front(im, mask) for im in brasas], 15))
    save("vaso-elements-frente-calmo-v1.png", sheet([front(im, mask) for im in calm], 10))

    original = np.array(Image.open(b.CUP).convert("RGBA"))[..., 3] > 0
    for im in [barril, mixed[0], base, brasas[0]]:
        assert ((np.array(im)[..., 3] > 0) == original).all(), "la silueta cambió"
    print("ok", OUT, len(brasas), len(calm))
