"""Bocetos de medallas (28/11/2026): las 58 monedas pasivas en dos propuestas. Las de un uso siguen siendo monedas.

No toca assets/ ni el juego: escribe en test-results/bocetos-formas/. La silueta (y su color) dice el grupo, el metal
del borde dice la rareza (como hoy) y el dibujo de adentro dice cuál es.
  A condecoraciones: dije geométrico colgado de una cinta (30×40 px lógicos).
  B insignias: silueta con figura, sin cinta (32×36 px lógicos).
Uso: py -3.13 tools/art/bocetos-formas/medallas.py   (antes, capturas.gd para los fondos)
"""
from __future__ import annotations

import math
import os
import re
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import glifos  # noqa: E402
import stickers_formas as sf  # noqa: E402
from pixel_lib import OUTLINE, Canvas, hexc, ramp  # noqa: E402

OUT = os.path.join(ROOT, "test-results", "bocetos-formas")
RIMS = sf.sm.RIMS

# grupo: (nombre, monedas)
GROUPS = [
    ("mult", "Multiplican una combinación", ["pair_mult", "twopair_mult", "trio_mult", "straight", "full", "poker", "generala"]),
    ("pts", "Suman puntos a una combinación", ["pair_pts", "twopair_pts", "trio_pts", "straight_pts", "full_pts", "poker_pts", "generala_pts"]),
    ("num", "Premian números", ["num_1", "num_2", "num_3", "num_4", "num_5", "num_6", "sixes", "even", "odd", "aces", "lucky_number", "full_moon"]),
    ("dice", "Materiales y gemas", ["metal", "elemental", "gems", "tempered_gem", "jeweler", "iron_forge", "copper_wire", "gold_fever", "wood_quebracho"]),
    ("rule", "Cambian una regla", ["straight4", "wildcard", "free_reroll", "pair_double", "all_seeing_eye"]),
    ("roll", "Tiradas y manos", ["first_roll", "served", "unused_rolls", "last_roll", "second_hand", "reserve_roll", "extra_roll_perm", "extra_hand", "instant"]),
    ("grow", "Crecen o se gastan", ["veteran", "accumulated", "streak", "bosshunter", "spent", "orbit"]),
    ("bonus", "Bono según lo que tenés", ["flat_mult", "thermos", "collection", "level_veteran", "leftovers", "interest", "long_brew", "yerba", "eternal_brewer"]),
    ("money", "Plata, tienda y bolsillos", ["gold", "collector", "discount", "free_renewal", "vendor_gift", "pocket", "pocket_small", "napa"]),
    # Segunda tanda (30/11/2026): grupos nuevos, solo en el juego B.
    ("elem", "Un elemento puntual", ["fire_brazier", "water_sudestada", "earth_terruno", "wind_pampero", "electric_storm"]),
    ("boss", "Contra los jefes", ["fans", "counterpower"]),
    ("risk", "Riesgo: más poder con costo", ["on_credit", "all_or_nothing", "the_house", "skull"]),
    ("iconic", "Icónicas, una por vaso", ["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"]),
    # Sinergias (tema 7, 01/12/2026).
    ("syn", "Potencian las sinergias", ["syn_affinity", "syn_forge", "syn_cable", "syn_goldsmith", "syn_carpenter", "syn_stove",
                                        "syn_cistern", "syn_rod", "syn_furrow", "syn_whirl", "syn_chain", "syn_alchemist"]),
    # Maestría (tema 8, 02/12/2026): una por grupo, a los 50 usos.
    ("mastery", "Maestría de un grupo", ["mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full",
                                         "mastery_poker", "mastery_generala"]),
]
COMBO = {"pair": "pair", "twopair": "twopair", "trio": "trio", "straight": "straight", "full": "full", "poker": "poker", "generala": "generala"}
ENAMEL = {
    "mult": ramp("3a0a10", "6e1220", "a81a2a", "d43440", "ff7a78"),
    "pts": ramp("081838", "10306c", "1856a8", "2a80d4", "78bcf4"),
    "num": ramp("7a5230", "bc9864", "e6d0a0", "f8eac6", "fffaea"),
    "dice": ramp("04201e", "083c3a", "0e5c58", "188078", "5cc4b4"),
    "rule": ramp("07070e", "0e0e1e", "1a1a34", "2c2c50", "54548c"),
    "roll": ramp("3c1404", "6c2806", "a4440a", "d06014", "ffa850"),
    "grow": ramp("08240e", "0e3e18", "186228", "288a34", "76cc6c"),
    "bonus": ramp("2e0822", "540e3a", "82185a", "b03080", "ec7cbc"),
    "money": ramp("2e1c04", "4e3208", "745010", "9a6e1c", "d8aa48"),
    "elem": ramp("101820", "1c2c3c", "2c4458", "40607a", "7c9cb8"),
    "boss": ramp("0a2038", "143a60", "205c8c", "3a84b8", "8cc4ec"),
    "risk": ramp("0c0c0c", "1a1a1a", "2a2a2a", "3e3e3e", "6a6a6a"),
    "iconic": ramp("1c4c78", "3476a8", "5aa0d0", "86c4ea", "c4e6fa"),
    "syn": ramp("1a0c2c", "2e1650", "48247a", "6a3aa8", "b48ae8"),
    "mastery": ramp("1e1804", "3a300a", "5a4c12", "84721e", "d0bc5c"),
}
ACCENT = {"r": (hexc("ff8a70"), hexc("e0383c"), hexc("8c1420")), "b": (hexc("a8d4ff"), hexc("3c8ce4"), hexc("1c4690")),
          "g": (hexc("b4f09c"), hexc("4cb84c"), hexc("1c6a30")), "y": (hexc("fff4a8"), hexc("f0c040"), hexc("a86e14")),
          "s": (hexc("f4f8ff"), hexc("a8b4c8"), hexc("5c6880")), "t": (hexc("c0fff0"), hexc("48c8b8"), hexc("16706c")),
          "n": (hexc("ffc888"), hexc("d87830"), hexc("84380e")), "#": (hexc("ffffff"), hexc("fff0cc"), hexc("c8a46c")),
          "w": (hexc("ffffff"), hexc("ffffff"), hexc("ffffff"))}
