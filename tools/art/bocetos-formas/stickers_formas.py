"""Bocetos de stickers con formas distintas (28/11/2026). No toca assets/ ni el juego: escribe en test-results/bocetos-formas/.

Se conserva todo el sticker aprobado (color por categoría, rayos, dados, borde de vinilo hasta el nivel 9 y aro dorado
desde el 10) y su lugar y giro en el termo. Solo cambia la silueta. Tres propuestas: A clásicas, B con onda y
C troqueladas (el borde sigue al dibujo).
Uso: py -3.13 tools/art/bocetos-formas/stickers_formas.py   (antes, capturas.gd para los fondos)
"""
from __future__ import annotations

import importlib.util
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
from pixel_lib import OUTLINE, Canvas  # noqa: E402

spec = importlib.util.spec_from_file_location("sm", os.path.join(ROOT, "tools", "art", "bocetos-arte", "make_bocetos_stickers_monedas.py"))
sm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sm)

OUT = os.path.join(ROOT, "test-results", "bocetos-formas")
IV, GOLD7, PIP, PIP_LOW = sm.IV, sm.GOLD7, sm.PIP, sm.PIP_LOW
IDS = list(sm.STICKERS)
NAMES = sm.STICKER_NAMES
BIG_CELL, SMALL_CELL = 64, 31
SS = 8  # supermuestreo de las siluetas


# ---------------------------------------------------------------- siluetas (en píxeles lógicos, centradas en 0,0)
def mask_from(size, draw_fn):
    im = Image.new("L", (size * SS, size * SS), 0)
    d = ImageDraw.Draw(im)
    c = size / 2

    def P(x, y):
        return ((c + x) * SS, (c + y) * SS)

    draw_fn(d, P)
    a = np.array(im, float).reshape(size, SS, size, SS).mean(axis=(1, 3))
    return a >= 127.5


def ellipse(w, h):
    return lambda d, P: d.ellipse([P(-w / 2, -h / 2), P(w / 2, h / 2)], fill=255)


def rrect(w, h, r):
    return lambda d, P: d.rounded_rectangle([P(-w / 2, -h / 2), P(w / 2, h / 2)], radius=r * SS, fill=255)


def poly(pts, round_r=0.0):
    """Polígono; con round_r, esquinas redondeadas (apertura morfológica sobre el dibujo ampliado)."""
    def fn(d, P):
        if not round_r:
            d.polygon([P(*p) for p in pts], fill=255)
            return
        im = Image.new("L", d.im.size, 0)
        ImageDraw.Draw(im).polygon([P(*p) for p in pts], fill=255)
        a = np.array(im) > 0
        r = round_r * SS
        core = ndimage.distance_transform_edt(a) > r
        rounded = ndimage.distance_transform_edt(~core) <= r
        d.bitmap((0, 0), Image.fromarray((rounded * 255).astype("uint8")), fill=255)
    return fn


def burst(n, outer, inner, round_r=0.0, phase=-90.0):
    pts = []
    for i in range(n * 2):
        a = math.radians(phase + i * 180 / n)
        r = outer if i % 2 == 0 else inner
        pts.append((math.cos(a) * r, math.sin(a) * r))
    return poly(pts, round_r)


def notched(w, h, notch):
    """Banderín: puntas cortadas en V a los dos costados."""
    x, y = w / 2, h / 2
    return poly([(-x, -y), (x, -y), (x - notch, 0), (x, y), (-x, y), (-x + notch, 0)], 1.2)


