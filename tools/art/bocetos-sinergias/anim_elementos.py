"""Ronda 2 de bocetos de sinergias: cada elemento tiene su propia chispa (mismo dado) y su propia conexión (entre dados).
Uso: py -3.13 tools/art/bocetos-sinergias/anim_elementos.py (después de capture.gd). Escribe en test-results/bocetos-sinergias/out.
Grilla lógica de 2 px, escalada ×2 sin suavizar. El color del material aparece como acento (nodo de salida, alguna chispa)."""
import json, math, os, random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
CAP = ROOT / "test-results" / "bocetos-sinergias" / "cap"
OUT = ROOT / "test-results" / "bocetos-sinergias" / "out"
OUT.mkdir(parents=True, exist_ok=True)
DICE = json.loads((CAP / "dados.json").read_text(encoding="utf-8"))
CROP = (720, 330, 1082, 650)
N, MS = 36, 70
HEX = {"steel": "b8c4d4", "copper": "e89a5c", "gold": "f0c850", "wood": "b97a3c", "white": "fff6dc",
       "fire": "ff8e30", "fire_hi": "ffe24f", "fire_lo": "d9452b", "fire_ash": "5a2a22",
       "water": "52bcf2", "water_hi": "c8eeff", "water_lo": "3a9ae0",
       "electricity": "ffe24f", "elec_hi": "fffbe0",
       "earth": "f0c07a", "earth_lo": "a8743c", "earth_dust": "c9b08a",
       "wind": "b8f5d8", "wind_hi": "ffffff", "wind_lo": "62b894"}


def rgb(k, a=255):
    h = HEX[k]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def center(scene, i):
    x, y, size, rot = DICE[scene][i]
    return ((x - CROP[0]) / 2, (y - CROP[1]) / 2, size / 2, rot)


def base(scene):
    return Image.open(CAP / f"{scene}.png").convert("RGBA").crop(CROP)


