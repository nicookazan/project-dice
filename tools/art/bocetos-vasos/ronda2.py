"""Bocetos de los vasos, ronda 2 (01/12/2026), con las correcciones del autor.

- E3 Brasas: el brillo de las grietas late sin parar (golpe fuerte y golpe suave cada 1,5 s) y pasa lentamente de un
  elemento al siguiente (fuego → electricidad → agua → viento → tierra → fuego): 1 s quieto en cada color y 2 s de pasaje
  en el que el color se funde. Sin ola: todo el vaso cambia a la vez. 150 cuadros a 10 por segundo (15 s).
- L1 Bobina: el interior deja de ser paño verde y es del mismo cobre bobinado que el resto, con chispitas celestes
  que saltan sobre el alambre (12 cuadros, distintas de los rayos amarillos del elemento electricidad).
- X1 Remendado: los retazos de metal (cobre, hierro y oro) brillan: más contraste, un reflejo fijo en cada uno y un
  destello diagonal que cruza el vaso cada 2,4 s y solo se ve sobre metal.
- M1 Barril queda como en la ronda 1 (aprobado).

Salida: test-results/bocetos-vasos/ronda2/
Uso: py -3.13 tools/art/bocetos-vasos/ronda2.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bocetos as b  # noqa: E402
from bocetos import P, pick, vnoise, hash2, ramp, HUE, CHAR, COPPER, IRON, FELT, OUTLINE  # noqa: E402

OUT = os.path.join(b.OUT, "ronda2")
# rampas del brillo, de oscuro a claro, en el orden en que van apareciendo
GLOW = [
    ("fuego", b.FIRE),
    ("electricidad", b.ELEC),
    ("agua", b.WATER),
    ("viento", ramp("3a4048", "6a7480", "9aa4ae", "c8d0d8", "eef2f6", "ffffff")),
    ("tierra", ramp("140a04", "2e1a0a", "4e3016", "704a24", "946838", "b88c54")),
]
BEAT = 30                  # cuadros por elemento: 10 quieto en su color y 20 de pasaje lento al siguiente
HOLD = 10
HEART = 15                 # un latido cada 1,5 s; nunca se apaga del todo
FPS = 10
SPARK = ramp("1a4a7a", "3a8ad0", "7ac8f4", "c8f0ff", "ffffff")
SPARK_FRAMES = 12


def pulse(f: int) -> float:
    """Intensidad del latido (0,55..1): golpe fuerte, golpe suave y reposo, continuo en toda la vuelta."""
    ph = (f % HEART) / HEART
    hit = math.exp(-((ph - 0.12) / 0.07) ** 2) + 0.6 * math.exp(-((ph - 0.36) / 0.08) ** 2)
    return 0.55 + 0.45 * min(1.0, hit)


def mix(r1, r2, m: float):
    """Rampa intermedia entre dos elementos (m de 0 a 1, con arranque y final suaves)."""
    m = m * m * (3 - 2 * m)
    return [tuple(int(round(a + (b - a) * m)) for a, b in zip(c1, c2)) for c1, c2 in zip(r1, r2)]


def brasas(p: P, g, k: float, frame: int):
    """El cuero chamuscado de E3 con el brillo `g` a intensidad `k` (0 apagado, 1 latido fuerte)."""
    t = b.bottom_edge(p, p.tone_dark() * 0.9)
    heat = max(0.0, (p.v - 0.45) / 0.55)
    n = vnoise(p.x, p.y, 10.0, 21)
    crack = abs(vnoise(p.x, p.y * 0.6, 9.0, 33) - 0.5)
    if crack < (0.035 + heat * 0.05) * (0.45 + 0.55 * k) and p.v > 0.25:
        return pick(g, (0.3 + heat * 0.6 + (0.1 if crack < 0.02 else 0)) * (0.25 + 0.75 * k))
    if heat > 0 and n + heat * 0.75 * k > 1.05:
        return pick(g, (0.15 + heat * 0.4) * (0.3 + 0.7 * k))
    # chispas sueltas en el golpe del latido
    if k > 0.75 and p.v < 0.4 and hash2(int(p.x // 2), int(p.y // 2), 77 + frame) > 0.99:
        return pick(g, 0.9)
    c, sh = b.stitches(p, COPPER, rows=(40.0,))
    if c: return c
    return pick(CHAR if heat > 0.3 else HUE, t + sh + (vnoise(p.x, p.y, 6.0, 4) - 0.5) * 0.1)


def felt(x, y, i, j):
    tf = 0.1 + max(0.0, min(1.0, (y - 8) / 22)) * 0.8
    if hash2(i // 2 + j % 2, j, 41) > 0.84: tf += 0.2
    if y < 14 and abs(x - 72) < 50: tf -= 0.12
    return pick(FELT, tf)


def copper_inside(x, y, i, j):
    """Interior de la bobina: el mismo alambre de cobre, en sombra; la pared de atrás recibe más luz a la derecha."""
    t = 0.08 + max(0.0, min(1.0, (y - 8) / 22)) * 0.45 + 0.18 * (x - 72) / 61
    if (y % 4.0) < 2.0: t += 0.14
    if y < 14 and abs(x - 72) < 50: t -= 0.12
    return pick(COPPER, t)


def cup(body, rim, inside=felt) -> Image.Image:
    img = np.zeros((94, 72, 4), np.uint8)
    for j in range(94):
        for i in range(72):
            x, y = i * 2 + 1.0, j * 2 + 1.0
            col = None
            if ((x - 72) / 70) ** 2 + ((y - 16) / 15) ** 2 <= 1:
                if ((x - 72) / 61) ** 2 + ((y - 18) / 10.5) ** 2 <= 1:
                    col = inside(x, y, i, j)
                else:
                    col = rim(-0.5 * (x - 72) / 70 - 0.75 * (y - 16) / 15, x, y)
            else:
                p = P(x, y)
                if abs(p.u) <= 1 and 16 <= y <= p.yb:
                    col = body(p)
            if col is not None:
                img[j, i, :3] = col[:3]
                img[j, i, 3] = 255
    a = img[..., 3] > 0
    grow = a.copy()
    grow[1:] |= a[:-1]; grow[:-1] |= a[1:]; grow[:, 1:] |= a[:, :-1]; grow[:, :-1] |= a[:, 1:]
    img[grow & ~a] = OUTLINE + (255,)
    return Image.fromarray(img, "RGBA")


def sparks(base: Image.Image, frame: int) -> Image.Image:
    """Chispitas celestes sobre el alambre: arcos cortos en zigzag (núcleo blanco, halo celeste) que aparecen y se
    apagan en cuadros distintos. Evitan la chapa del rayo y no salen de la silueta."""
    a = np.array(base)
    h, w = a.shape[:2]
    body = a[..., 3] > 0
    for s in range(12):
        life = (frame + s * 7) % SPARK_FRAMES
        if life > 2: continue                     # cada chispa dura 3 cuadros de cada 12
        cycle = (frame + s * 7) // SPARK_FRAMES
        x = 8 + int(hash2(s, cycle, 91) * (w - 16))
        y = 14 + int(hash2(s, cycle, 92) * (h - 26))
        if 24 <= x <= 48 and 30 <= y <= 68: continue
        length = 6 + int(hash2(s, cycle, 93) * 5)
        dx = 1 if hash2(s, cycle, 94) > 0.5 else -1
        pts, cx, cy = [], x, y
        for n in range(length):
            pts.append((cx, cy))
            cx += dx
            cy += (1 if (n + s) % 2 == 0 else -1) * (2 if hash2(n, s + cycle, 95) > 0.6 else 1)
            if n == length // 2 and hash2(s, cycle, 96) > 0.4: pts.append((cx - dx, cy + 2)); pts.append((cx - dx, cy + 3))   # ramita
        core = SPARK[4] if life == 0 else SPARK[3]
        for px, py in pts:                            # halo
            for ox, oy in ((1, 0),) + (((0, 1),) if hash2(px, py, 97) > 0.6 else ()):
                qx, qy = px + ox, py + oy
                if 0 <= qx < w and 0 <= qy < h and body[qy, qx] and (qx, qy) not in pts:
                    a[qy, qx, :3] = SPARK[1] if life == 2 else SPARK[2]
        for px, py in pts:
            if 0 <= px < w and 0 <= py < h and body[py, px]:
                a[py, px, :3] = core if life < 2 else SPARK[2]
    return Image.fromarray(a, "RGBA")


METALS = {id(COPPER), id(IRON), id(b.GOLD)}
GLINT = 24                 # cuadros de la vuelta del reflejo (2,4 s)


def remendado(p: P, sweep: float):
    """X1 Remendado (ronda 1) con brillo en los retazos de metal: luz más alta, un reflejo fijo en cada retazo y un
    destello diagonal que cruza el vaso (`sweep` de -0,3 a 1,3) y solo se ve sobre cobre, hierro y oro."""
    k = (p.ang + math.pi / 2) / math.pi
    gx, gy = k * 4.0, p.v * 4.5
    best, second, cell, centre = 9.0, 9.0, (0, 0), (0.0, 0.0)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = int(gx) + ox, int(gy) + oy
            px = cx + 0.15 + 0.7 * hash2(cx, cy, 51)
            py = cy + 0.15 + 0.7 * hash2(cx, cy, 52)
            d = math.hypot((gx - px) * 1.1, gy - py)
            if d < best: best, second, cell, centre = d, best, (cx, cy), (px, py)
            elif d < second: second = d
    if second - best < 0.07:
        return pick(b.GOLD, 0.55) if (p.x + p.y) % 6 < 3 else HUE[1]
    r = b.PATCHES[int(hash2(cell[0], cell[1], 53) * len(b.PATCHES))]
    noise = (vnoise(p.x, p.y, 8.0, cell[0] * 7 + cell[1]) - 0.5) * 0.12
    if id(r) not in METALS:
        t = p.tone(-0.05 if r is not HUE else -0.45) + noise
        return pick(r, b.bottom_edge(p, t))
    # metal: más contraste, reflejo fijo arriba a la izquierda del retazo y el destello que pasa
    t = p.tone(-0.1) + noise * 0.5
    rx, ry = gx - centre[0], gy - centre[1]
    if -0.32 < rx < -0.12 and -0.34 < ry < -0.16: t += 0.35
    band = (p.x / 144.0) * 0.8 + (p.y / 188.0) * 0.6 - sweep
    if abs(band) < 0.022: return (255, 250, 232)
    if abs(band) < 0.06: t += 0.45
    if second - best < 0.12: t += 0.15                    # filo del retazo junto a la costura
    return pick(r, b.bottom_edge(p, t))


def on_felt(im: Image.Image, k: int, pad: int = 10) -> Image.Image:
    bg = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad), b.PANO[2] + (255,))
    bg.alpha_composite(im, (pad, pad))
    return bg.resize((bg.width * k, bg.height * k), Image.NEAREST)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    rim_char = b.rim_ramp(CHAR, -0.1)
    frames, still = [], []
    for f in range(len(GLOW) * BEAT):
        e, step = divmod(f, BEAT)
        m = max(0.0, (step - HOLD) / (BEAT - HOLD))
        g, k = mix(GLOW[e][1], GLOW[(e + 1) % len(GLOW)][1], m), pulse(f)
        im = cup(lambda p: brasas(p, g, k, f), rim_char)
        frames.append(on_felt(im, 4))
        if step == 1: still.append(im)
    frames[0].save(os.path.join(OUT, "E3-brasas.gif"), save_all=True, append_images=frames[1:],
                   duration=1000 // FPS, loop=0, disposal=2)
    w = 10 + len(still) * (72 + 10)
    strip = Image.new("RGBA", (w, 114), b.PANO[2] + (255,))
    for n, im in enumerate(still):
        strip.alpha_composite(im, (10 + n * 82, 10))
    strip.resize((w * 3, 114 * 3), Image.NEAREST).save(os.path.join(OUT, "E3-elementos.png"))

    bobina = cup(b.l1_bobina, b.rim_ramp(IRON), copper_inside)
    sframes = [sparks(bobina, f) for f in range(SPARK_FRAMES)]
    bobina = max(sframes, key=lambda im: int((np.array(im)[..., 2] > 230).sum()))
    on_felt(bobina, 4).save(os.path.join(OUT, "L1-bobina.png"))
    big = [on_felt(im, 4) for im in sframes]
    big[0].save(os.path.join(OUT, "L1-bobina.gif"), save_all=True, append_images=big[1:],
                duration=1000 // FPS, loop=0, disposal=2)
    barril = cup(b.m1_barril, b.rim_ramp(COPPER))
    rim_gold = b.rim_ramp(b.GOLD, -0.1)
    rframes = []
    for f in range(GLINT):
        sweep = -0.3 + 1.9 * f / (GLINT - 1)            # cruza en la primera mitad y descansa en la segunda
        rframes.append(cup(lambda p: remendado(p, sweep), rim_gold))
    remendado_still = cup(lambda p: remendado(p, 0.55), rim_gold)
    on_felt(remendado_still, 4).save(os.path.join(OUT, "X1-remendado.png"))
    big = [on_felt(im, 4) for im in rframes]
    big[0].save(os.path.join(OUT, "X1-remendado.gif"), save_all=True, append_images=big[1:],
                duration=1000 // FPS, loop=0, disposal=2)
    remendado = remendado_still
    original = Image.open(b.CUP).convert("RGBA")
    b.plate([original, still[0], barril, bobina, remendado], 3).save(os.path.join(OUT, "elegidos.png"))
    print("ok", OUT, len(frames), "cuadros")
