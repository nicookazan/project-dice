"""Bocetos animados de las sinergias (tema 7) sobre capturas reales de la mesa.
Uso: py -3.13 tools/art/bocetos-sinergias/anim.py (después de capture.gd). Escribe en test-results/bocetos-sinergias/out.
Todo se dibuja en una grilla lógica de 2 px (como el pixel art de la mesa) y se escala ×2 sin suavizar."""
import json, math, os, random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
CAP = ROOT / "test-results" / "bocetos-sinergias" / "cap"
OUT = ROOT / "test-results" / "bocetos-sinergias" / "out"
OUT.mkdir(parents=True, exist_ok=True)
DICE = json.loads((CAP / "dados.json").read_text(encoding="utf-8"))
CROP = (720, 330, 1082, 650)  # zona de los dados, sin el termo
COL = {"steel": "b8c4d4", "copper": "e89a5c", "gold": "f0c850", "wood": "b97a3c", "fire": "ff8e30", "water": "52bcf2",
       "electricity": "ffe24f", "earth": "d9a866", "wind": "a4e6c6", "white": "fff6dc"}
N = 30
MS = 70


def rgb(k, a=255):
    h = COL[k]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def center(scene, i):
    x, y, size, rot = DICE[scene][i]
    # A coordenadas lógicas (½) dentro del recorte.
    return ((x - CROP[0]) / 2, (y - CROP[1]) / 2, size / 2, rot)


def base(scene):
    return Image.open(CAP / f"{scene}.png").convert("RGBA").crop(CROP)


def layer():
    w, h = (CROP[2] - CROP[0]) // 2, (CROP[3] - CROP[1]) // 2
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def compose(bg, lay):
    up = lay.resize(bg.size, Image.NEAREST)
    out = bg.copy()
    out.alpha_composite(up)
    return out


def px(d, x, y, c, s=1):
    d.rectangle([int(x), int(y), int(x) + s - 1, int(y) + s - 1], fill=c)


def glow(d, x, y, c, s=1):
    """Punto con halo: un cuadrado tenue alrededor y el núcleo encima."""
    halo = (c[0], c[1], c[2], min(c[3], 95))
    d.rectangle([int(x) - 1, int(y) - 1, int(x) + s, int(y) + s], fill=halo)
    px(d, x, y, c, s)


def line(d, a, b, c, step=1.0, halo=False):
    n = max(1, int(math.dist(a, b) / step))
    for k in range(n + 1):
        t = k / n
        (glow if halo else px)(d, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, c)


def die_corners(cx, cy, size, rot, pad=1.5):
    h = size / 2 + pad
    pts = []
    for sx, sy in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
        x, y = sx * h, sy * h
        pts.append((cx + x * math.cos(rot) - y * math.sin(rot), cy + x * math.sin(rot) + y * math.cos(rot)))
    return pts


def perimeter_point(corners, t):
    t = t % 1.0
    seg = int(t * 4)
    f = t * 4 - seg
    a, b = corners[seg], corners[(seg + 1) % 4]
    return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)


def edge_toward(c1, c2, size):
    """Punto del borde de un dado mirando hacia el otro (aprox. círculo)."""
    dx, dy = c2[0] - c1[0], c2[1] - c1[1]
    L = math.hypot(dx, dy)
    r = size / 2 + 1
    return (c1[0] + dx / L * r, c1[1] + dy / L * r)