def layer():
    return Image.new("RGBA", ((CROP[2] - CROP[0]) // 2, (CROP[3] - CROP[1]) // 2), (0, 0, 0, 0))


def compose(bg, lay):
    out = bg.copy()
    out.alpha_composite(lay.resize(bg.size, Image.NEAREST))
    return out


def px(d, x, y, c, s=1):
    d.rectangle([int(x), int(y), int(x) + s - 1, int(y) + s - 1], fill=c)


def glow(d, x, y, c, s=1, a=90):
    d.rectangle([int(x) - 1, int(y) - 1, int(x) + s, int(y) + s], fill=(c[0], c[1], c[2], min(c[3], a)))
    px(d, x, y, c, s)


def line(d, a, b, c, halo=False, step=1.0):
    n = max(1, int(math.dist(a, b) / step))
    for k in range(n + 1):
        t = k / n
        (glow if halo else px)(d, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, c)


def corners_of(cx, cy, size, rot, pad=1.5):
    h = size / 2 + pad
    return [(cx + sx * h * math.cos(rot) - sy * h * math.sin(rot), cy + sx * h * math.sin(rot) + sy * h * math.cos(rot))
            for sx, sy in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]


def on_perimeter(c, t):
    t %= 1.0
    s = int(t * 4); f = t * 4 - s
    a, b = c[s], c[(s + 1) % 4]
    return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)


def edge_toward(c1, c2):
    dx, dy = c2[0] - c1[0], c2[1] - c1[1]
    L = math.hypot(dx, dy)
    r = c1[2] / 2 + 1
    return (c1[0] + dx / L * r, c1[1] + dy / L * r)


def endpoints(scene, a, b):
    ca, cb = center(scene, a), center(scene, b)
    p, q = edge_toward(ca, cb), edge_toward(cb, ca)
    nx, ny = -(q[1] - p[1]), q[0] - p[0]
    L = math.hypot(nx, ny)
    return p, q, (nx / L, ny / L)


def save_gif(name, frames):
    w, h = frames[0].size
    sample = frames[:: max(1, len(frames) // 6)][:6]
    sheet = Image.new("RGB", (w, h * len(sample) + 8))
    for k, f in enumerate(sample): sheet.paste(f.convert("RGB"), (0, k * h))
    # Tira con los colores de los efectos, para que la paleta del GIF no los aplaste contra el gris del paño.
    sw = ImageDraw.Draw(sheet)
    for i, key in enumerate(HEX): sw.rectangle([i * 12, h * len(sample), i * 12 + 11, h * len(sample) + 7], fill=rgb(key)[:3])
    pal = sheet.quantize(colors=255, method=Image.MEDIANCUT, dither=Image.NONE)
    out = [f.convert("RGB").quantize(palette=pal, dither=Image.NONE) for f in frames]
    out[0].save(OUT / f"{name}.gif", save_all=True, append_images=out[1:], duration=MS, loop=0, disposal=1)
    print(name, len(out), os.path.getsize(OUT / f"{name}.gif") // 1024, "KB")


def animate(scene, draw):
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer()
        draw(ImageDraw.Draw(lay), f)
        frames.append(compose(bg, lay))
    return frames


# ================= Mismo dado: una chispa por elemento =================

def same_fire(scene, items):
    """Brasas: suben desde el borde de arriba, titilan y se apagan (blanco → amarillo → naranja → rojo)."""
    rnd = random.Random(11)
    plan = []
    for die, mat in items:
        cx, cy, size, rot = center(scene, die)
        c = corners_of(cx, cy, size, rot, 0)
        for k in range(16):
            p = on_perimeter(c, rnd.uniform(0.0, 0.25) if rnd.random() < .7 else rnd.random())  # casi siempre del lado de arriba
            plan.append((rnd.randrange(N), p, rnd.uniform(.6, 1.1), rnd.uniform(0, 6.28), mat if k == 3 else None))

    def draw(d, f):
        for t0, p, sp, ph, mat in plan:
            age = (f - t0) % N
            if age > 11: continue
            x = p[0] + math.sin(ph + age * .7) * 1.5
            y = p[1] - age * sp * 1.7
            if mat and age < 4: glow(d, x, y, rgb(mat)); continue
            col = "white" if age < 2 else "fire_hi" if age < 4 else "fire" if age < 7 else "fire_lo" if age < 10 else "fire_ash"
            if age < 8 and (age + int(ph * 3)) % 5 != 0: glow(d, x, y, rgb(col), 2 if age < 6 else 1, 120)
            else: px(d, x, y, rgb(col))
    return animate(scene, draw)


def same_water(scene, items):
    """Gotas: se forman abajo del dado, caen y salpican el paño con dos gotitas y una ondita."""
    rnd = random.Random(12)
    plan = []
    for n, (die, mat) in enumerate(items):
        cx, cy, size, rot = center(scene, die)
        c = corners_of(cx, cy, size, rot, 0)
        for k in range(3):
            p = on_perimeter(c, rnd.uniform(.5, .75))  # lado de abajo
            plan.append(((k * 12 + n * 6) % N, p, mat))

    def draw(d, f):
        for t0, p, mat in plan:
            age = (f - t0) % N
            x, y = p
            if age < 4:  # se forma la gota
                px(d, x, y + 1, rgb("water_hi"), 2); px(d, x, y + 3, rgb("water"), 2) if age > 1 else None
            elif age < 9:  # cae
                yy = y + 2 + (age - 4) ** 2 * .9
                glow(d, x, yy, rgb("water"), 2, 120); px(d, x, yy - 1, rgb("water_hi"), 2)
            elif age < 15:  # salpica
                k = age - 9
                gy = y + 2 + 25 * .9
                for sx in (-1, 1):
                    glow(d, x + sx * (2 + k * 1.3), gy - 4 + k * .5 + (k * k) * .2, rgb("water_hi" if k < 2 else "water"), 2 if k < 3 else 1)
                rw = 3 + k * 2
                for a in range(0, 360, 30):
                    rx = x + math.cos(math.radians(a)) * rw
                    ry = gy + math.sin(math.radians(a)) * rw * .35
                    px(d, rx, ry, rgb("water_hi" if k < 2 else "water", 230 - k * 30))
                if k == 0: px(d, x - 1, gy - 1, rgb(mat), 2)
    return animate(scene, draw)


def same_electricity(scene, items):
    """Rayito: corto, en una esquina, cada medio segundo; entre medio, algún píxel de estática."""
    def draw(d, f):
        for n, (die, mat) in enumerate(items):
            cx, cy, size, rot = center(scene, die)
            c = corners_of(cx, cy, size, rot, 1)
            phase = (f + n * 9) % 9
            r2 = random.Random(77 + (f + n * 9) // 9 * 3 + n)
            if phase < 3:
                ci = r2.randrange(4)
                a, b = on_perimeter(c, ci / 4 - .08), on_perimeter(c, ci / 4 + .08)
                out = (c[ci][0] - cx, c[ci][1] - cy); L = math.hypot(*out); out = (out[0] / L, out[1] / L)
                pts = [a]
                for k in range(1, 5):
                    t = k / 5
                    m = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                    bulge = 7 * math.sin(t * math.pi) + (2.5 if k % 2 else -2.5)
                    pts.append((m[0] + out[0] * bulge, m[1] + out[1] * bulge))
                pts.append(b)
                for i in range(len(pts) - 1):
                    if phase < 2: line(d, pts[i], pts[i + 1], rgb("electricity"), halo=True)
                    line(d, pts[i], pts[i + 1], rgb("elec_hi") if phase < 2 else rgb("electricity", 140))
                if phase == 0: glow(d, c[ci][0], c[ci][1], rgb(mat), 2)
            else:
                for k in range(2):
                    p = on_perimeter(c, r2.random())
                    px(d, p[0], p[1], rgb("electricity", 220))
    return animate(scene, draw)


def same_earth(scene, items):
    """Piedritas: saltan de las esquinas de abajo, rebotan una vez en el paño y dejan polvo."""
    rnd = random.Random(14)
    plan = []
    for n, (die, mat) in enumerate(items):
        cx, cy, size, rot = center(scene, die)
        c = corners_of(cx, cy, size, rot, 0)
        for k in range(6):
            side = 2 if k % 2 == 0 else 3
            plan.append(((k * 9 + n * 4) % N, c[side], -1 if side == 3 else 1, rnd.uniform(.8, 1.3), mat if k == 1 else "earth"))

    def draw(d, f):
        for t0, p, sx, sp, col in plan:
            age = (f - t0) % N
            if age > 16: continue
            if age < 8:
                x = p[0] + sx * age * sp * 1.2
                y = p[1] - 5 * math.sin(age / 8 * math.pi)
            else:
                k = age - 8
                x = p[0] + sx * (8 * sp * 1.2 + k * sp * .6)
                y = p[1] - 2 * math.sin(min(k, 5) / 5 * math.pi)
            px(d, x + 1, y + 1, rgb("earth_lo"), 2)
            px(d, x, y, rgb(col), 2)
            if age in (8, 9, 10, 11):  # polvo al caer
                k = age - 8
                for dx in (-2 - k * 1.5, 2 + k * 1.5, -1 - k, 1 + k):
                    glow(d, x + dx, p[1] - k * .8, rgb("earth_dust", 230 - k * 50), 1, 70)
    return animate(scene, draw)


def same_wind(scene, items):
    """Remolino: dos trazos curvos giran alrededor del dado, con la cola que se desvanece."""
    def draw(d, f):
        for n, (die, mat) in enumerate(items):
            cx, cy, size, rot = center(scene, die)
            for s in range(2):
                head = f / N * 2 * math.pi * 1.0 + s * math.pi + n
                r = size / 2 + 4 + 2 * math.sin(f / N * 2 * math.pi * 2 + s)
                for k in range(14):
                    a = head - k * .09
                    x = cx + math.cos(a) * r
                    y = cy + math.sin(a) * r * .8 - k * .15
                    col = rgb("wind_hi") if k < 2 else rgb("wind") if k < 8 else rgb("wind_lo") if k < 12 else rgb(mat)
                    px(d, x, y, col, 2 if k < 2 else 1)
    return animate(scene, draw)


# ================= Entre dados: una conexión por elemento =================

def link_fire(scene, pairs):
    """Mecha: una llamita avanza del material al elemento quemando una mecha; deja brasas que suben y se apaga al llegar."""
    def draw(d, f):
        for n, (a, b, mat) in enumerate(pairs):
            p, q, nrm = endpoints(scene, a, b)
            at = lambda t: (p[0] + (q[0] - p[0]) * t + nrm[0] * math.sin(t * 9) * 1.2, p[1] + (q[1] - p[1]) * t + nrm[1] * math.sin(t * 9) * 1.2)
            T = ((f + n * 10) % N) / (N - 8)
            for k in range(0, 60):
                t = k / 60
                x, y = at(t)
                if t < T - .18: px(d, x, y, rgb("fire_ash", 200))
                elif t < T: glow(d, x, y, rgb("fire_lo" if t < T - .08 else "fire"), 1, 80)
                else: px(d, x, y, rgb(mat, 120) if k % 3 == 0 else (0, 0, 0, 0))
            if T <= 1:
                x, y = at(T)
                fl = 1 if f % 2 else 0
                glow(d, x - 1, y - 1, rgb("fire"), 3, 120); glow(d, x - 1 + fl, y - 3, rgb("fire_hi"), 2, 120)
                px(d, x - fl, y - 5, rgb("fire")); px(d, x, y - 6 - fl, rgb("fire_lo")); px(d, x, y - 1, rgb("white"))
                for e in range(3):
                    age = (f + e * 3) % 7
                    tt = max(0, T - e * .05)
                    ex, ey = at(tt)
                    glow(d, ex + math.sin(f + e) * 1.5, ey - 4 - age * 1.5, rgb("fire_hi" if age < 3 else "fire_lo"), 1, 90)
            else:
                k = (f + n * 10) % N - (N - 8)
                for e in range(5):
                    ang = -math.pi / 2 + (e - 2) * .45
                    glow(d, q[0] + math.cos(ang) * (2 + k * 1.5), q[1] + math.sin(ang) * (2 + k * 1.5), rgb("fire_hi" if k < 3 else "fire"))
    return animate(scene, draw)


def link_water(scene, pairs):
    """Corriente: una onda azul corre del material al elemento, con brillos en las crestas."""
    def draw(d, f):
        for n, (a, b, mat) in enumerate(pairs):
            p, q, nrm = endpoints(scene, a, b)
            L = math.dist(p, q)
            for k in range(int(L) + 1):
                t = k / L
                env = math.sin(t * math.pi)
                w = math.sin(k * .35 - f * .7 + n)
                x = p[0] + (q[0] - p[0]) * t + nrm[0] * w * 2.5 * env
                y = p[1] + (q[1] - p[1]) * t + nrm[1] * w * 2.5 * env
                col = rgb("water_hi") if w > .85 else rgb("water") if w > -.3 else rgb("water_lo")
                px(d, x, y, col); px(d, x, y + 1, rgb("water_lo"))
                if w > .7: glow(d, x, y - 1, rgb("water_hi"), 1, 110)
            glow(d, p[0] - 1, p[1] - 1, rgb(mat), 2)
            # una gotita que salta al llegar
            k = (f + n * 7) % 12
            if k < 6: px(d, q[0] + (k - 3) * .5, q[1] - 4 * math.sin(k / 6 * math.pi) - 1, rgb("water_hi"))
    return animate(scene, draw)


def link_electricity(scene, pairs):
    """Arco eléctrico: rayo quebrado que cambia de forma cada tres cuadros."""
    def draw(d, f):
        for n, (a, b, mat) in enumerate(pairs):
            p, q, nrm = endpoints(scene, a, b)
            r2 = random.Random(9 + n * 50 + f // 3)
            seg = max(4, int(math.dist(p, q) / 8))
            pts = [p]
            for k in range(1, seg):
                t = k / seg
                off = r2.uniform(-3.5, 3.5) * math.sin(t * math.pi)
                pts.append((p[0] + (q[0] - p[0]) * t + nrm[0] * off, p[1] + (q[1] - p[1]) * t + nrm[1] * off))
            pts.append(q)
            dim = f % 9 in (7, 8)
            for i in range(len(pts) - 1):
                line(d, pts[i], pts[i + 1], rgb("electricity", 120 if dim else 255), halo=True)
                line(d, pts[i], pts[i + 1], rgb("elec_hi", 110 if dim else 255))
            glow(d, p[0] - 1, p[1] - 1, rgb(mat), 2)
    return animate(scene, draw)


def link_earth(scene, pairs):
    """Raíz: crece por el paño del material al elemento, echa dos brotecitos, se sostiene y se borra."""
    def draw(d, f):
        for n, (a, b, mat) in enumerate(pairs):
            p, q, nrm = endpoints(scene, a, b)
            r2 = random.Random(31 + n)
            L = math.dist(p, q)
            path = []
            off = 0
            for k in range(int(L) + 1):
                if k % 4 == 0: off = max(-2.5, min(2.5, off + r2.choice((-1, 0, 1))))
                t = k / L
                path.append((p[0] + (q[0] - p[0]) * t + nrm[0] * off * math.sin(t * math.pi) * 1.4,
                             p[1] + (q[1] - p[1]) * t + nrm[1] * off * math.sin(t * math.pi) * 1.4))
            cyc = (f + n * 8) % N
            grow = min(1.0, cyc / 14)
            fade = 255 if cyc < 30 else 255 - (cyc - 30) * 40
            m = int(len(path) * grow)
            for i in range(m):
                x, y = path[i]
                px(d, x, y, rgb("earth_lo", fade)); px(d, x, y + 1, rgb("earth_lo", fade))
                if i % 2 == 0: px(d, x, y - 1, rgb("earth", fade))
            if 0 < m < len(path): glow(d, path[m - 1][0], path[m - 1][1], rgb("earth"), 1, 100)
            for bt, side in ((.35, 1), (.62, -1)):  # brotes
                i = int(len(path) * bt)
                if m > i:
                    g = min(4, (m - i) // 3)
                    for k in range(g):
                        x = path[i][0] + nrm[0] * side * (k + 1) + (k * .6)
                        y = path[i][1] + nrm[1] * side * (k + 1) - k * .4
                        px(d, x, y, rgb("earth_lo" if k < 3 else "earth", fade))
            glow(d, p[0] - 1, p[1] - 1, rgb(mat, fade), 2)
            if grow >= 1 and cyc < 24:
                for k in range(3):
                    px(d, q[0] + (k - 1) * 2, q[1] + 1 + (cyc - 18) * .3, rgb("earth_dust", 200))
    return animate(scene, draw)


def link_wind(scene, pairs):
    """Ráfaga: rayitas de viento cortas se deslizan del material al elemento por una curva, y rizan al llegar."""
    def draw(d, f):
        for n, (a, b, mat) in enumerate(pairs):
            p, q, nrm = endpoints(scene, a, b)
            at = lambda t, lane: (p[0] + (q[0] - p[0]) * t + nrm[0] * (6 * math.sin(t * math.pi) + lane * 3),
                                  p[1] + (q[1] - p[1]) * t + nrm[1] * (6 * math.sin(t * math.pi) + lane * 3))
            for s in range(4):
                lane = (-1, 0, 1, 0)[s]
                T = ((f + s * 9 + n * 4) % N) / N * 1.3 - .15
                for k in range(13):
                    t = T - k * .02
                    if not 0 <= t <= 1: continue
                    x, y = at(t, lane)
                    if t > .9:  # rizo al llegar
                        ang = (t - .9) * 40
                        x += math.cos(ang) * 1.5; y -= math.sin(ang) * 1.5
                    # Colores llenos: el verde agua a media transparencia sobre el bordó se ve gris.
                    col = rgb("wind_hi") if k < 2 else rgb("wind") if k < 8 else rgb("wind_lo")
                    px(d, x, y, col, 2 if k < 2 else 1)
            glow(d, p[0] - 1, p[1] - 1, rgb(mat), 2)
    return animate(scene, draw)


SAME = {"fire": same_fire, "water": same_water, "electricity": same_electricity, "earth": same_earth, "wind": same_wind}
LINK = {"fire": link_fire, "water": link_water, "electricity": link_electricity, "earth": link_earth, "wind": link_wind}
# Materiales de los dos ejemplos (coinciden con capture.gd).
SAME_MATS = {"fire": ("steel", "wood"), "water": ("copper", "gold"), "electricity": ("copper", "gold"), "earth": ("wood", "steel"), "wind": ("steel", "wood")}
LINK_MATS = {"fire": ("copper", "steel"), "water": ("steel", "gold"), "electricity": ("wood", "steel"), "earth": ("steel", "copper"), "wind": ("copper", "gold")}

for el in SAME:
    m1, m2 = SAME_MATS[el]
    save_gif(f"M-{el}", SAME[el](f"m-{el}", [(0, m1), (4, m2)]))
    l1, l2 = LINK_MATS[el]
    save_gif(f"E-{el}", LINK[el](f"e-{el}", [(0, 1, l1), (3, 4, l2)]))
print("OK")
