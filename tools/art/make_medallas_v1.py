"""Hoja de las medallas «insignias» (28/11/2026): assets/art/pixel-v3/medallas-v1.png.

Una insignia por cada medalla (moneda pasiva) del catálogo, en el orden de `Coins.DATA`, en celdas de 32×36 px lógicos,
10 columnas. La silueta y el esmalte dicen el grupo, el borde de metal la rareza y el dibujo de adentro cuál es. Las
monedas de un uso siguen en coins-v4.png.
El dibujo vive en tools/art/bocetos-formas/ (medallas.py y glifos.py). Uso: py -3.13 tools/art/make_medallas_v1.py
Una prueba compara el orden con CoinArt.MEDAL_IDS: una medalla nueva hace fallar la suite hasta que tenga celda.
"""
from __future__ import annotations

import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "bocetos-formas"))
import medallas as md  # noqa: E402

OUT = os.path.join(ROOT, "assets", "art", "pixel-v3", "medallas-v1.png")
COLUMNS = 10
PROP = "B"


def main():
    data = md.catalog()
    ids = [cid for cid, d in data.items() if d["code"].startswith("C")]
    group_of = {cid: group for group, _, members in md.GROUPS for cid in members}
    missing = [cid for cid in ids if cid not in group_of]
    assert not missing, f"medallas sin grupo: {missing}"
    w, h = md.CELLS[PROP]
    sheet = Image.new("RGBA", (COLUMNS * w, ((len(ids) + COLUMNS - 1) // COLUMNS) * h), (0, 0, 0, 0))
    for i, cid in enumerate(ids):
        art, _ = md.render(PROP, cid, group_of[cid], data[cid]["rarity"])
        sheet.alpha_composite(art, ((i % COLUMNS) * w, (i // COLUMNS) * h))
    sheet.save(OUT)
    print(len(ids), "medallas ->", OUT, sheet.size)
    print("IDS:", ", ".join(f'"{i}"' for i in ids))


if __name__ == "__main__":
    main()
