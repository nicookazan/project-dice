"""Hojas de los stickers «con onda» (28/11/2026): cada categoría tiene su propia silueta.

Pastilla (par), triángulo (trío), rampa (escalera), banderín (full), escudo (póker) y estrella (generala). Se conservan el
color, los dados, el borde de vinilo hasta el nivel 9 y el aro dorado desde el 10 (TX8).

Escribe en assets/art/pixel-v3/:
  stickers-grande-v5.png  6 stickers × 2 estilos, celdas de 64×64 con la silueta centrada (fila 0 = vinilo, 1 = dorado).
                          scripts/sticker_art.gd dibuja la celda para que 52 px lógicos ocupen el rectángulo pedido.
  stickers-termo-v5.png   la versión chica, girada en el ángulo fijo de cada uno, celdas de 31×31.
Comprueba que en el termo ninguna silueta pise a otra con los lugares de scripts/sticker_art.gd (THERMOS_SPOTS).
El dibujo vive en tools/art/bocetos-formas/stickers_formas.py. Uso: py -3.13 tools/art/make_stickers_v5.py
"""
from __future__ import annotations

import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "bocetos-formas"))
import stickers_formas as sf  # noqa: E402

OUT_DIR = os.path.join(ROOT, "assets", "art", "pixel-v3")
PROP = "B"


def spots_from_game():
    """Lugares y giros tal como los usa el juego."""
    src = open(os.path.join(ROOT, "scripts", "sticker_art.gd"), encoding="utf-8").read()
    rows = re.findall(r'"(\w+)": \[Vector2\((\d+), (\d+)\), (-?[\d.]+)\]', src)
    return {sid: (int(x), int(y), float(deg)) for sid, x, y, deg in rows}


def centered(img: Image.Image) -> Image.Image:
    """Centra la silueta en su celda moviéndola píxeles enteros."""
    x0, y0, x1, y1 = img.getbbox()
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(img.crop((x0, y0, x1, y1)), ((img.width - (x1 - x0)) // 2, (img.height - (y1 - y0)) // 2))
    return out


def main():
    spots = spots_from_game()
    assert list(spots) == sf.IDS, spots
    big = Image.new("RGBA", (sf.BIG_CELL * len(sf.IDS), sf.BIG_CELL * 2), (0, 0, 0, 0))
    termo = Image.new("RGBA", (sf.SMALL_CELL * len(sf.IDS), sf.SMALL_CELL * 2), (0, 0, 0, 0))
    for row, gold in enumerate((False, True)):
        arts = {}
        for i, sid in enumerate(sf.IDS):
            big.alpha_composite(centered(sf.render(PROP, sid, True, gold)[0].image()), (i * sf.BIG_CELL, row * sf.BIG_CELL))
            small = sf.render(PROP, sid, False, gold)[0].image()
            arts[sid] = sf.sm.rotsprite(small, spots[sid][2])
            termo.alpha_composite(arts[sid], (i * sf.SMALL_CELL, row * sf.SMALL_CELL))
        blank = Image.new("RGBA", (180, 330), (0, 0, 0, 0))
        masks = sf.paste_on_thermos(blank, (0, 0), arts, sf.SMALL_CELL, spots, True)
        for k, a in enumerate(sf.IDS):
            for b in sf.IDS[k + 1:]:
                over = int(np.logical_and(masks[a], masks[b]).sum())
                assert over == 0, f"{a} y {b} se pisan en el termo ({over} px, fila {row})"
    big.save(os.path.join(OUT_DIR, "stickers-grande-v5.png"))
    termo.save(os.path.join(OUT_DIR, "stickers-termo-v5.png"))
    for i, sid in enumerate(sf.IDS):
        box = termo.crop((i * sf.SMALL_CELL, 0, (i + 1) * sf.SMALL_CELL, sf.SMALL_CELL)).getbbox()
        print(sid, "termo: caja girada", box, "->", ((box[2] - box[0]) * 2, (box[3] - box[1]) * 2), "px de pantalla")
    print("ok", big.size, termo.size)


if __name__ == "__main__":
    main()