# Cada forma: (nombre, silueta grande, silueta chica, corrimiento del dibujo grande, corrimiento chico)
SHAPES = {
    "A": {
        "pair_loose": ("Óvalo", ellipse(54, 41), ellipse(23, 15.4), (0, 0), (0, 0)),
        "trio": ("Redondo", ellipse(51, 51), ellipse(19, 19), (0, 0), (0, 0)),
        "straight": ("Cuadrado liso", rrect(44, 44, 4), rrect(17, 17, 1.6), (0, 0), (0, 0)),
        "full": ("Rectángulo apaisado", rrect(52, 40, 5), rrect(22, 15, 1.6), (0, 0), (0, 0)),
        "poker": ("Hexágono", poly([(-28, 0), (-15, -24), (15, -24), (28, 0), (15, 24), (-15, 24)], 2.5),
                  poly([(-12.4, 0), (-6, -8.6), (6, -8.6), (12.4, 0), (6, 8.6), (-6, 8.6)], 0.0), (0, 0), (0, 0)),
        "generala": ("Estallido", burst(14, 29, 24.5, 0.6), burst(8, 12, 8.4, 0.0), (0, 0), (0, 0)),
    },
    "B": {
        "pair_loose": ("Pastilla", rrect(54, 36, 18), rrect(23, 13.6, 6.8), (0, 0), (0, 0)),
        "trio": ("Triángulo", poly([(-34, -23), (34, -23), (0, 36)], 7), poly([(-12.5, -8), (12.5, -8), (0, 13.5)], 2.2), (0, -3), (0, -1)),
        "straight": ("Rampa", poly([(-23, -8), (23, -27), (23, 22), (-23, 22)], 5), poly([(-9.5, -4), (9.5, -10.5), (9.5, 9), (-9.5, 9)], 2), (0, 0), (0, 0)),
        "full": ("Banderín", notched(60, 40, 7), notched(23, 15, 3.4), (0, 0), (0, 0)),
        "poker": ("Escudo", poly([(-24, -24), (24, -24), (24, 8), (0, 31), (-24, 8)], 5), poly([(-9.5, -9.5), (9.5, -9.5), (9.5, 4), (0, 12), (-9.5, 4)], 1.5), (0, -1), (0, 0)),
        "generala": ("Estrella", burst(5, 33, 21, 2.0), burst(5, 13, 7.8, 0.0), (0, 1), (0, 0)),
    },
}
C_NAMES = {"pair_loose": "Troquel de dos dados", "trio": "Troquel en trébol", "straight": "Troquel en escalera",
           "full": "Troquel en pila", "poker": "Troquel en cuatro", "generala": "Troquel con destellos"}


def composition(sid, size, cell, off):
    """Máscara de los dados (sin sombra) centrada en una celda de lado `cell`."""
    probe = Canvas(size, size, (0, 0, 0))
    probe.a[..., 3] = 0
    keep = sm.FIELD["r"]
    sm.FIELD["r"] = -1
    (sm.sticker_dice_big if size > 19 else sm.sticker_dice_small)(probe, sid, (0, 0, 0))
    sm.FIELD["r"] = keep
    m = np.zeros((cell, cell), bool)
    o = (cell - size) // 2
    m[o:o + size, o:o + size] = probe.a[..., 3] > 0
    return np.roll(m, (off[1], off[0]), axis=(0, 1))


def die_cut(sid, big):
    """C: la silueta es el dibujo engordado y alisado, como una calcomanía troquelada."""
    cell = BIG_CELL if big else SMALL_CELL
    m = composition(sid, sm.BIG if big else 19, cell, (0, 0))
    grow, close = (9.6, 6.0) if big else (4.0, 2.0)
    wide = ndimage.distance_transform_edt(~m) <= grow + close
    m2 = ndimage.distance_transform_edt(wide) > close
    return ndimage.binary_fill_holes(m2)


def shape_of(prop, sid, big):
    if prop == "C":
        return die_cut(sid, big), (0, 0)
    entry = SHAPES[prop][sid]
    return mask_from(BIG_CELL if big else SMALL_CELL, entry[1] if big else entry[2]), entry[3 if big else 4]


