"""Bocetos de la segunda tanda de medallas y monedas (30/11/2026): test-results/bocetos-tanda2/.

Cada medalla nueva se dibuja con su grupo (silueta y esmalte) y su rareza (metal del borde), al lado de las medallas viejas
del mismo grupo para comparar. Las monedas de un uso nuevas salen en ficha esmaltada, como las demás.
Uso: py -3.13 tools/art/bocetos-formas/bocetos_tanda2.py   (después de make_medallas_v1.py y make_coins_v4.py)
"""
from __future__ import annotations

import json
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import medallas as md  # noqa: E402

OUT = os.path.join(ROOT, "test-results", "bocetos-tanda2")
NEW_MEDALS = ["fire_brazier", "water_sudestada", "earth_terruno", "wind_pampero", "electric_storm", "iron_forge", "copper_wire",
              "gold_fever", "wood_quebracho", "aces", "lucky_number", "long_brew", "yerba", "fans", "counterpower", "on_credit",
              "all_or_nothing", "napa", "eternal_brewer", "full_moon", "the_house", "orbit", "instant", "all_seeing_eye",
              "icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"]
NEW_USES = ["downpour", "clod", "file_up", "tip", "infusion", "lent_sticker", "wild_once", "double_or_nothing", "set_six", "second_chance"]
BG = (22, 32, 64, 255)
SCALE = 6


def big(img, k=SCALE):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def on_bg(img, pad=2):
    out = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), BG)
    out.alpha_composite(img, (pad, pad))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    data = md.catalog()
    group_of = {cid: (g, title) for g, title, ids in md.GROUPS for cid in ids}
    items = []
    for cid in NEW_MEDALS:
        group, title = group_of[cid]
        art, over = md.render("B", cid, group, data[cid]["rarity"])
        big(on_bg(art)).save(os.path.join(OUT, f"medalla-{cid}.png"))
        if over > 6:
            print(f"{cid}: {over} px del dibujo sobre el borde")
        items.append({"id": cid, "kind": "medalla", "group": title, **data[cid]})
    # Una fila por grupo con medallas nuevas: primero las viejas del grupo (chicas), después las nuevas.
    for group, title, ids in md.GROUPS:
        if not any(cid in NEW_MEDALS for cid in ids):
            continue
        w, h = md.CELLS["B"]
        row = Image.new("RGBA", (len(ids) * (w + 4) + 4, h + 8), BG)
        for i, cid in enumerate(ids):
            art, _ = md.render("B", cid, group, data[cid]["rarity"])
            row.alpha_composite(art, (4 + i * (w + 4), 4))
        big(row, 4).save(os.path.join(OUT, f"grupo-{group}.png"))
    # Monedas de un uso: se recortan de la hoja ya generada.
    sheet = Image.open(os.path.join(ROOT, "assets", "art", "pixel-v3", "coins-v4.png")).convert("RGBA")
    order = [cid for cid, d in data.items() if d["code"].startswith("U") or int(d["code"][1:]) <= 57]
    for cid in NEW_USES:
        i = order.index(cid)
        cell = sheet.crop(((i % 11) * 32, (i // 11) * 32, (i % 11) * 32 + 32, (i // 11) * 32 + 32))
        big(on_bg(cell)).save(os.path.join(OUT, f"moneda-{cid}.png"))
        items.append({"id": cid, "kind": "moneda", "group": "Un uso", **data[cid]})
    json.dump(items, open(os.path.join(OUT, "items.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok", len(items), "piezas ->", OUT)


if __name__ == "__main__":
    main()