HOLE = hexc("2a1610")


# ---------------------------------------------------------------- siluetas
def ngon(n, r, phase=-90.0, sy=1.0):
    return [(math.cos(math.radians(phase + i * 360 / n)) * r, math.sin(math.radians(phase + i * 360 / n)) * r * sy) for i in range(n)]


def starpts(n, ro, ri, phase=-90.0):
    return [(math.cos(math.radians(phase + i * 180 / n)) * (ro if i % 2 == 0 else ri),
             math.sin(math.radians(phase + i * 180 / n)) * (ro if i % 2 == 0 else ri)) for i in range(n * 2)]


def multi(*fns):
    def fn(d, P):
        for f in fns:
            f(d, P)
    return fn


def disc_at(x, y, r):
    return lambda d, P: d.ellipse([P(x - r, y - r), P(x + r, y + r)], fill=255)


def rect_at(x0, y0, x1, y1, r=0):
    return lambda d, P: d.rounded_rectangle([P(x0, y0), P(x1, y1)], radius=r * sf.SS, fill=255)


def rosette(n, base, bump):
    return multi(disc_at(0, 0, base), *[disc_at(math.cos(i * math.tau / n - math.pi / 2) * base, math.sin(i * math.tau / n - math.pi / 2) * base, bump) for i in range(n)])


def ticket(x, y, bite):
    """Rectángulo apaisado con las cuatro puntas mordidas."""
    def fn(d, P):
        d.rectangle([P(-x, -y), P(x, y)], fill=255)
        for sx in (-x, x):
            for sy in (-y, y):
                d.ellipse([P(sx - bite, sy - bite), P(sx + bite, sy + bite)], fill=0)
    return fn


