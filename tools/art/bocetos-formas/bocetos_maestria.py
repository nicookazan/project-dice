"""Bocetos de las medallas de maestría y la Calavera (tema 8, 02/12/2026): test-results/bocetos-maestria/.

Siete medallas épicas, una por grupo (se desbloquean a los 50 usos), con una silueta nueva para su familia
(escarapela), y la Calavera: rara, en la familia de riesgo (esmalte negro, rombo de naipe). No toca assets/ ni el juego.
Uso: py -3.13 tools/art/bocetos-formas/bocetos_maestria.py
"""
from __future__ import annotations

import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import medallas as md  # noqa: E402

OUT = os.path.join(ROOT, "test-results", "bocetos-maestria")
BG = (22, 32, 64, 255)
SCALE = 6

# La familia «mastery» (escarapela) y los dibujos viven en medallas.py y glifos.py desde que se aprobaron (02/12).

NEW = [
    # id, nombre, grupo, rareza, efecto
    ("mastery_pair", "Yunta", "mastery", "epic", "Par · la recompensa de cada rival ofrece 3 opciones"),
    ("mastery_twopair", "Espejo", "mastery", "epic", "Doble par · las mejoras de número cuentan el doble"),
    ("mastery_trio", "Tercero en discordia", "mastery", "epic", "Trío · al saltear, la ventaja se cobra dos veces"),
    ("mastery_straight", "Escalafón", "mastery", "epic", "Escalera · el exceso de puntos paga el doble, sin tope"),
    ("mastery_full", "Casa llena", "mastery", "epic", "Full · cada mano sin usar paga $5"),
    ("mastery_poker", "Mazo marcado", "mastery", "epic", "Póker · los paquetes de stickers traen una opción más"),
    ("mastery_generala", "Medalla en blanco", "mastery", "epic", "Generala · al tocarla copia una medalla tuya al azar"),
    ("skull", "Calavera", "risk", "rare", "Al perder un encuentro se rompe y da una mano más"),
]


def big(img, k=SCALE):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def on_bg(img, pad=2):
    out = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), BG)
    out.alpha_composite(img, (pad, pad))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    w, h = md.CELLS["B"]
    arts = {}
    for cid, name, group, rarity, _ in NEW:
        art, over = md.render("B", cid, group, rarity)
        arts[cid] = art
        big(on_bg(art)).save(os.path.join(OUT, f"medalla-{cid}.png"))
        if over > 6:
            print(f"{cid}: {over} px del dibujo sobre el borde")
    # Hoja: las ocho juntas, a 6×.
    sheet = Image.new("RGBA", (len(NEW) * (w + 4) + 4, h + 8), BG)
    for i, (cid, *_rest) in enumerate(NEW):
        sheet.alpha_composite(arts[cid], (4 + i * (w + 4), 4))
    big(sheet).save(os.path.join(OUT, "hoja.png"))
    # Comparación: las medallas de grupo de hoy (mult), las de maestría debajo; la calavera junto a las de riesgo.
    data = md.catalog()
    combos = ["pair_mult", "twopair_mult", "trio_mult", "straight", "full", "poker", "generala"]
    risk = ["on_credit", "all_or_nothing", "the_house"]
    cmp = Image.new("RGBA", (7 * (w + 4) + 4, 3 * (h + 4) + 4), BG)
    for i, cid in enumerate(combos):
        old, _ = md.render("B", cid, "mult", data[cid]["rarity"])
        cmp.alpha_composite(old, (4 + i * (w + 4), 4))
        cmp.alpha_composite(arts[NEW[i][0]], (4 + i * (w + 4), 4 + h + 4))
    for i, cid in enumerate(risk):
        old, _ = md.render("B", cid, "risk", data[cid]["rarity"])
        cmp.alpha_composite(old, (4 + i * (w + 4), 4 + 2 * (h + 4)))
    cmp.alpha_composite(arts["skull"], (4 + 3 * (w + 4), 4 + 2 * (h + 4)))
    big(cmp, 5).save(os.path.join(OUT, "comparacion.png"))
    # Sobre el inventario real de la mesa (fondo de los bocetos de formas, si existe).
    fondo = os.path.join(ROOT, "test-results", "bocetos-formas", "fondo-mesa-5.png")
    if os.path.exists(fondo):
        screen = Image.open(fondo).convert("RGBA")
        for i, cid in enumerate(["mastery_pair", "mastery_full", "skull", "mastery_generala", "mastery_poker"]):
            md.put_center(screen, arts[cid], 175 + i * 90 + 32, 787)
        screen.crop((140, 728, 640, 846)).resize((1000, 236), Image.NEAREST).save(os.path.join(OUT, "inventario-mesa.png"))
    print("ok", len(NEW), "medallas ->", OUT)


if __name__ == "__main__":
    main()