def save_gif(name, frames):
    w, h = frames[0].size
    sheet = Image.new("RGB", (w, h * 6))
    for k, f in enumerate(frames[:: max(1, len(frames) // 6)][:6]): sheet.paste(f.convert("RGB"), (0, k * h))
    pal = sheet.quantize(colors=255, method=Image.MEDIANCUT, dither=Image.NONE)
    out = [f.convert("RGB").quantize(palette=pal, dither=Image.NONE) for f in frames]
    out[0].save(OUT / f"{name}.gif", save_all=True, append_images=out[1:], duration=MS, loop=0, disposal=1)
    frames[N // 3].convert("RGB").save(OUT / f"{name}.png")
    print(name, len(out), os.path.getsize(OUT / f"{name}.gif") // 1024, "KB")


# ---------- Mismo dado ----------

def sparks(scene, items, seed=3):
    """A · Chispitas: tres o cuatro chispas que saltan del borde y caen, en el color del elemento y del material."""
    rnd = random.Random(seed)
    plan = []
    for (die, mat, el) in items:
        cx, cy, size, rot = center(scene, die)
        corners = die_corners(cx, cy, size, rot, 0)
        for k in range(6):
            t0 = rnd.randrange(N)
            p = perimeter_point(corners, rnd.random())
            ang = math.atan2(p[1] - cy, p[0] - cx) + rnd.uniform(-.5, .5)
            plan.append((t0, p, ang, rnd.uniform(.9, 1.4), el if k % 2 == 0 else mat))
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for (t0, p, ang, sp, col) in plan:
            age = (f - t0) % N
            if age > 7: continue
            x = p[0] + math.cos(ang) * sp * age * 1.6
            y = p[1] + math.sin(ang) * sp * age * 1.6 + 0.12 * age * age
            if age < 3:
                glow(d, x - math.cos(ang) * 2, y - math.sin(ang) * 2, rgb(col), 1)
                glow(d, x, y, rgb("white"), 2)
            elif age < 6:
                glow(d, x, y, rgb(col), 2 if age < 5 else 1)
            else:
                px(d, x, y, rgb(col, 160))
        frames.append(compose(bg, lay))
    return frames


def bolt(scene, items, seed=5):
    """B · Rayito: cada tanto un rayito corto cruza una esquina del dado (dos cuadros) y deja un resto tenue."""
    rnd = random.Random(seed)
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for n, (die, mat, el) in enumerate(items):
            cx, cy, size, rot = center(scene, die)
            corners = die_corners(cx, cy, size, rot, 1)
            phase = (f + n * 13) % 15
            if phase > 3: continue
            r2 = random.Random(seed * 100 + (f + n * 13) // 15 + n)
            ci = r2.randrange(4)
            a = perimeter_point(corners, ci / 4 - .07)
            b = perimeter_point(corners, ci / 4 + .07)
            out = (corners[ci][0] - cx, corners[ci][1] - cy)
            L = math.hypot(*out); out = (out[0] / L, out[1] / L)
            pts = [a]
            for k in range(1, 4):
                t = k / 4
                m = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                bulge = 7 * math.sin(t * math.pi) + r2.uniform(-1.5, 1.5)
                pts.append((m[0] + out[0] * bulge, m[1] + out[1] * bulge))
            pts.append(b)
            core = rgb("white") if phase < 2 else rgb(el, 150)
            for i in range(len(pts) - 1):
                if phase < 2:
                    line(d, pts[i], pts[i + 1], rgb(el), halo=True)
                line(d, pts[i], pts[i + 1], core)
            if phase == 0:
                px(d, corners[ci][0] - 1, corners[ci][1] - 1, rgb(mat), 2)
        frames.append(compose(bg, lay))
    return frames


def outline(scene, items):
    """C · Brillo en el borde: un trazo corto recorre el contorno del dado, mitad color del material y mitad del elemento."""
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for n, (die, mat, el) in enumerate(items):
            cx, cy, size, rot = center(scene, die)
            corners = die_corners(cx, cy, size, rot, 1.5)
            head = f / N + n * .5
            for k in range(16, -1, -1):
                t = head - k * .01
                p = perimeter_point(corners, t)
                c = rgb("white") if k < 2 else (rgb(el) if k < 9 else rgb(mat, 230 - k * 8))
                glow(d, p[0], p[1], c) if k < 9 else px(d, p[0], p[1], c)
        frames.append(compose(bg, lay))
    return frames


def score_burst(scene, items):
    """Al anotar (mismo dado): un destello del contorno y ocho chispas hacia afuera; después, quieto."""
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for n, (die, mat, el) in enumerate(items):
            age = f - 4 - n * 6
            if age < 0 or age > 10: continue
            cx, cy, size, rot = center(scene, die)
            corners = die_corners(cx, cy, size, rot, 1.5)
            if age < 3:
                for k in range(80):
                    p = perimeter_point(corners, k / 80)
                    glow(d, p[0], p[1], rgb("white") if age == 0 else rgb(el))
            for k in range(8):
                ang = k * math.pi / 4 + rot
                r = size / 2 + 2 + age * 2.2
                c = rgb("white") if age < 3 else (rgb(el) if k % 2 == 0 else rgb(mat))
                if age < 9: glow(d, cx + math.cos(ang) * r, cy + math.sin(ang) * r, c, 2 if age < 5 else 1)
        frames.append(compose(bg, lay))
    return frames


# ---------- Entre dados ----------

def dotted(scene, pairs):
    """D · Hilo de chispas: una línea de puntos que va del dado del material al del elemento, en movimiento."""
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for (a, b, mat, el) in pairs:
            ca, cb = center(scene, a), center(scene, b)
            p, q = edge_toward(ca, cb, ca[2]), edge_toward(cb, ca, cb[2])
            L = math.dist(p, q)
            n = int(L / 5)
            for k in range(n + 1):
                t = (k + (f % 5) / 5) / (n + 1)
                if t > 1: continue
                x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
                c = rgb(mat) if t < .5 else rgb(el)
                glow(d, x, y, c)
            # nodos en los dos extremos
            for e, c in [(p, mat), (q, el)]:
                px(d, e[0] - 1, e[1] - 1, rgb(c), 2)
                if f % 10 < 5: px(d, e[0] - 1, e[1] - 1, rgb("white"), 1)
        frames.append(compose(bg, lay))
    return frames


def arc(scene, pairs, seed=9):
    """E · Arco eléctrico: un rayito quebrado une los dos dados y cambia de forma cada pocos cuadros."""
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for n, (a, b, mat, el) in enumerate(pairs):
            ca, cb = center(scene, a), center(scene, b)
            p, q = edge_toward(ca, cb, ca[2]), edge_toward(cb, ca, cb[2])
            r2 = random.Random(seed + n * 50 + f // 3)
            nx, ny = -(q[1] - p[1]), q[0] - p[0]
            L = math.hypot(nx, ny); nx, ny = nx / L, ny / L
            seg = max(4, int(math.dist(p, q) / 8))
            pts = [p]
            for k in range(1, seg):
                t = k / seg
                off = r2.uniform(-3.5, 3.5) * math.sin(t * math.pi)
                pts.append((p[0] + (q[0] - p[0]) * t + nx * off, p[1] + (q[1] - p[1]) * t + ny * off))
            pts.append(q)
            dim = f % 9 in (7, 8)
            for i in range(len(pts) - 1):
                c = rgb(mat if i < len(pts) / 2 else el, 120 if dim else 255)
                line(d, pts[i], pts[i + 1], c, halo=True)
                line(d, pts[i], pts[i + 1], rgb("white", 110 if dim else 255))
        frames.append(compose(bg, lay))
    return frames


def pulse(scene, pairs):
    """F · Pulso: una bolita de luz viaja en curva del material al elemento, con estela, y chisporrotea al llegar."""
    bg = base(scene)
    frames = []
    for f in range(N):
        lay = layer(); d = ImageDraw.Draw(lay)
        for n, (a, b, mat, el) in enumerate(pairs):
            ca, cb = center(scene, a), center(scene, b)
            p, q = edge_toward(ca, cb, ca[2]), edge_toward(cb, ca, cb[2])
            nx, ny = -(q[1] - p[1]), q[0] - p[0]
            L = math.hypot(nx, ny); nx, ny = nx / L, ny / L
            bend = 8

            def at(t):
                return (p[0] + (q[0] - p[0]) * t + nx * bend * math.sin(t * math.pi),
                        p[1] + (q[1] - p[1]) * t + ny * bend * math.sin(t * math.pi))
            # rastro tenue fijo
            for k in range(0, 40, 4):
                x, y = at(k / 40)
                px(d, x, y, rgb(mat if k < 20 else el, 150))
            t = ((f + n * 7) % 15) / 11
            if t <= 1:
                for k in range(5):
                    tt = t - k * .035
                    if tt < 0: continue
                    x, y = at(tt)
                    c = rgb("white") if k == 0 else (rgb(mat) if tt < .5 else rgb(el))
                    glow(d, x - (1 if k == 0 else 0), y - (1 if k == 0 else 0), c, 2 if k < 2 else 1)
            else:
                age = (f + n * 7) % 15 - 11
                for k in range(6):
                    ang = k * math.pi / 3
                    glow(d, q[0] + math.cos(ang) * (2 + age * 2), q[1] + math.sin(ang) * (2 + age * 2), rgb(el) if age else rgb("white"))
        frames.append(compose(bg, lay))
    return frames


def calm(scene, items=(), pairs=()):
    """«Reducir destellos»: sin movimiento. Mismo dado, contorno fijo de dos colores; entre dados, línea de puntos quieta."""
    lay = layer(); d = ImageDraw.Draw(lay)
    for (die, mat, el) in items:
        cx, cy, size, rot = center(scene, die)
        corners = die_corners(cx, cy, size, rot, 1.5)
        for k in range(80):
            p = perimeter_point(corners, k / 80)
            if (k // 4) % 2 == 0: px(d, p[0], p[1], rgb(el if k < 40 else mat))
    for (a, b, mat, el) in pairs:
        ca, cb = center(scene, a), center(scene, b)
        p, q = edge_toward(ca, cb, ca[2]), edge_toward(cb, ca, cb[2])
        n = int(math.dist(p, q) / 5)
        for k in range(n + 1):
            t = k / n
            px(d, p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, rgb(mat if t < .5 else el))
    return compose(base(scene), lay)


# Mismo dado: Forja (hierro + fuego, dado 0), Conductor (cobre + electricidad, dado 1) y Raíz (madera + tierra, dado 3).
SAME = [(0, "steel", "fire"), (1, "copper", "electricity"), (3, "wood", "earth")]
# Entre dados: Temple (hierro 0 → agua 1) y Riego (madera 2 → agua 1); Descarga a tierra (cobre 0 → tierra 1) y Batea (oro 2 → agua 3).
PAIRS = [(0, 1, "steel", "water"), (2, 1, "wood", "water")]
PAIRS2 = [(0, 1, "copper", "earth"), (2, 3, "gold", "water")]

save_gif("A-chispitas", sparks("mismo", SAME))
save_gif("B-rayito", bolt("mismo", SAME))
save_gif("C-borde", outline("mismo", SAME))
save_gif("G-anotar-mismo", score_burst("mismo", SAME))
save_gif("D-hilo-1", dotted("entre", PAIRS))
save_gif("D-hilo-2", dotted("entre2", PAIRS2))
save_gif("E-arco-1", arc("entre", PAIRS))
save_gif("E-arco-2", arc("entre2", PAIRS2))
save_gif("F-pulso-1", pulse("entre", PAIRS))
save_gif("F-pulso-2", pulse("entre2", PAIRS2))
calm("mismo", items=SAME).convert("RGB").save(OUT / "H-calmo-mismo.png")
calm("entre2", pairs=PAIRS2).convert("RGB").save(OUT / "H-calmo-entre.png")
print("OK")