# A: dijes de 28×28 aprox. (nombre, silueta, corrimiento del dibujo)
SHAPES_A = {
    "mult": ("Estrella de ocho puntas", sf.poly(starpts(8, 15.2, 12.2)), (0, 0)),
    "pts": ("Medalla redonda", sf.ellipse(28, 28), (0, 0)),
    "num": ("Cuadrada (como un dado)", sf.rrect(26, 26, 3.5), (0, 0)),
    "dice": ("Hexágono", sf.poly([(0, -15), (13.8, -8.2), (13.8, 8.2), (0, 15), (-13.8, 8.2), (-13.8, -8.2)]), (0, 0)),
    "rule": ("Cruz", multi(rect_at(-8.5, -15, 8.5, 14.6, 1.5), rect_at(-15, -8.5, 14.6, 8.5, 1.5)), (0, 0)),
    "roll": ("Escudo", sf.poly([(-13, -13), (13, -13), (13, 3), (7, 11), (0, 14.5), (-7, 11), (-13, 3)], 1.5), (0, -1)),
    "grow": ("Roseta festoneada", rosette(10, 11.0, 3.8), (0, 0)),
    "bonus": ("Gota", multi(disc_at(0, 2, 12.4), sf.poly([(0, -15.5), (10.6, -4.5), (-10.6, -4.5)])), (0, 1)),
    "money": ("Billete de puntas mordidas", ticket(14.6, 12.0, 5.2), (0, 0)),
}
# B: insignias de hasta 30×34 (sin cinta)
SHAPES_B = {
    "mult": ("Estallido", sf.poly(starpts(12, 15.8, 12.6)), (0, 0)),
    "pts": ("Escudo", sf.poly([(-14, -14), (0, -16), (14, -14), (14, 3), (8, 12), (0, 16.5), (-8, 12), (-14, 3)], 1.2), (0, -1)),
    "num": ("Dado de canto", sf.poly([(0, -16.5), (14.5, -9), (14.5, 9), (0, 16.5), (-14.5, 9), (-14.5, -9)], 3.5), (0, 0)),
    "dice": ("Gema tallada", sf.poly([(-9, -14), (9, -14), (15, -5), (0, 17), (-15, -5)], 0.8), (0, -3)),
    "rule": ("Pergamino", multi(rect_at(-12.5, -13, 12.5, 13, 0), rect_at(-15, -16, 15, -9.5, 3.2), rect_at(-15, 9.5, 15, 16, 3.2)), (0, 0)),
    "roll": ("Cubilete", sf.poly([(-15, -15.5), (15, -15.5), (15, -10), (12.5, -10), (10.5, 15.5), (-10.5, 15.5), (-12.5, -10), (-15, -10)], 1.2), (0, 1)),
    "grow": ("Flecha hacia arriba", sf.poly([(0, -17), (15, -3), (12, -3), (12, 15), (-12, 15), (-12, -3), (-15, -3)], 1.0), (0, 2)),
    "bonus": ("Trébol", multi(disc_at(0, -7.1, 8.5), disc_at(-7.1, 0, 8.5), disc_at(7.1, 0, 8.5), disc_at(0, 7.1, 8.5), rect_at(-7.5, -7.5, 7.5, 7.5)), (0, 0)),
    "money": ("Bolsa de plata", multi(disc_at(0, 4, 12.6), rect_at(-12.4, 2, 12.4, 11, 4), sf.poly([(-8, -16), (-3, -13.5), (0, -16.5), (3, -13.5), (8, -16), (4.5, -9), (-4.5, -9)]), rect_at(-6.5, -11, 6.5, -6, 1)), (0, 4)),
    "elem": ("Orbe", sf.ellipse(31, 31), (0, 0)),
    "boss": ("Chapa octogonal", sf.poly(ngon(8, 16.6, -90 + 22.5), 1.0), (0, 0)),
    "risk": ("Rombo de naipe", sf.poly([(0, -17.5), (15.8, 0), (0, 17.5), (-15.8, 0)], 1.5), (0, 0)),
    "iconic": ("Sol de Mayo", sf.poly(starpts(16, 16.6, 13.4)), (0, 0)),
    "syn": ("Hexágono de canto", sf.poly(ngon(6, 16.6, -90), 1.2), (0, 0)),
    "mastery": ("Escarapela", rosette(14, 12.2, 3.6), (0, 0)),
}
CELLS = {"A": (30, 41), "B": (32, 36)}


def catalog():
    src = open(os.path.join(ROOT, "scripts", "coins.gd"), encoding="utf-8").read()
    rows = re.findall(r'^\s*"(\w+)": \{"code": "([CU]\d+)", "name": "([^"]+)", "description": "([^"]+)", "rarity": "(\w+)"', src, re.M)
    return {r[0]: {"code": r[1], "name": r[2], "description": r[3], "rarity": r[4]} for r in rows}


def mask_at(w, h, cx, cy, fn):
    size = 48
    m = sf.mask_from(size, fn)
    out = np.zeros((h, w), bool)
    ys, xs = np.nonzero(m)
    xs, ys = xs - size // 2 + cx, ys - size // 2 + cy
    assert xs.min() >= 0 and ys.min() >= 0 and xs.max() < w and ys.max() < h, (w, h, xs.min(), xs.max(), ys.min(), ys.max())
    out[ys, xs] = True
    return out