def render(prop, sid, big, gold):
    cell = BIG_CELL if big else SMALL_CELL
    size = sm.BIG if big else 19
    mask, off = shape_of(prop, sid, big)
    depth = ndimage.distance_transform_edt(np.pad(mask, 2))[2:-2, 2:-2]
    smooth = ndimage.gaussian_filter(depth, 2.0 if big else 0.9)
    gy, gx = np.gradient(smooth)
    norm = np.hypot(gx, gy) + 1e-6
    tmap = (gx + gy) / norm  # gradiente hacia adentro: positivo = borde de arriba/izquierda
    if big:
        rim, seam = (4.7, 6.0) if gold else (4.4, 5.6)
        if prop == "C":
            rim, seam = rim - 1.0, seam - 1.0
    else:
        rim = seam = 2.0 if prop != "C" else 1.9
    fr = sm.category_ramp(sm.STICKERS[sid])
    cv = Canvas(cell, cell)
    ys, xs = np.nonzero(mask)
    cx, cy = (xs.min() + xs.max() + 1) / 2, (ys.min() + ys.max() + 1) / 2
    radius = max(xs.max() - xs.min(), ys.max() - ys.min()) / 2 - seam + 1
    field = mask & (depth > seam)
    for y, x in zip(ys, xs):
        d, t = depth[y, x], tmap[y, x]
        dx, dy = x + .5 - cx, y + .5 - cy
        if d <= 1.0:
            c = OUTLINE
        elif d <= rim:
            if gold:
                c = GOLD7[6] if t > 1.3 else GOLD7[5] if t > .6 else GOLD7[4] if t > 0 else GOLD7[3] if t > -.6 else GOLD7[2]
            else:
                c = IV[4] if t > .72 else IV[3] if t > -.05 else IV[2] if t > -.62 else IV[1]
        elif d <= seam:
            c = GOLD7[0] if gold else fr[0]
        else:
            c = sm.rays(fr, dx, dy, math.hypot(dx, dy), 16 if big and not gold else 8, radius)
            if big and not gold and d <= seam + 1.2:
                c = fr[1] if t > 0 else fr[3]
        cv.put(int(x), int(y), c)

    if gold and big:  # perlas del aro, repartidas parejas por el contorno
        band = mask & (depth > 2.0) & (depth <= 3.2)
        by, bx = np.nonzero(band)
        order = np.argsort(np.arctan2(by + .5 - cy, bx + .5 - cx))
        placed = []
        for i in order:
            p = (int(bx[i]), int(by[i]))
            if all(math.hypot(p[0] - q[0], p[1] - q[1]) >= 4.6 for q in placed):
                placed.append(p)
        for px, py in placed:
            cv.put(px, py, GOLD7[1])
            cv.put(px - 1, py - 1, GOLD7[6] if tmap[py, px] > 0 else GOLD7[4])

    # dados: se dibujan en su lienzo de siempre y se pegan centrados; la sombra no pisa el aro
    layer = Canvas(size, size, fr[2])
    sm.FIELD.update(c=size / 2, r=99.0)
    (sm.sticker_dice_big if big else sm.sticker_dice_small)(layer, sid, fr[0])
    blank = Canvas(size, size, fr[2])
    changed = np.any(layer.a != blank.a, axis=2)
    solid = composition(sid, size, size, (0, 0))
    o = (cell - size) // 2
    outside = 0
    for y, x in zip(*np.nonzero(changed)):
        px, py = int(x) + o + off[0], int(y) + o + off[1]
        is_die = bool(solid[y, x])
        if not (0 <= px < cell and 0 <= py < cell):
            continue
        if field[py, px]:
            cv.put(px, py, tuple(int(v) for v in layer.a[y, x, :3]))
        elif is_die:
            outside += 1
            if mask[py, px]:
                cv.put(px, py, tuple(int(v) for v in layer.a[y, x, :3]))

    if big and not gold:  # reflejo curvo del vinilo, arriba a la izquierda
        gloss = field & (depth > seam + 1.8) & (depth <= seam + 2.9) & (tmap > 0.75)
        gys, gxs = np.nonzero(gloss)
        if len(gys):
            k = int(np.argmin(gxs + gys))
            hx, hy = gxs[k], gys[k]
            for y, x in zip(gys, gxs):
                if 2 <= math.hypot(x - hx, y - hy) <= 12 and cv.get(int(x), int(y)) not in (OUTLINE, PIP, PIP_LOW) and sum(cv.get(int(x), int(y))) < 690:
                    cv.put(int(x), int(y), fr[4])
    return cv, outside


