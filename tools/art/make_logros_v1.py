"""Hoja de los logros (tema 4, 30/11/2026): assets/art/pixel-v3/logros-v1.png.

Un logro es una medalla «insignia» (el mismo dibujo que medallas-v1) con borde de oro y colgada de una cinta celeste y
blanca, para que no se confunda con las medallas que se compran. Cada logro toma la silueta y el dibujo de la medalla
con la que tiene que ver (el de cada nivel completo, el de la legendaria que desbloquea; La Semilla, el de su
icónica); los de nivel llevan el número. Celdas de 32×46 px lógicos, 10 columnas, en el orden de Achievements.ids().
Uso: py -3.13 tools/art/make_logros_v1.py
Una prueba compara el orden con AchievementArt.IDS: un logro nuevo hace fallar la suite hasta que tenga celda.
"""
from __future__ import annotations

import os
import re
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "bocetos-formas"))
import glifos  # noqa: E402
import medallas as md  # noqa: E402

OUT = os.path.join(ROOT, "assets", "art", "pixel-v3", "logros-v1.png")
COLUMNS = 10
CELL = (32, 46)
RIBBON_TOP = 0
MEDAL_Y = 10

# Logro -> medalla de la que toma silueta y dibujo.
BORROW = {
    "tutorial_completed": "vendor_gift",
    "atheist": "extra_hand",
    "level_1_bosses": "napa", "level_2_bosses": "eternal_brewer", "level_3_bosses": "full_moon", "level_4_bosses": "the_house",
    "level_5_bosses": "orbit", "level_6_bosses": "instant", "level_7_bosses": "all_seeing_eye",
    "all_bosses": "bosshunter",
    "seed_classic": "icon_debut", "seed_elements": "icon_elements", "seed_materials": "icon_materials",
    "seed_electrician": "icon_electrician", "seed_mixed": "icon_mixed",
    "five_fire": "fire_brazier", "five_water": "water_sudestada", "five_electricity": "electric_storm",
    "five_earth": "earth_terruno", "five_wind": "wind_pampero",
    "five_steel": "iron_forge", "five_copper": "copper_wire", "five_gold": "gold_fever", "five_wood": "wood_quebracho",
    "sixes_generala": "sixes", "served_generala": "served", "full_notebook": "collection",
    # Sinergias (tema 7): cada logro muestra la medalla que desbloquea.
    "synergy_first": "syn_affinity", "synergy_steel": "syn_forge", "synergy_copper": "syn_cable", "synergy_gold": "syn_goldsmith",
    "synergy_wood": "syn_carpenter", "synergy_fire": "syn_stove", "synergy_water": "syn_cistern", "synergy_electricity": "syn_rod",
    "synergy_earth": "syn_furrow", "synergy_wind": "syn_whirl", "synergy_three": "syn_chain", "synergy_all": "syn_alchemist",
    # Maestría (tema 8): cada logro muestra la medalla que desbloquea; Maestro, la estrella de la generala en escarapela;
    # Duro de matar y Siete vidas, la calavera.
    "mastery_pair": "mastery_pair", "mastery_twopair": "mastery_twopair", "mastery_trio": "mastery_trio",
    "mastery_straight": "mastery_straight", "mastery_full": "mastery_full", "mastery_poker": "mastery_poker",
    "mastery_generala": "mastery_generala", "mastery_all": "generala", "losses_10": "skull", "skull_7": "skull",
}
# Logros que toman la silueta de otro grupo (no el de la medalla prestada).
GROUP_OVERRIDE = {"mastery_all": "mastery"}
LEVELS = {"level_3": "3", "level_5": "5", "level_7": "7", "endless_14": "14", "endless_21": "21"}

CELESTE = [md.hexc("3a6ea0"), md.hexc("74acdf"), md.hexc("a8d0f0")]
WHITE = [md.hexc("c8c8c8"), md.hexc("f4f4f4"), md.hexc("ffffff")]


def achievement_ids():
    src = open(os.path.join(ROOT, "scripts", "achievements.gd"), encoding="utf-8").read()
    data = re.findall(r'^\t"(\w+)": \{"name": "[^"]+", "text": "[^"]+", "group": "(\w+)"', src, re.M)
    groups = [g for g in re.findall(r'\["(\w+)", "[^"]+"\]', src.split("const GROUPS := ")[1].split("\n")[0])]
    return [cid for g in groups for cid, group in data if group == g]


def register_level_glyphs():
    for cid, digit in LEVELS.items():
        def make(digit=digit):
            g = glifos.G(17, 17)
            if len(digit) == 1: g.text(3, 1, digit, "#", 2)
            else: g.text(3, 5, digit, "#", 1)  # dos cifras (niveles 14 y 21): a escala 1
            return g
        glifos.B[cid] = make


def ribbon():
    """Cinta celeste, blanca y celeste que baja detrás de la medalla."""
    img = Image.new("RGBA", CELL, (0, 0, 0, 0))
    x0, w, h = 10, 12, 16
    for y in range(h):
        for x in range(-1, w + 1):
            if x in (-1, w) or y == 0:
                color = md.OUTLINE
            else:
                stripe = CELESTE if x < 4 or x >= 8 else WHITE
                color = stripe[2] if x in (0, 4, 8) else stripe[0] if x in (3, 7, 11) else stripe[1]
            img.putpixel((x0 + x, RIBBON_TOP + y), color + (255,))
    return img


def main():
    register_level_glyphs()
    ids = achievement_ids()
    missing = [cid for cid in ids if cid not in BORROW and cid not in LEVELS]
    assert not missing, f"logros sin dibujo: {missing}"
    group_of = {cid: group for group, _, members in md.GROUPS for cid in members}
    w, h = CELL
    sheet = Image.new("RGBA", (COLUMNS * w, ((len(ids) + COLUMNS - 1) // COLUMNS) * h), (0, 0, 0, 0))
    band = ribbon()
    for i, cid in enumerate(ids):
        source = BORROW.get(cid, cid)
        group = "grow" if cid in LEVELS else GROUP_OVERRIDE.get(cid, group_of[source])
        art, _ = md.render("B", source, group, "legendary")
        cell = band.copy()
        cell.alpha_composite(art, (0, MEDAL_Y))
        sheet.alpha_composite(cell, ((i % COLUMNS) * w, (i // COLUMNS) * h))
    sheet.save(OUT)
    print(len(ids), "logros ->", OUT, sheet.size)
    print("IDS:", ", ".join(f'"{i}"' for i in ids))


if __name__ == "__main__":
    main()