def paint_body(cv, mask, metal, enamel, group):
    """Borde de metal (rareza) y campo esmaltado (grupo), con luz arriba a la izquierda."""
    depth = ndimage.distance_transform_edt(np.pad(mask, 2))[2:-2, 2:-2]
    smooth = ndimage.gaussian_filter(depth, 1.0)
    gy, gx = np.gradient(smooth)
    tmap = (gx + gy) / (np.hypot(gx, gy) + 1e-6)
    ys, xs = np.nonzero(mask)
    cx, cy = xs.mean() + .5, ys.mean() + .5
    for y, x in zip(ys, xs):
        d, t = depth[y, x], tmap[y, x]
        if d <= 1.0:
            c = OUTLINE
        elif d <= 3.0:
            c = metal[6] if t > 1.25 else metal[5] if t > .6 else metal[4] if t > 0 else metal[3] if t > -.7 else metal[2]
        elif d <= 4.0:
            c = metal[0] if t > 0 else metal[1]
        else:
            s = (x + .5 - cx + y + .5 - cy) / 16
            c = enamel[2]
            if s > .42:
                c = enamel[1]
            elif s < -.45:
                c = enamel[3]
            if d <= 5.0 and t > .3:
                c = enamel[1]
            elif d <= 5.0 and t < -.9:
                c = enamel[4]
        cv.put(int(x), int(y), c)
    return depth


def paint_glyph(cv, g, cx, cy, group):
    rows = g.rows()
    inked = [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c != "."]
    x0, x1 = min(p[0] for p in inked), max(p[0] for p in inked)
    y0, y1 = min(p[1] for p in inked), max(p[1] for p in inked)
    ox = int(math.floor(cx - (x1 - x0 + 1) / 2 + .5)) - x0
    oy = int(math.floor(cy - (y1 - y0 + 1) / 2 + .5)) - y0
    ink = set(inked)
    for x, y in inked:  # contorno
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + a, y + b) not in ink:
                cv.put(ox + x + a, oy + y + b, OUTLINE)
    for x, y in inked:
        c = rows[y][x]
        if c == "o":
            col = HOLE
        else:
            hi, mid, low = ACCENT[c]
            col = mid
            same = (c, "o")  # un punto del dado no corta el relieve
            up = y > 0 and rows[y - 1][x] in same
            left = x > 0 and rows[y][x - 1] in same
            down = y + 1 < len(rows) and rows[y + 1][x] in same
            right = x + 1 < len(rows[0]) and rows[y][x + 1] in same
            if not up or not left:
                col = hi
            if (not down or not right) and up and left:
                col = low
        cv.put(ox + x, oy + y, col)
    return [(ox + x, oy + y) for x, y in inked]


def ribbon(cv, group, metal, mask):
    """Cinta con barrita de metal arriba; los colores repiten el grupo."""
    e = ENAMEL[group]
    stripe = hexc("f4e8c8") if group != "num" else hexc("8c1c2e")
    for y in range(2, 15):
        half = 8 - max(0, y - 11)
        for x in range(15 - half, 15 + half):
            rel = x - (15 - half)
            width = half * 2
            c = e[3] if rel < width // 2 else e[2]
            if rel in (3, width - 4):
                c = stripe
            if rel == 0 or rel == width - 1:
                c = OUTLINE
            if y in (3, 4) and c != OUTLINE:
                c = e[1] if c != stripe else hexc("c8b088")
            cv.put(x, y, c)
    for x in range(5, 25):
        for y in range(0, 4):
            edge = x in (5, 24) or y in (0, 3)
            cv.put(x, y, OUTLINE if edge else metal[5] if y == 1 else metal[3])


def combo_key(cid):
    base = cid.replace("_pts", "").replace("_mult", "")
    return base if base in COMBO else cid


