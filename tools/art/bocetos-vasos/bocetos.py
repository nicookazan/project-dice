"""Bocetos de los 4 vasos nuevos (tema 5): elementos, materiales, electricista y mezclado.

Todos usan la misma silueta y el mismo paño verde del vaso actual (`vaso-v3.png`, 72×94 lógicos): así el brillo
(`vaso-brillo-v3.png`), la pared delantera (`vaso-frente-v3.png`) y la animación de tirada siguen sirviendo. Solo cambia
el cuerpo y el aro. La geometría es la de `cup_px` en `tools/art/make_mate_vaso.gd` (marco 144×188 px de pantalla,
muestreado de a 2 px).

Salida (no se integra nada): test-results/bocetos-vasos/
  - <id>.png         cada boceto ×4
  - <vaso>.png       lámina por vaso: vaso actual + bocetos, sobre el paño, ×3
  - todos.png        los ocho en fila, a tamaño de juego ×2
Uso: py -3.13 tools/art/bocetos-vasos/bocetos.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, ".."))
from pixel_lib import hash2, ramp, GOLD, SILVER, COPPER, WOOD, PANO, hexc  # noqa: E402

OUT = os.path.join(ROOT, "test-results", "bocetos-vasos")
CUP = os.path.join(ROOT, "assets", "art", "pixel-v3", "vaso-v3.png")
OUTLINE = hexc("26140e")
HUE = ramp("05060c", "0b0d16", "131521", "1d1e2b", "2a2834", "3b343c", "54474a", "76605a")
FELT = ramp("051c16", "0a3426", "124c36", "1a6446", "26805a")
BORDO = ramp("1a080e", "2a0c14", "3e121e")
FIRE = ramp("3a0804", "7a1808", "b8300c", "e8601c", "f8a030", "ffe070")
WATER = ramp("081a40", "0f3270", "1a52a8", "3a82d8", "7ab8f0", "c8e8ff")
ELEC = ramp("3a2600", "6e4a00", "a87a08", "e0b018", "f8e040", "fffab0")
EARTH = ramp("1e1006", "3a2410", "5a3c18", "7a5a26", "9a7c3a", "bca460")
WIND = ramp("12343e", "245a66", "3e8490", "6eb2b8", "a8dcdc", "e8fafa")
CHAR = ramp("0a0606", "160c0a", "22140e", "301c14")
IRON = ramp("1a1e26", "2c323e", "434b5a", "5e6878", "808c9c", "a8b4c2", "d0d8e2")
FILETE = [hexc("d02838"), hexc("f0c850"), hexc("4f8cc4"), hexc("2c8a40"), hexc("f4f7fa")]
ELEMENTS = [FIRE, WATER, ELEC, EARTH, WIND]


def pick(r, t: float):
    return r[max(0, min(len(r) - 1, int(t * len(r))))]


def vnoise(x: float, y: float, cell: float, seed: int) -> float:
    xf, yf = x / cell, y / cell
    xi, yi = math.floor(xf), math.floor(yf)
    fx, fy = xf - xi, yf - yi
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = hash2(xi, yi, seed), hash2(xi + 1, yi, seed)
    c, d = hash2(xi, yi + 1, seed), hash2(xi + 1, yi + 1, seed)
    return (a + (b - a) * sx) * (1 - sy) + (c + (d - c) * sx) * sy


class P:
    """Un punto del cuerpo del vaso: coordenadas de pantalla y del cilindro."""

    def __init__(self, x, y):
        self.x, self.y = x, y
        self.hw = 70.0 - 10.0 * max(0.0, min(1.0, (y - 16.0) / 160.0))
        self.u = (x - 72.0) / self.hw
        self.z = math.sqrt(max(0.0, 1 - self.u * self.u))
        self.ang = math.asin(max(-1.0, min(1.0, self.u)))          # -pi/2..pi/2
        self.lit = -0.5 * self.u + 0.78 * self.z                    # luz arriba a la izquierda
        self.yb = 172.0 + 10.0 * (1 - self.u * self.u)              # borde de abajo
        self.v = (y - 16.0 - 10.0 * (1 - self.u * self.u)) / 156.0  # altura «desenrollada» 0 arriba, 1 abajo (sigue la curva)

    def tone(self, bias=0.0, k=1.0):
        """Luz 0..1 para rampas de color (las de cuero usan tone_dark)."""
        return max(0.0, min(0.999, (self.lit + 0.25) / 1.3 * k + bias))

    def tone_dark(self):
        return (self.lit + 0.2) / 1.5 * 0.7

    def band(self, y0: float, half: float) -> bool:
        return abs(self.y - (y0 + 10.0 * (1 - self.u * self.u))) <= half


def stitches(p: P, c_ramp=GOLD, rows=(40.0, 150.0)):
    """Costuras del vaso actual (mismo lugar), con el color que se pida. Devuelve color o None y la sombra."""
    for sy in rows:
        yy = sy + 10.0 * (1 - p.u * p.u)
        if abs(p.u) < 0.93 and (p.x + 500.0) % 20.0 < 14.0:
            if abs(p.y - yy) <= 2.3:
                return pick(c_ramp, 0.62 - p.u * 0.3), 0.0
            if yy + 2.3 < p.y < yy + 4.6:
                return None, -0.14
    return None, 0.0


def bottom_edge(p: P, t: float) -> float:
    if p.y > p.yb - 3.0: t += 0.1
    if p.y > p.yb - 0.8: t -= 0.3
    if p.y < 32.0: t -= 0.12 * (1.0 - (p.y - 16.0) / 16.0)
    return t


def leather(p: P):
    """El cuero negro del vaso actual, sin costuras."""
    t = p.tone_dark()
    if abs(p.u + 0.56) < 0.045 and hash2(0, int(p.y // 14), 5) >= 0.3: t += 0.16
    t += (vnoise(p.x, p.y, 16.0, 3) - 0.5) * 0.09
    t = bottom_edge(p, t)
    for w in [[30, 76, 22], [86, 112, 18], [52, 128, 26], [104, 88, 14], [40, 104, 12]]:
        if abs(p.y - (w[1] + 3.0 * (1 - p.u * p.u))) < 1.2 and w[0] < p.x < w[0] + w[2]: t -= 0.1
    return t


def bordo_edge(p: P):
    edge = (1.0 - p.u) * p.hw
    if p.y > 60.0 and 1.0 < edge < 4.5 + (p.y - 60.0) / 30.0:
        return BORDO[min(2, int((p.y - 60.0) / 45.0))]
    return None


# ---------------------------------------------------------------- iconitos (5×5) para medallones y parches
ICON = {
    "fire": ["..#..", ".##..", ".###.", "#####", ".###."],
    "water": ["..#..", ".###.", "#####", "#####", ".###."],
    "elec": ["...##", "..##.", ".####", "..##.", ".##.."],
    "earth": [".....", "..#..", ".###.", "#####", "#####"],
    "wind": ["####.", "....#", "###..", "...#.", "##..."],
}
ICON_KEYS = ["fire", "water", "elec", "earth", "wind"]


# ================================================================ diseños
# Cada diseño es una función (p) -> color del cuerpo; el aro y el paño los resuelve `cup`.

def e1_franjas(p: P):
    """Elementos A · Cinco gajos: cuero teñido en cinco gajos verticales, uno por elemento, con costura negra."""
    k = (p.u + 1.0) / 2.0 * 5.0
    i = min(4, int(k))
    f = k - i
    t = p.tone(-0.22, 0.9) + (vnoise(p.x, p.y, 14.0, 7) - 0.5) * 0.12
    t = bottom_edge(p, t)
    if (f < 0.07 or f > 0.93) and i < 5 and 0 < k < 5:
        return HUE[1] if hash2(0, int(p.y // 4), 9) > 0.35 else HUE[3]
    c, sh = stitches(p)
    if c: return c
    return pick(ELEMENTS[i], t + sh)


def e2_medallones(p: P):
    """Elementos B · Medallones: el cuero de siempre y una fila de cinco medallones de color en el centro."""
    cy = 96.0 + 10.0 * (1 - p.u * p.u)
    for n in range(5):
        ua = -0.72 + n * 0.36
        dx = (p.u - ua) * p.hw / 0.92
        dy = p.y - cy
        r = math.hypot(dx, dy)
        if r <= 12.5:
            if r > 10.5: return pick(GOLD, 0.55 - p.u * 0.25 + (0.2 if dy < 0 else -0.1))
            ix, iy = int((dx + 10) / 4), int((dy + 10) / 4)
            icon = ICON[ICON_KEYS[n]]
            if 0 <= ix < 5 and 0 <= iy < 5 and icon[iy][ix] == "#":
                return pick(ELEMENTS[n], 0.85 - (iy / 10))
            return pick(ELEMENTS[n], 0.25 + (0.15 if dy < -2 else 0))
    c, sh = stitches(p)
    if c: return c
    e = bordo_edge(p)
    if e: return e
    return pick(HUE, leather(p) + sh)


def e3_brasas(p: P):
    """Elementos C · Brasas: cuero chamuscado que se prende desde abajo, con grietas de fuego y chispas."""
    t = p.tone_dark() * 0.9
    t = bottom_edge(p, t)
    heat = max(0.0, (p.v - 0.45) / 0.55)
    n = vnoise(p.x, p.y, 10.0, 21)
    crack = abs(vnoise(p.x, p.y * 0.6, 9.0, 33) - 0.5)
    if crack < 0.035 + heat * 0.05 and p.v > 0.25:
        return pick(FIRE, 0.35 + heat * 0.6 + (0.1 if crack < 0.02 else 0))
    if heat > 0 and n + heat * 0.7 > 1.05:
        return pick(FIRE, 0.15 + heat * 0.35)
    if p.v < 0.35 and hash2(int(p.x // 2), int(p.y // 2), 77) > 0.985:
        return pick(FIRE, 0.9)
    c, sh = stitches(p, COPPER, rows=(40.0,))
    if c: return c
    return pick(CHAR if heat > 0.3 else HUE, t + sh + (vnoise(p.x, p.y, 6.0, 4) - 0.5) * 0.1)


def m1_barril(p: P):
    """Materiales A · Barril: duelas de madera, dos zunchos de hierro con remaches de oro y la boca de cobre."""
    for sy, half in ((38.0, 5.0), (148.0, 5.0)):
        yy = sy + 10.0 * (1 - p.u * p.u)
        if abs(p.y - yy) <= half:
            if abs(p.y - yy) < 1.8 and abs(p.u) < 0.9 and (p.x + 6) % 22 < 4:
                return pick(GOLD, 0.7 - p.u * 0.25)
            edge = 0.18 if p.y < yy - half + 1.5 else (-0.18 if p.y > yy + half - 1.5 else 0)
            return pick(IRON, p.tone(edge))
    k = (p.ang + math.pi / 2) / math.pi * 9.0
    f = k - int(k)
    t = p.tone(-0.05) + (vnoise(p.x * 0.4, p.y * 2.2, 6.0, int(k) + 11) - 0.5) * 0.22
    t = bottom_edge(p, t)
    if f < 0.08: return WOOD[0]
    if f < 0.16: t -= 0.15
    return pick(WOOD, t)


def m2_trofeo(p: P):
    """Materiales B · Trofeo: oro macizo con acanaladuras verticales, guarda de cobre y base de hierro."""
    if p.band(30.0, 6.0):
        return pick(COPPER, p.tone(0.1 if p.band(27.0, 1.5) else 0))
    if p.y > p.yb - 22.0:
        return pick(IRON, p.tone(0.1 if p.y < p.yb - 20.0 else -0.05))
    if p.band(138.0, 2.5):
        return pick(COPPER, p.tone(0.05))
    k = (p.ang + math.pi / 2) / math.pi * 11.0
    f = k - int(k)
    groove = math.cos(f * math.pi * 2) * 0.18
    t = p.tone(groove - 0.02)
    # estrella grabada en el centro (la de la camiseta)
    cy = 86.0 + 10.0 * (1 - p.u * p.u)
    dx, dy = p.u * p.hw, p.y - cy
    r = math.hypot(dx, dy)
    a = math.atan2(dy, dx) + math.pi / 2
    star = 7.0 + 7.0 * (0.5 + 0.5 * math.cos(a * 5))
    if r <= star * 0.95:
        return pick(GOLD, 0.95 if dx < 0 and dy < 0 else 0.7) if r < star * 0.95 - 2.2 else pick(GOLD, 0.25)
    return pick(GOLD, t)


def l1_bobina(p: P):
    """Electricista A · Bobina: vaso de cobre bobinado con alambre, anillos de hierro y chapa con el rayo."""
    if p.band(24.0, 6.0) or p.y > p.yb - 12.0:
        rivet = abs(p.u) < 0.9 and (p.x + 4) % 18 < 3 and (p.band(24.0, 1.4) or abs(p.y - (p.yb - 6.0)) < 1.4)
        return pick(IRON, p.tone(0.25 if rivet else 0))
    # chapa con el rayo
    cy = 92.0 + 10.0 * (1 - p.u * p.u)
    dx, dy = p.u * p.hw, p.y - cy
    if abs(dx) <= 16 and abs(dy) <= 20:
        if abs(dx) > 14 or abs(dy) > 18: return pick(IRON, 0.75 if dy < 0 else 0.35)
        bolt = ICON["elec"]
        ix, iy = int((dx + 12) / 5), int((dy + 15) / 6)
        if 0 <= ix < 5 and 0 <= iy < 5 and bolt[iy][ix] == "#":
            return pick(ELEC, 0.85 - iy * 0.08)
        return HUE[2]
    yy = p.y - 10.0 * (1 - p.u * p.u)
    turn = (yy % 4.0) / 4.0
    t = p.tone(-0.1) + (0.18 if turn < 0.5 else -0.08)
    if abs(p.u + 0.5) < 0.06: t += 0.2
    return pick(COPPER, t)


def l2_peligro(p: P):
    """Electricista B · Tablero: hierro remachado con una faja de peligro amarilla y negra y un rayo."""
    if p.band(96.0, 13.0):
        yy = p.y - 10.0 * (1 - p.u * p.u)
        if abs(yy - 96.0) > 11.0: return pick(IRON, 0.2)
        cyy = 96.0
        dx = p.u * p.hw
        # rayo en el centro de la faja
        if abs(dx) < 13 and abs(yy - cyy) < 10:
            bolt = ICON["elec"]
            ix, iy = int((dx + 12.5) / 5), int((yy - cyy + 10) / 4)
            if 0 <= ix < 5 and 0 <= iy < 5 and bolt[iy][ix] == "#": return pick(ELEC, 0.95)
            return HUE[1]
        stripe = ((p.x + yy) // 10) % 2
        return pick(ELEC, p.tone(0.05)) if stripe == 0 else HUE[1]
    t = p.tone(-0.12) + (vnoise(p.x, p.y, 12.0, 5) - 0.5) * 0.1
    t = bottom_edge(p, t)
    # paneles: juntas horizontales con remaches
    for sy in (44.0, 150.0):
        yy = sy + 10.0 * (1 - p.u * p.u)
        if abs(p.y - yy) < 1.0: return IRON[0]
        if abs(p.y - yy - 4) < 1.4 and abs(p.u) < 0.9 and (p.x + 8) % 16 < 3: return pick(IRON, 0.95)
    if abs(p.u + 0.55) < 0.05: t += 0.2
    return pick(IRON, t)


# parches para el mezclado: material o elemento por celda
PATCHES = [HUE, WOOD, COPPER, IRON, FIRE, WATER, GOLD, EARTH, ELEC, WIND]


def x1_remendado(p: P):
    """Mezclado A · Remendado: retazos de cuero, madera, metales y elementos cosidos con hilo dorado."""
    k = (p.ang + math.pi / 2) / math.pi
    gx, gy = k * 4.0, p.v * 4.5
    best, second, cell = 9.0, 9.0, (0, 0)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = int(gx) + ox, int(gy) + oy
            px = cx + 0.15 + 0.7 * hash2(cx, cy, 51)
            py = cy + 0.15 + 0.7 * hash2(cx, cy, 52)
            d = math.hypot((gx - px) * 1.1, gy - py)
            if d < best: best, second, cell = d, best, (cx, cy)
            elif d < second: second = d
    if second - best < 0.07:
        return pick(GOLD, 0.55) if (p.x + p.y) % 6 < 3 else HUE[1]
    r = PATCHES[int(hash2(cell[0], cell[1], 53) * len(PATCHES))]
    t = p.tone(-0.05 if r is not HUE else -0.45) + (vnoise(p.x, p.y, 8.0, cell[0] * 7 + cell[1]) - 0.5) * 0.12
    return pick(r, bottom_edge(p, t))


def x2_fileteado(p: P):
    """Mezclado B · Fileteado: el cuero de siempre con guardas de filete porteño arriba y abajo y un centro de colores."""
    yy = p.y - 10.0 * (1 - p.u * p.u)
    sx = p.u * p.hw
    for cy, flip in ((52.0, 1), (140.0, -1)):
        # voluta: espiral repetida cada 34 px
        lx = (sx + 200) % 34.0 - 17.0
        ly = (yy - cy) * flip
        r = math.hypot(lx, ly)
        a = math.atan2(ly, lx)
        spiral = (r - (a + math.pi) * 1.6) % 7.0
        if r < 13.0 and spiral < 2.2:
            return pick([FILETE[(int((sx + 200) // 34) + (0 if flip > 0 else 2)) % 4]], 0) if r > 3 else FILETE[1]
        if abs(ly) < 1.2 and r >= 13.0: return FILETE[1]
    # rosetón del medio: cinco pétalos de colores
    cy = 96.0
    r = math.hypot(sx, (yy - cy) * 1.1)
    if r < 22.0:
        if r < 5.0: return FILETE[1] if r < 3.5 else OUTLINE
        a = math.atan2(yy - cy, sx) + math.pi / 2
        petal = int(((a % (2 * math.pi)) / (2 * math.pi)) * 5 + 0.5) % 5
        reach = 8.0 + 14.0 * abs(math.cos(a * 5 / 2))
        if r < reach - 2.0: return pick(ELEMENTS[petal], 0.8 if r < reach * 0.6 else 0.55)
        if r < reach: return OUTLINE
    e = bordo_edge(p)
    if e: return e
    return pick(HUE, leather(p))


# aros (boca): None = el aro negro de siempre
def rim_leather(lit, x, y):
    return pick(HUE, 0.62 + lit * 0.3 - (0.08 if x - 72 > 30 and y > 16 else 0))


def rim_ramp(r, bias=0.0):
    return lambda lit, x, y: pick(r, max(0, min(0.99, 0.55 + lit * 0.35 + bias)))


def rim_rainbow(lit, x, y):
    a = (math.atan2((y - 16) / 15, (x - 72) / 70) + math.pi) / (2 * math.pi)
    return pick(ELEMENTS[int(a * 10) % 5], 0.5 + lit * 0.35)


def cup(body, rim=rim_leather) -> Image.Image:
    w, h = 72, 94
    img = np.zeros((h, w, 4), np.uint8)
    for j in range(h):
        for i in range(w):
            x, y = i * 2 + 1.0, j * 2 + 1.0
            col = None
            do = ((x - 72) / 70) ** 2 + ((y - 16) / 15) ** 2
            if do <= 1:
                if ((x - 72) / 61) ** 2 + ((y - 18) / 10.5) ** 2 <= 1:
                    tf = 0.1 + max(0.0, min(1.0, (y - 8) / 22)) * 0.8
                    if hash2(i // 2 + j % 2, j, 41) > 0.84: tf += 0.2
                    if y < 14 and abs(x - 72) < 50: tf -= 0.12
                    col = pick(FELT, tf)
                else:
                    lit = -0.5 * (x - 72) / 70 - 0.75 * (y - 16) / 15
                    col = rim(lit, x, y)
            else:
                p = P(x, y)
                if abs(p.u) <= 1 and 16 <= y <= p.yb:
                    col = body(p)
            if col is not None:
                img[j, i, :3] = col[:3]
                img[j, i, 3] = 255
    # contorno de 1 px por fuera, como el original
    a = img[..., 3] > 0
    grow = a.copy()
    grow[1:] |= a[:-1]; grow[:-1] |= a[1:]; grow[:, 1:] |= a[:, :-1]; grow[:, :-1] |= a[:, 1:]
    ring = grow & ~a
    img[ring, :3] = OUTLINE
    img[ring, 3] = 255
    return Image.fromarray(img, "RGBA")


DESIGNS = [
    ("elementos", "E1", "Cinco gajos", e1_franjas, rim_rainbow),
    ("elementos", "E2", "Medallones", e2_medallones, rim_leather),
    ("elementos", "E3", "Brasas", e3_brasas, rim_ramp(CHAR, -0.1)),
    ("materiales", "M1", "Barril", m1_barril, rim_ramp(COPPER)),
    ("materiales", "M2", "Trofeo", m2_trofeo, rim_ramp(GOLD)),
    ("electricista", "L1", "Bobina", l1_bobina, rim_ramp(IRON)),
    ("electricista", "L2", "Tablero", l2_peligro, rim_ramp(IRON, -0.15)),
    ("mezclado", "X1", "Remendado", x1_remendado, rim_ramp(GOLD, -0.1)),
    ("mezclado", "X2", "Fileteado", x2_fileteado, rim_leather),
]


def plate(cups: list[Image.Image], k: int, gap: int = 14) -> Image.Image:
    """Los vasos en fila sobre el paño bordó (tamaño lógico), ampliados ×k."""
    w = gap + sum(c.width + gap for c in cups)
    h = 94 + 2 * gap
    bg = Image.new("RGBA", (w, h), PANO[2] + (255,))
    x = gap
    for c in cups:
        bg.alpha_composite(c, (x, gap))
        x += c.width + gap
    return bg.resize((w * k, h * k), Image.NEAREST)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    original = Image.open(CUP).convert("RGBA")
    made: dict[str, list[Image.Image]] = {}
    allc = [original]
    for group, code, name, body, rim in DESIGNS:
        im = cup(body, rim)
        assert (np.array(im)[..., 3] > 0).sum() == (np.array(original)[..., 3] > 0).sum(), code + ": la silueta cambió"
        im.resize((72 * 4, 94 * 4), Image.NEAREST).save(os.path.join(OUT, f"{code}.png"))
        made.setdefault(group, []).append(im)
        allc.append(im)
    for group, cups in made.items():
        plate([original] + cups, 3).save(os.path.join(OUT, f"{group}.png"))
    plate(allc, 2, 10).save(os.path.join(OUT, "todos.png"))
    print("ok", OUT)