# ---------------------------------------------------------------- termo
def snap(v: float) -> int:
    return int(math.floor(v / 2.0 + 0.5) * 2)  # como roundf de Godot (las mitades suben)


def paste_on_thermos(screen: Image.Image, origin, art: dict, cell: int, spots=None, baked=False):
    """Mismo giro, compresión por columna y sombreado que StickerArt.draw_on_thermos. Devuelve la máscara de cada uno."""
    masks = {}
    for sid, (sx, sy, deg) in (spots or sm.THERMOS_SPOTS).items():
        if sid not in art:
            continue
        rot = art[sid] if baked else sm.rotsprite(art[sid], deg)  # la hoja de hoy ya viene girada
        side = cell * 2
        top = snap(sy - side / 2)
        left0 = sx - side / 2
        layer = Image.new("RGBA", screen.size, (0, 0, 0, 0))
        for col in range(cell):
            left = left0 + col * 2.0
            x0, x1 = snap(sm.surface_x(left)), snap(sm.surface_x(left + 2.0))
            if x1 <= x0:
                continue
            ang = abs((left + 1.0 - 86.0) / 46.0)
            shade = .62 if ang > .95 else .8 if ang > .65 else 1.0
            strip = np.array(rot.crop((col, 0, col + 1, cell)).resize((x1 - x0, side), Image.NEAREST)).astype(float)
            strip[..., :3] *= shade
            layer.alpha_composite(Image.fromarray(strip.astype("uint8"), "RGBA"), (origin[0] + x0, origin[1] + top))
        screen.alpha_composite(layer)
        masks[sid] = np.array(layer)[..., 3] > 0
    return masks


def gaps(masks):
    """Separación mínima (px de pantalla) entre cada par de stickers vecinos; negativo = píxeles superpuestos."""
    keys = list(masks)
    out = {}
    for i, a in enumerate(keys):
        dist = ndimage.distance_transform_edt(~masks[a])
        for b in keys[i + 1:]:
            over = int((masks[a] & masks[b]).sum())
            g = -over if over else float(dist[masks[b]].min()) - 1
            if g < 12:
                out[(a, b)] = round(g, 1)
    return out


def fit_spots(art: dict, cell: int):
    """Corrimientos mínimos (pasos de 2 px, hasta 6) para que ninguna silueta pise a otra; devuelve lugares y corrimientos."""
    cache = {}

    def mask(sid, off):
        if (sid, off) not in cache:
            x, y, deg = sm.THERMOS_SPOTS[sid]
            blank = Image.new("RGBA", (180, 330), (0, 0, 0, 0))
            cache[sid, off] = paste_on_thermos(blank, (0, 0), {sid: art[sid]}, cell, {sid: (x + off[0], y + off[1], deg)})[sid]
        return cache[sid, off]

    steps = (-6, -4, -2, 0, 2, 4, 6)
    offsets = {sid: (0, 0) for sid in sm.THERMOS_SPOTS}

    def cost(sid, off):
        m = mask(sid, off)
        near = ndimage.binary_dilation(m)  # tocarse como hoy está bien; encimarse, no
        total = (abs(off[0]) + abs(off[1])) * 1.0
        for other, o in offsets.items():
            if other != sid:
                n = mask(other, o)
                total += 60.0 * (m & n).sum() + 0.15 * (near & n).sum()
        return total

    for _ in range(8):
        for sid in offsets:
            offsets[sid] = min(((dx, dy) for dx in steps for dy in steps), key=lambda off: cost(sid, off))
    spots = {sid: (x + offsets[sid][0], y + offsets[sid][1], deg) for sid, (x, y, deg) in sm.THERMOS_SPOTS.items()}
    return spots, {k: v for k, v in offsets.items() if v != (0, 0)}


ORIGINS = {"mesa": (1203, 168), "tienda": (65, 525)}
CROPS = {"mesa": (1196, 170, 1356, 440), "tienda": (55, 520, 215, 860)}