def render(prop, cid, group, rarity):
    w, h = CELLS[prop]
    cv = Canvas(w, h)
    metal = RIMS[rarity]
    shapes = SHAPES_A if prop == "A" else SHAPES_B
    _, fn, off = shapes[group]
    cx, cy = (15, 25) if prop == "A" else (16, 18)
    mask = mask_at(w, h, cx, cy, fn)
    if prop == "A":
        ribbon(cv, group, metal, mask)
    depth = paint_body(cv, mask, metal, ENAMEL[group], group)
    store = glifos.A if prop == "A" else glifos.B
    g = store[combo_key(cid)]()
    pixels = paint_glyph(cv, g, cx + off[0], cy + off[1], group)
    if prop == "A":  # argolla que une la cinta con el dije
        top = int(np.nonzero(mask[:, cx])[0].min())
        for y in range(top - 2, top + 1):
            for x in range(cx - 3, cx + 3):
                edge = y == top - 2 or x in (cx - 3, cx + 2)
                if (x, y) not in pixels:
                    cv.put(x, y, OUTLINE if edge else metal[5] if x < cx else metal[3])
    over = sum(1 for x, y in pixels if not (0 <= x < w and 0 <= y < h) or depth[y, x] <= 2.0)
    for x, y, c in ((-8, -7, 6), (-7, -8, 6)):  # destello en el borde
        px, py = cx + x, cy + y
        if 0 <= px < w and 0 <= py < h and mask[py, px] and 1.0 < depth[py, px] <= 3.0:
            cv.put(px, py, metal[c])
    return cv.image(), over


# ---------------------------------------------------------------- inventario sobre capturas reales
SETS = {"1": ["pair_mult", "full_pts", "num_6", "veteran", "gold"], "2": ["gems", "straight4", "first_roll", "thermos", "trio_mult"],
        "7": ["generala", "poker_pts", "odd", "wildcard", "extra_hand", "pocket", "collection"]}


def x2(img):
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


def put_center(screen, art, cx, cy):
    big = x2(art)
    box = big.getbbox()
    screen.alpha_composite(big, (int(round((cx - (box[0] + box[2]) / 2) / 2) * 2), int(round((cy - (box[1] + box[3]) / 2) / 2) * 2)))


def inventory(prop, medals):
    for key, ids in SETS.items():
        count = len(ids)
        if count == 5:
            screen = Image.open(os.path.join(OUT, "fondo-mesa-5.png")).convert("RGBA")
            step = min(90.0, 740.0 / count)
            for i, cid in enumerate(ids):
                put_center(screen, medals[cid], 175 + i * step + 32, 787)
            screen.save(os.path.join(OUT, f"inv-mesa-{prop}-{key}.png"))
            c = screen.crop((0, 728, 1440, 846))
            c.crop((140, 0, 640, 118)).resize((1000, 236), Image.NEAREST).save(os.path.join(OUT, f"inv-mesa-{prop}-{key}-zoom.png"))
        screen = Image.open(os.path.join(OUT, f"fondo-tienda-{count}.png")).convert("RGBA")
        step = min(78.0, 400.0 / count)
        for i, cid in enumerate(ids):
            put_center(screen, medals[cid], 785 + i * step + 31, 836)
        screen.save(os.path.join(OUT, f"inv-tienda-{prop}-{key}.png"))
        screen.crop((760, 782, 1340, 892)).resize((1740, 330), Image.NEAREST).save(os.path.join(OUT, f"inv-tienda-{prop}-{key}-zoom.png"))


def main():
    os.makedirs(os.path.join(OUT, "medallas"), exist_ok=True)
    data = catalog()
    passives = [c for c, d in data.items() if d["code"].startswith("C")]
    grouped = [c for _, _, ids in GROUPS for c in ids]
    assert sorted(grouped) == sorted(passives), (set(passives) ^ set(grouped))
    for prop in ("A", "B"):
        medals = {}
        for group, _, ids in GROUPS:
            for cid in ids:
                medals[cid], over = render(prop, cid, group, data[cid]["rarity"])
                medals[cid].save(os.path.join(OUT, "medallas", f"{prop}-{cid}.png"))
                if over > 6:
                    print(f"{prop} {cid}: {over} px del dibujo sobre el borde")
        w, h = CELLS[prop]
        cols = max(len(ids) for _, _, ids in GROUPS)
        sheet = Image.new("RGBA", (cols * (w + 4) + 4, len(GROUPS) * (h + 4) + 4), (22, 32, 64, 255))
        for row, (_, _, ids) in enumerate(GROUPS):
            for i, cid in enumerate(ids):
                sheet.alpha_composite(medals[cid], (4 + i * (w + 4), 4 + row * (h + 4)))
        sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(os.path.join(OUT, f"medallas-{prop}-hoja.png"))
        inventory(prop, medals)
    print("ok", len(grouped), "medallas × 2")


if __name__ == "__main__":
    main()