def main():
    os.makedirs(OUT, exist_ok=True)
    today_sheet = Image.open(os.path.join(ROOT, "assets/art/pixel-v3/stickers-termo-v4.png")).convert("RGBA")
    today_big = Image.open(os.path.join(ROOT, "assets/art/pixel-v3/stickers-grande-v4.png")).convert("RGBA")
    bg = (58, 13, 24, 255)

    def big_sheet(cells_by_row, path, side):
        w = 6 * side + 7 * 4
        img = Image.new("RGBA", (w, 2 * side + 3 * 4), bg)
        for row, cells in enumerate(cells_by_row):
            for i, c in enumerate(cells):
                img.alpha_composite(c, (4 + i * (side + 4), 4 + row * (side + 4)))
        img.resize((img.width * 4, img.height * 4), Image.NEAREST).save(path)

    def pad(c):
        out = Image.new("RGBA", (BIG_CELL, BIG_CELL), (0, 0, 0, 0))
        out.alpha_composite(c, ((BIG_CELL - c.width) // 2, (BIG_CELL - c.height) // 2))
        return out

    big_sheet([[pad(today_big.crop((i * 52, r * 52, (i + 1) * 52, (r + 1) * 52))) for i in range(6)] for r in range(2)],
              os.path.join(OUT, "stickers-hoy.png"), BIG_CELL)
    today_art = [{sid: today_sheet.crop((i * 25, r * 25, (i + 1) * 25, (r + 1) * 25)) for i, sid in enumerate(IDS)} for r in range(2)]

    sets = {"hoy": (today_art, 25)}
    for prop in ("A", "B", "C"):
        rows, small = [], []
        for gold in (False, True):
            row = []
            for sid in IDS:
                c, outside = render(prop, sid, True, gold)
                if outside:
                    print(f"{prop} {sid} grande{' oro' if gold else ''}: {outside} px de dados fuera del campo")
                row.append(c.image())
            rows.append(row)
            arts = {}
            for sid in IDS:
                c, outside = render(prop, sid, False, gold)
                if outside and not gold:
                    print(f"{prop} {sid} chico: {outside} px de dados fuera del campo")
                arts[sid] = c.image()
            small.append(arts)
        big_sheet(rows, os.path.join(OUT, f"stickers-{prop}.png"), BIG_CELL)
        sets[prop] = (small, SMALL_CELL)

    for prop, (small, cell) in sets.items():
        spots, moved = (sm.THERMOS_SPOTS, {}) if prop == "hoy" else fit_spots(small[0], cell)
        print(prop, "corrimientos:", moved)
        for where, origin in ORIGINS.items():
            for level, suffix in ((0, ""), (1, "-oro")):
                screen = Image.open(os.path.join(OUT, f"fondo-{where}.png")).convert("RGBA")
                masks = paste_on_thermos(screen, origin, small[level], cell, spots, prop == "hoy")
                if not suffix:
                    screen.save(os.path.join(OUT, f"pantalla-{where}-stickers-{prop}.png"))
                    if where == "mesa":
                        print(prop, "separaciones < 12 px:", {f"{a}/{b}": g for (a, b), g in gaps(masks).items()})
                crop = screen.crop(CROPS[where])
                crop.resize((crop.width * 3, crop.height * 3), Image.NEAREST).save(os.path.join(OUT, f"termo-{where}-{prop}{suffix}.png"))
    # control: la composición propia de «hoy» tiene que coincidir con el juego
    game = np.array(Image.open(os.path.join(OUT, "fondo-mesa-hoy.png")).convert("RGB").crop(CROPS["mesa"])).astype(int)
    mine = np.array(Image.open(os.path.join(OUT, "pantalla-mesa-stickers-hoy.png")).convert("RGB").crop(CROPS["mesa"])).astype(int)
    print("control contra el juego: píxeles distintos", int((np.abs(game - mine).sum(axis=2) > 24).sum()), "de", game.shape[0] * game.shape[1])


if __name__ == "__main__":
    main()
