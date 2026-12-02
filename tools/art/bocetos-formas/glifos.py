"""Dibujos internos de las medallas (bocetos del 28/11/2026). Dos juegos, A y B, uno por cada moneda pasiva.

Cada dibujo es una grilla chica de letras: '.' vacío, '#' marfil, 'o' hueco oscuro, y acentos de color
r rojo · b azul · g verde · y oro · s plata · t turquesa · n naranja. El relieve y el contorno los pone medallas.py.
"""
from __future__ import annotations

import math


class G:
    def __init__(self, w=17, h=17):
        self.w, self.h = w, h
        self.g = [["."] * w for _ in range(h)]

    def set(self, x, y, c="#"):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = c

    def rect(self, x, y, w, h, c="#"):
        for j in range(h):
            for i in range(w):
                self.set(x + i, y + j, c)

    def art(self, x, y, rows):
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c != ".":
                    self.set(x + i, y + j, c)
        return self

    def disc(self, cx, cy, r, c="#"):
        for y in range(self.h):
            for x in range(self.w):
                if math.hypot(x + .5 - cx, y + .5 - cy) <= r:
                    self.set(x, y, c)

    def ring(self, cx, cy, r0, r1, c="#", a0=0, a1=360):
        for y in range(self.h):
            for x in range(self.w):
                d = math.hypot(x + .5 - cx, y + .5 - cy)
                a = math.degrees(math.atan2(y + .5 - cy, x + .5 - cx)) % 360
                if r0 <= d <= r1 and a0 <= a <= a1:
                    self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c="#", w=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            for k in range(w):
                self.set(x + k, y, c)

    def die(self, x, y, s, v, c="#", pip="o"):
        self.rect(x, y, s, s, c)
        if s >= 11:
            for px, py in ((0, 0), (s - 1, 0), (0, s - 1), (s - 1, s - 1)):
                self.set(x + px, y + py, ".")
        if s >= 11:
            p, k = (2, (s - 2) // 2, s - 4), 2
        elif s >= 7:
            p, k = (1, s // 2, s - 2), 1
        else:
            p, k = (1, s // 2, s - 2), 1
        spots = {0: [], 1: [(1, 1)], 2: [(0, 0), (2, 2)], 3: [(0, 0), (1, 1), (2, 2)], 4: [(0, 0), (2, 0), (0, 2), (2, 2)],
                 5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)], 6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)]}
        for i, j in spots[v]:
            self.rect(x + p[i], y + p[j], k, k, pip)

    def text(self, x, y, s, c="#", scale=1):
        for ch in s:
            rows = FONT[ch]
            for j, row in enumerate(rows):
                for i, b in enumerate(row):
                    if b == "1":
                        self.rect(x + i * scale, y + j * scale, scale, scale, c)
            x += (len(rows[0]) + 1) * scale
        return self

    def rows(self):
        return ["".join(r) for r in self.g]


FONT = {k: v.split() for k, v in {
    "0": "01110 10001 10001 10001 10001 10001 01110", "1": "00100 01100 00100 00100 00100 00100 01110",
    "2": "01110 10001 00001 00110 01000 10000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
    "+": "000 000 010 111 010 000 000",
    "-": "000 000 000 111 000 000 000", "x": "000 000 101 010 101 000 000", "?": "01110 10001 00001 00110 00100 00000 00100",
    "$": "00100 01111 10100 01110 00101 11110 00100", "%": "11001 11010 00010 00100 01000 01011 10011",
}.items()}


def star(g, cx, cy, ro, ri, c="#", n=5):
    pts = []
    for i in range(n * 2):
        a = math.radians(-90 + i * 180 / n)
        r = ro if i % 2 == 0 else ri
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    poly(g, pts, c)


def poly(g, pts, c="#"):
    for y in range(g.h):
        for x in range(g.w):
            px, py, inside = x + .5, y + .5, False
            for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                if (y0 > py) != (y1 > py) and px < x0 + (py - y0) * (x1 - x0) / (y1 - y0):
                    inside = not inside
            if inside:
                g.set(x, y, c)


def loop_arrow(g, c="#"):
    """Flecha circular que envuelve el centro (17×17)."""
    g.ring(8.5, 8.5, 5.9, 8.1, c, 20, 320)
    g.art(11, 1, ["#####", ".####", "..###", "...##", "....#"])


ARROW_HEAD = ["#.....", "##....", "###...", "####..", "###...", "##....", "#....."]

# --------------------------------------------------------------------------------------------- juego A
A = {}
B = {}


def glyph(store, name, w=17, h=17):
    def deco(fn):
        def make():
            g = G(w, h)
            fn(g)
            return g
        store[name] = make
        return make
    return deco


# ---- combinaciones A: dados chicos (la escalera son barras, como eligió el autor)
@glyph(A, "pair")
def _(g):
    g.die(1, 5, 7, 2)
    g.die(9, 5, 7, 2)


@glyph(A, "twopair")
def _(g):
    g.die(1, 1, 7, 2)
    g.die(9, 1, 7, 2)
    g.die(1, 9, 7, 1, "y")
    g.die(9, 9, 7, 1, "y")


@glyph(A, "trio")
def _(g):
    g.die(5, 1, 7, 1)
    g.die(1, 9, 7, 1)
    g.die(9, 9, 7, 1)


@glyph(A, "straight")
def _(g):
    for i, h in enumerate((4, 7, 10, 13, 15)):
        g.rect(i * 4 - 1 if i else 0, 16 - h, 3 if i else 2, h)


@glyph(A, "full", 17, 13)
def _(g):
    for x in (0, 6, 12):
        g.die(x, 0, 5, 1)
    for x in (3, 9):
        g.die(x, 7, 5, 1, "y")


@glyph(A, "poker")
def _(g):
    for x, y in ((1, 1), (9, 1), (1, 9), (9, 9)):
        g.die(x, y, 7, 3)


@glyph(A, "generala")
def _(g):
    g.art(0, 1, [
        "#.......#.......#",
        "##.....###.....##",
        "##.....###.....##",
        "###...#####...###",
        "####.#######.####",
        "#################",
        "#################",
        "###############..",
        ".###############.",
        ".ooooooooooooooo.",
        ".##rr###bb###rr#.",
        ".###############."])


# ---- combinaciones B: fichas redondas agrupadas
def balls(g, spots, r=3.4):
    for x, y, c in spots:
        g.disc(x, y, r, c)
        g.set(int(x - 1.6), int(y - 1.6), "w")


@glyph(B, "pair")
def _(g):
    balls(g, [(4.5, 8.5, "#"), (12.5, 8.5, "#")], 3.9)


@glyph(B, "twopair")
def _(g):
    balls(g, [(4.5, 4.5, "#"), (12.5, 4.5, "#"), (4.5, 12.5, "y"), (12.5, 12.5, "y")])


@glyph(B, "trio")
def _(g):
    balls(g, [(8.5, 4.5, "#"), (4.5, 12, "#"), (12.5, 12, "#")], 3.7)


@glyph(B, "straight")
def _(g):
    for i in range(4):
        g.rect(i * 4 + 1, 12 - i * 4, 3, 5 + i * 4, "y" if i == 3 else "#")


@glyph(B, "full")
def _(g):
    balls(g, [(3, 5, "#"), (8.5, 5, "#"), (14, 5, "#"), (5.8, 12, "y"), (11.2, 12, "y")], 2.6)


@glyph(B, "poker")
def _(g):
    balls(g, [(8.5, 3.6, "#"), (3.6, 8.5, "#"), (13.4, 8.5, "#"), (8.5, 13.4, "#")], 3.1)


@glyph(B, "generala")
def _(g):
    star(g, 8.5, 9.2, 9.0, 3.9)
    g.disc(8.5, 9.4, 1.6, "r")


# ---- números
for n in range(1, 7):
    def _a(g, n=n):
        g.die(2, 2, 13, n)
    glyph(A, f"num_{n}")(_a)

    def _b(g, n=n):
        g.text(4, 1, str(n), "#", 2)
    glyph(B, f"num_{n}", 17, 16)(_b)


@glyph(A, "sixes")
def _(g):
    g.die(0, 4, 13, 6)
    g.rect(10, 0, 7, 7, "r")
    g.text(12, 0, "x", "#")


@glyph(B, "sixes", 17, 15)
def _(g):
    g.text(0, 1, "6", "#", 2)
    g.text(11, 2, "x", "r", 2)


@glyph(A, "even")
def _(g):
    g.disc(8.5, 8.5, 4.6, "y")
    for k in range(8):
        a = k * math.pi / 4
        g.line(round(8 + math.cos(a) * 6.2), round(8 + math.sin(a) * 6.2), round(8 + math.cos(a) * 8), round(8 + math.sin(a) * 8), "y")
    g.set(6, 7, "o")
    g.set(10, 7, "o")
    g.rect(7, 10, 3, 1, "o")


@glyph(B, "even", 17, 16)
def _(g):
    g.text(1, 0, "2")
    g.text(11, 0, "4")
    g.text(6, 9, "6")


@glyph(A, "odd")
def _(g):
    g.disc(7.5, 9, 7.8, "s")
    g.disc(11.5, 6.5, 6.4, ".")
    g.rect(14, 1, 1, 5, "w")
    g.rect(12, 3, 5, 1, "w")


@glyph(B, "odd", 17, 16)
def _(g):
    g.text(1, 0, "1")
    g.text(11, 0, "3")
    g.text(6, 9, "5")


# ---- materiales y gemas
GEM = ["...#########...", "..##ww##t####..", ".##ww###tt####.", "###############", "ooooooooooooooo", ".##t###t###t##.",
       "..##t##t##t##..", "...##t#t#t##...", "....##ttt##....", ".....##t##.....", "......###......", ".......#......."]


def gem(g, x, y, c="t"):
    g.art(x, y, [r.replace("#", c).replace("t", "#" if c != "#" else "t") for r in GEM])


@glyph(A, "metal")
def _(g):
    ingot = ["..########..", ".#ssssssss#.", "#ssssssssss#", "############"]
    g.art(2, 2, ingot)
    g.art(0, 10, [r.replace("s", "y") for r in ["..#####..", ".#sssss#.", "#sssssss#", "#########"]])
    g.art(8, 10, [r.replace("s", "n") for r in ["..#####..", ".#sssss#.", "#sssssss#", "#########"]])


@glyph(B, "metal")
def _(g):
    poly(g, [(4, 0.5), (13, 0.5), (17, 8.5), (13, 16.5), (4, 16.5), (0, 8.5)], "s")
    g.disc(8.5, 8.5, 5.0, "#")
    g.disc(8.5, 8.5, 3.2, "o")


@glyph(A, "elemental")
def _(g):
    g.art(0, 0, [
        "....r...........",
        "....rr..........",
        "...rrr..........",
        "..rrrrr....b....",
        ".rrnrrrr...b....",
        ".rnnnrrr..bbb...",
        "rrnnynnrr.bbb...",
        "rrnyyynrrbbbbb..",
        "rrnyyynrbbwbbbb.",
        ".rnnynnrbwbbbbb.",
        "..rrnrr.bbbbbbb.",
        "...rrr..bbbbbbb.",
        ".........bbbbb..",
        "..........bbb..."])


@glyph(B, "elemental")
def _(g):
    poly(g, [(9, 0), (15, 0), (10, 6.5), (14, 6.5), (3.5, 17), (7, 9.5), (3, 9.5)], "y")


@glyph(A, "gems", 15, 12)
def _(g):
    gem(g, 0, 0, "t")


@glyph(B, "gems")
def _(g):
    small = ["..###..", ".#w###.", "#######", ".#####.", "..###..", "...#..."]
    g.art(5, 1, [r.replace("#", "r") for r in small])
    g.art(0, 9, [r.replace("#", "g") for r in small])
    g.art(10, 9, [r.replace("#", "b") for r in small])


@glyph(A, "tempered_gem")
def _(g):
    poly(g, [(1, 1), (8.5, 0), (16, 1), (16, 9), (8.5, 17), (1, 9)], "s")
    g.art(4, 4, ["..rrrrr..", ".rwrrrrr.", "rrrrrrrrr", ".rrrrrrr.", "..rrrrr..", "...rrr...", "....r...."])


@glyph(B, "tempered_gem")
def _(g):
    g.art(5, 0, ["..###..", ".#w##t.", "#######", ".##t##.", "..###..", "...#..."])
    g.art(0, 8, [
        "sssssssssssssss..",
        ".ssssssssssssssss",
        "....sssssssssss..",
        "......sssssss....",
        "......sssssss....",
        ".....sssssssss...",
        "...sssssssssssss.",
        "...sssssssssssss."])


@glyph(A, "jeweler")
def _(g):
    g.ring(7, 7, 4.6, 7.0, "y")
    g.disc(7, 7, 4.6, "b")
    g.art(4, 4, [".###.", "#w###", "#####", ".###.", "..#.."])
    for k in range(5):
        g.rect(11 + k, 11 + k, 3, 2, "n")


@glyph(B, "jeweler")
def _(g):
    g.ring(8.5, 11, 3.8, 6.0, "y")
    g.art(5, 0, ["..###..", ".#w###.", "#######", ".##t##.", "..###..", "...#..."])


# ---- reglas
@glyph(A, "straight4")
def _(g):
    for i, h in enumerate((5, 8, 11, 14)):
        g.rect(i * 4, 15 - h, 3, h)
    for y in range(0, 15, 2):
        g.set(16, y, "#")


@glyph(B, "straight4")
def _(g):
    g.text(0, 0, "4", "#", 2)
    for i in range(3):
        g.rect(8 + i * 3, 12 - i * 4, 3, 5 + i * 4, "y")


@glyph(A, "wildcard")
def _(g):
    g.rect(1, 1, 15, 15)
    for x, y in ((1, 1), (15, 1), (1, 15), (15, 15)):
        g.set(x, y, ".")
    g.text(6, 5, "?", "o")


@glyph(B, "wildcard")
def _(g):
    g.art(0, 1, [
        "......rrr........",
        "..bb..rrrr..gg...",
        ".bbbb.rrrr.gggg..",
        "ybbbbbrrrrgggggy.",
        "...bbbrrrrggg....",
        "....bbrrrrgg.....",
        ".....brrrrg......",
        "....#########....",
        "....#########....",
        "....##o###o##....",
        "....#########....",
        "....##ooooo##....",
        ".....#######.....",
        "......#####......"])


@glyph(A, "free_reroll")
def _(g):
    g.ring(8.5, 8.5, 6.0, 8.3, "y", 25, 320)
    g.art(11, 0, ["yyyyyy", ".yyyyy", "..yyyy", "...yyy", "....yy"])
    g.die(5, 5, 7, 1)


@glyph(B, "free_reroll")
def _(g):
    g.die(4, 6, 9, 5)
    wing = ["ss....", "ssss..", "sssss.", ".sssss", "..ssss", "...sss"]
    g.art(-2, 0, wing)
    g.art(13, 0, [r[::-1] for r in wing])


@glyph(A, "pair_double")
def _(g):
    g.die(1, 0, 7, 2)
    g.die(9, 0, 7, 2)
    g.rect(5, 8, 7, 1, "y")
    g.die(1, 10, 7, 2, "y")
    g.die(9, 10, 7, 2, "y")


@glyph(B, "pair_double")
def _(g):
    g.rect(0, 0, 11, 11, "y")
    g.rect(2, 2, 7, 7, "o")
    g.die(5, 5, 12, 2)


# ---- tiradas y manos
@glyph(A, "first_roll")
def _(g):
    g.die(0, 6, 11, 5)
    g.rect(9, 0, 8, 11, "r")
    g.text(11, 2, "1", "#")


@glyph(B, "first_roll")
def _(g):
    g.rect(2, 0, 2, 17, "s")
    g.rect(4, 1, 13, 10, "r")
    g.text(8, 2, "1", "#")


@glyph(A, "unused_rolls")
def _(g):
    for i, full in enumerate((False, False, False)):
        x = i * 6
        g.rect(x, 5, 5, 7, "#")
        g.rect(x + 1, 6, 3, 5, "o")


@glyph(B, "unused_rolls")
def _(g):
    g.die(0, 6, 11, 5)
    g.art(10, 0, ["yyyyyyy", "yyyyyyy", "....yy.", "...yy..", "..yy...", "yyyyyyy", "yyyyyyy"])


@glyph(A, "last_roll", 13, 17)
def _(g):
    g.art(0, 0, [
        "yyyyyyyyyyyyy",
        "yyyyyyyyyyyyy",
        ".###########.",
        ".#ooooooooo#.",
        "..#ooooooo#..",
        "...#nnnnn#...",
        "....#nnn#....",
        ".....#n#.....",
        ".....#n#.....",
        "....#ono#....",
        "...#oonoo#...",
        "..#oonnnoo#..",
        ".#oonnnnnoo#.",
        ".#nnnnnnnnn#.",
        ".###########.",
        "yyyyyyyyyyyyy",
        "yyyyyyyyyyyyy"])


@glyph(B, "last_roll")
def _(g):
    g.rect(1, 0, 2, 17, "s")
    for j in range(4):
        for i in range(5):
            g.rect(3 + i * 3, 1 + j * 3, 3, 3, "#" if (i + j) % 2 == 0 else "o")


@glyph(A, "second_hand")
def _(g):
    g.art(0, 2, [
        "..##.......",
        "..##.##....",
        "..##.##.##.",
        "..##.##.##.",
        "..########.",
        "##.#######.",
        "##########.",
        ".#########.",
        "..########.",
        "...######..",
        "...yyyyyy.."])
    g.text(12, 1, "2", "y")


@glyph(B, "second_hand")
def _(g):
    g.text(0, 1, "2", "#", 2)
    g.art(11, 2, ["#.....", "##....", "###...", "####..", "###...", "##....", "#....."])
    g.rect(0, 16, 17, 1, "y")


@glyph(A, "extra_roll_perm")
def _(g):
    g.ring(8.5, 8.5, 5.8, 8.4, "#", 25, 320)
    g.art(11, 0, ["######", ".#####", "..####", "...###", "....##"])
    g.rect(7, 5, 3, 7, "y")
    g.rect(5, 7, 7, 3, "y")


@glyph(B, "extra_roll_perm")
def _(g):
    g.die(0, 4, 13, 5)
    g.rect(12, 0, 3, 9, "y")
    g.rect(9, 3, 9, 3, "y")


@glyph(A, "reserve_roll")
def _(g):
    g.rect(7, 0, 3, 3, "y")
    g.art(4, 3, ["yyyyyyyyy", ".yyyyyyy.", "..yyyyy..", "...yyy...", "....y...."])
    g.die(5, 7, 7, 3)
    g.art(0, 10, ["nn.............nn", "nn.............nn", "nn.............nn", "nn.............nn",
                  "nnnnnnnnnnnnnnnnn", "nnnnnnnnnnnnnnnnn", ".nnnnnnnnnnnnnnn."])


@glyph(B, "reserve_roll")
def _(g):
    g.die(6, 0, 7, 5)
    g.art(2, 6, [
        "yyyyyyyyyyyyy",
        "ooooooooooooo",
        ".nnnnnnnnnnn.",
        ".nnnnnnnnnnn.",
        "..nnnnnnnnn..",
        "..nnnnnnnnn..",
        "..yyyyyyyyy..",
        "..nnnnnnnnn..",
        "...nnnnnnn...",
        "...nnnnnnn..."])


@glyph(A, "served")
def _(g):
    g.art(0, 1, [
        "........y........",
        ".......yyy.......",
        "......#####......",
        "....##ww#####....",
        "...#ww########...",
        "..#w###########..",
        "..#############..",
        ".###############.",
        ".###############.",
        "ooooooooooooooooo",
        "sssssssssssssssss",
        ".sssssssssssssss.",
        ".....sssssss....."])


@glyph(B, "served")
def _(g):
    g.die(5, 3, 9, 6)
    g.art(0, 2, ["yyyy.", ".....", "yyyyy", ".....", "yyy.."])
    g.rect(0, 13, 17, 2, "s")
    g.rect(3, 15, 11, 1, "s")


@glyph(A, "extra_hand")
def _(g):
    g.art(0, 0, [
        ".....##.........",
        "..##.##.##......",
        "..##.##.##.##...",
        "..##.##.##.##...",
        "..##.##.##.##...",
        "..##.##.##.##...",
        "..###########...",
        "##.##########...",
        "#############...",
        ".############...",
        "..##########....",
        "...########.....",
        "...########.....",
        "...yyyyyyyy....."])
    g.rect(13, 10, 2, 7, "y")
    g.rect(10, 13, 7, 2, "y")


@glyph(B, "extra_hand")
def _(g):
    g.art(0, 0, [
        ".....##.##.....",
        "..##.##.##.....",
        "..##.##.##.##..",
        "..##.##.##.##..",
        "..##.##.##.##..",
        "..###########..",
        "##.##########..",
        "#############..",
        ".############..",
        "..###########..",
        "..##########...",
        "...########....",
        "...########....",
        "...yyyyyyyy...."])
    g.text(5, 6, "3", "o")


# ---- crecen o se gastan (A conserva los motivos del autor para Veterana, Acumulada y Cazajefes)
@glyph(A, "veteran")
def _(g):
    g.art(2, 0, [
        "rr.........bb",
        "rrr.......bbb",
        ".rrr.....bbb.",
        "..rrr...bbb..",
        "...rrr.bbb...",
        "....rrbbb....",
        "....yyyyy....",
        "..yyyyyyyyy..",
        ".yyyy#yyyyyy.",
        ".yyy###yyyyy.",
        "yy#######yyyy",
        ".yy#####yyyy.",
        ".yy##y##yyyy.",
        "..yyyyyyyyy..",
        "....yyyyy...."])


@glyph(B, "veteran")
def _(g):
    for k, c in enumerate(("y", "#", "#")):
        y = k * 5
        poly(g, [(0, y + 5), (8.5, y), (17, y + 5), (17, y + 8), (8.5, y + 3.2), (0, y + 8)], c)


@glyph(A, "accumulated")
def _(g):
    g.rect(0, 11, 4, 6)
    g.rect(5, 8, 4, 9)
    g.rect(11, 6, 4, 11, "y")
    g.art(9, 0, ["....y....", "...yyy...", "..yyyyy..", ".yyyyyyy.", "yyyyyyyyy"])


@glyph(B, "accumulated")
def _(g):
    for x, y in ((6, 0), (3, 6), (9, 6), (0, 12), (6, 12), (12, 12)):
        g.rect(x, y, 5, 5, "y" if y == 0 else "#")


@glyph(A, "streak")
def _(g):
    g.art(2, 0, [
        "......r......",
        "......rr.....",
        ".....rrrr....",
        "..r..rrrrr...",
        "..rrrrrrrr...",
        ".rrrrnrrrrr..",
        ".rrrnnrrrrrr.",
        "rrrnnnnrnrrr.",
        "rrnnnnnnnnrr.",
        "rrnnyynnnnrrr",
        "rrnyyyyynnrr.",
        "rrnyyyyyynrr.",
        ".rnyy##yynr..",
        "..rny##ynr...",
        "...rrnnrr....",
        ".....rr......"])


@glyph(B, "streak")
def _(g):
    for k, c in enumerate(("#", "#", "y")):
        x = k * 6
        poly(g, [(x, 2), (x + 3, 2), (x + 6.5, 8.5), (x + 3, 15), (x, 15), (x + 3.5, 8.5)], c)


@glyph(A, "bosshunter")
def _(g):
    g.art(3, 0, [
        ".....w.....",
        "....###....",
        "....#s#....",
        "....#s#....",
        "....#s#....",
        "....#s#....",
        "....#s#....",
        "....#s#....",
        "....#s#....",
        "yyyyyyyyyyy",
        "y...yyy...y",
        "....nnn....",
        "....nnn....",
        "....nnn....",
        "...yyyyy...",
        "....yyy...."])


@glyph(B, "bosshunter")
def _(g):
    g.art(1, 0, [
        "....#######....",
        "..###########..",
        ".#############.",
        "###############",
        "###ooo###ooo###",
        "##ooooo#ooooo##",
        "##oorro#orroo##",
        "###ooo###ooo###",
        "#######o#######",
        ".#####ooo#####.",
        "..###########..",
        "...#o#o#o#o#...",
        "...#o#o#o#o#...",
        "....#######...."])


@glyph(A, "spent")
def _(g):
    g.disc(8.5, 8.5, 8.3, "y")
    g.disc(8.5, 8.5, 5.8, "#")
    g.art(5, 0, ["...oo", "..oo.", ".oo..", ".ooo.", "...oo", "..ooo", ".ooo.", "ooo..", ".oo..", "..oo.", "..ooo", "...oo", "..oo.", ".oo..", ".oo..", "oo...", "oo..."])


@glyph(B, "spent")
def _(g):
    g.rect(6, 0, 5, 2, "s")
    g.rect(3, 2, 11, 15, "s")
    g.rect(5, 4, 7, 11, "o")
    g.rect(5, 12, 7, 3, "r")
    g.rect(5, 9, 7, 2, "n")


# ---- bonos según lo que tenés
@glyph(A, "flat_mult", 17, 15)
def _(g):
    g.text(0, 0, "+", "y", 2)
    g.text(8, 0, "1", "#", 2)


@glyph(B, "flat_mult")
def _(g):
    for k in range(11):
        g.rect(1 + k, 4 + k, 3, 2, "#")
        g.rect(11 - k, 4 + k, 3, 2, "#")
    g.rect(13, 0, 2, 6, "y")
    g.rect(11, 2, 6, 2, "y")


@glyph(A, "thermos")
def _(g):
    g.art(2, 0, [
        "......rr....",
        "....oooooo..",
        "....oooooo..",
        "ssssyyyyyy..",
        "s...#wssss..",
        "s...#wssss..",
        "s...#wssss..",
        "s...#wssss..",
        "s...#wssss..",
        "s...#wssss..",
        "s...#wssss..",
        "....#wssss..",
        "....#wssss..",
        "....yyyyyy..",
        "....oooooo.."])


@glyph(B, "thermos", 19, 17)
def _(g):
    g.art(0, 0, [
        "......rr...........",
        "....oooooo.........",
        "....oooooo.........",
        "ssssyyyyyy.........",
        "s...#wssss.........",
        "s...#wssss.....y...",
        "s...#wssss....yyy..",
        "s...#wssss..yyyyyyy",
        "s...#wssss...yyyyy.",
        "s...#wssss....yyy..",
        "s...#wssss...yy.yy.",
        "....#wssss.........",
        "....#wssss.........",
        "....yyyyyy.........",
        "....oooooo........."])


@glyph(A, "collection")
def _(g):
    for x, y, c in ((0, 0, "y"), (9, 0, "s"), (0, 9, "n"), (9, 9, "#")):
        g.disc(x + 4, y + 4, 3.9, c)
        g.disc(x + 4, y + 4, 1.4, "o")


@glyph(B, "collection")
def _(g):
    g.art(0, 2, [
        ".#######.#######.",
        "########n########",
        "##yy####n####ss##",
        "#yyyy###n###ssss#",
        "##yy####n####ss##",
        "########n########",
        "##nn####n####rr##",
        "#nnnn###n###rrrr#",
        "##nn####n####rr##",
        "########n########",
        "nnnnnnnnnnnnnnnnn",
        ".nnnnnn...nnnnnn."])


@glyph(A, "level_veteran")
def _(g):
    for i in range(4):
        g.rect(i * 4, 13 - i * 3, 4, 4 + i * 3, "#")
    g.rect(13, 0, 1, 4, "w")
    g.art(5, 0, ["yyyyyyyy", ".yyyyyyy", "..yyyyyy", "...yyyyy"])


@glyph(B, "level_veteran")
def _(g):
    poly(g, [(0, 17), (6.5, 6), (9, 9.5), (11.5, 7), (17, 17)], "#")
    poly(g, [(4, 10.5), (6.5, 6), (8.4, 9), (7, 11), (6, 10)], "b")
    g.rect(6, 0, 1, 7, "s")
    g.art(7, 0, ["rrrr", "rrrrr", "rrrr"])


@glyph(A, "leftovers")
def _(g):
    for x, y in ((0, 0), (6, 0), (0, 6), (6, 6)):
        g.rect(x, y, 5, 5, "s")
        g.rect(x + 2, y + 2, 1, 1, "o")
    g.die(10, 10, 7, 1, "y")


@glyph(B, "leftovers")
def _(g):
    g.die(0, 1, 9, 3)
    poly(g, [(12.5, 6.5), (17, 11.5), (12, 16.5), (7.5, 11.5)], "y")
    g.rect(12, 11, 1, 1, "o")


@glyph(A, "interest", 17, 16)
def _(g):
    g.text(1, 2, "$", "#", 2)
    g.art(11, 0, ["..g..", ".ggg.", "ggggg", ".ggg.", ".ggg.", ".ggg."])


@glyph(B, "interest")
def _(g):
    g.disc(8.5, 12.5, 4.6, "y")
    g.rect(8, 11, 1, 4, "o")
    g.rect(8, 3, 2, 6, "g")
    g.art(1, 1, ["ggg....", "ggggg..", ".gggggg", "...ggg."])
    g.art(10, 0, ["....ggg", "..ggggg", "gggggg.", ".ggg..."])


# ---- plata, tienda y bolsillos
@glyph(A, "gold")
def _(g):
    for y in (11, 7, 3):
        g.rect(1, y + 1, 15, 3, "y")
        g.rect(3, y, 11, 1, "w")
        g.rect(3, y + 4, 11, 1, "n")


@glyph(B, "gold", 15, 16)
def _(g):
    g.text(2, 1, "$", "y", 2)


@glyph(A, "free_renewal")
def _(g):
    g.ring(8.5, 8.5, 5.8, 8.4, "#", 25, 160)
    g.ring(8.5, 8.5, 5.8, 8.4, "#", 205, 340)
    g.art(12, 1, ["#####", ".####", "..###", "...##"])
    g.art(0, 12, ["##...", "###..", "####.", "#####"])
    g.text(6, 5, "0", "y")


@glyph(B, "free_renewal")
def _(g):
    g.rect(0, 3, 17, 11, "#")
    for y in (7, 8, 9):
        g.set(0, y, ".")
        g.set(16, y, ".")
    for y in range(4, 13, 2):
        g.set(12, y, "o")
    star(g, 6.5, 9, 5.0, 2.2, "r")


@glyph(A, "vendor_gift")
def _(g):
    g.art(0, 0, [
        "....yy.....yy....",
        "...y..y...y..y...",
        "...y...y.y...y...",
        "....yyyyyyyyy....",
        ".rrrrrryyyrrrrrr.",
        ".rrrrrryyyrrrrrr.",
        ".rrrrrryyyrrrrrr.",
        ".oooooooooooooooo",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr..",
        "..rrrrryyyrrrrr.."])


@glyph(B, "vendor_gift")
def _(g):
    poly(g, [(0, 8.5), (5, 2), (17, 2), (17, 15), (5, 15)], "#")
    g.disc(4, 8.5, 1.4, "o")
    g.text(7, 5, "-1", "r")


@glyph(A, "collector")
def _(g):
    g.disc(8.5, 4.5, 4.4, "y")
    g.rect(8, 3, 1, 4, "o")
    g.art(0, 9, [
        "...............##",
        "##............###",
        "###...####...###.",
        ".####.#####.###..",
        "..#############..",
        "...###########...",
        ".....########....",
        ".....yyyyyyy....."])


@glyph(B, "collector")
def _(g):
    g.art(0, 0, [
        "....y.......y....",
        "...yyy.....yyy...",
        "....yssssssy.....",
        "...ssssssssssss..",
        "..ssssssssssssss.",
        "..nnnnnnnnnnnnn..",
        ".nnnnnnnnnnnnnnn.",
        "nnnnnnnyynnnnnnnn",
        "nnnnnnyyyynnnnnnn",
        "nnnnnnyyyynnnnnnn",
        "nnnnnnnyynnnnnnnn",
        "nnnnnnnnnnnnnnnnn",
        ".nnnnnnnnnnnnnnn.",
        "..nnnnnnnnnnnnn.."])


@glyph(A, "discount")
def _(g):
    poly(g, [(0, 8.5), (6, 1), (17, 1), (17, 16), (6, 16)], "#")
    g.disc(3.8, 8.5, 1.3, "o")
    g.text(8, 5, "%", "r")


@glyph(B, "discount")
def _(g):
    g.ring(3.4, 3.4, 1.4, 3.6, "r")
    g.ring(3.4, 13.6, 1.4, 3.6, "r")
    for k in range(10):
        g.rect(6 + k, 5 + k * 3 // 4, 2, 2, "s")
        g.rect(6 + k, 11 - k * 3 // 4, 2, 2, "w")
    g.set(9, 8, "o")


def pocket(g, n):
    g.art(0, 2, [
        "yyyyyyyyyyyyyyyyy",
        "bbbbbbbbbbbbbbbbb",
        "b#b#b#b#b#b#b#b#b",
        "bbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbbb",
        ".bbbbbbbbbbbbbbb.",
        "..bbbbbbbbbbbbb..",
        "....bbbbbbbbb....",
        "......bbbbb......"])
    g.text(5, 6, "+", "y")
    g.text(9, 6, str(n), "#")


@glyph(A, "pocket")
def _(g):
    pocket(g, 2)


@glyph(A, "pocket_small")
def _(g):
    pocket(g, 1)


@glyph(B, "pocket")
def _(g):
    g.ring(8.5, 5, 2.6, 4.6, "n", 180, 360)
    g.rect(1, 5, 15, 12, "n")
    g.rect(1, 8, 15, 1, "o")
    g.text(4, 10, "+2", "#")


@glyph(B, "pocket_small", 13, 15)
def _(g):
    g.ring(6.5, 5, 1.8, 3.6, "n", 180, 360)
    g.rect(1, 5, 11, 10, "n")
    g.rect(1, 7, 11, 1, "o")
    g.text(3, 8, "+1", "#")


# --------------------------------------------------------------------------------------------- segunda tanda (30/11/2026)
# Solo juego B (insignias): elementos y materiales puntuales, números, stickers, jefes, riesgo, legendarias e icónicas.
def centered(g, rows, dy=0):
    """Pega `rows` centrado en la grilla (las filas se completan a lo ancho de la más larga)."""
    w = max(len(r) for r in rows)
    rows = [r.ljust(w, ".") for r in rows]
    g.art((g.w - w) // 2, (g.h - len(rows)) // 2 + dy, rows)


@glyph(B, "fire_brazier")
def _(g):
    centered(g, [
        "......r......",
        ".....rr......",
        ".....rrr.....",
        "....rrrr..r..",
        "...rrrrr..rr.",
        "...rrrnrr.rr.",
        "..rrrnnrrrrr.",
        "..rrnnnnrrrr.",
        ".rrrnnynnrrr.",
        ".rrnnyyynnrr.",
        ".rrnyyyyynrr.",
        ".rrnyywyynrr.",
        "..rnyyyyynr..",
        "..rrnnyynrr..",
        "...rrnnnrr...",
        "....rrrrr...."])


@glyph(B, "water_sudestada")
def _(g):
    centered(g, [
        "......b......",
        ".....bbb.....",
        "....bbbbb....",
        "...bwbbbbb...",
        "..bwbbbbbbb..",
        "..bbbbbbbbb..",
        "..bbbbbbbbb..",
        "...bbbbbbb...",
        "....bbbbb....",
        ".............",
        "##..###..###.",
        "..##...##...#",
        ".............",
        "##..###..###.",
        "..##...##...#"])


@glyph(B, "earth_terruno")
def _(g):
    centered(g, [
        "....g...g....",
        "...ggg.ggg...",
        "....gg.gg....",
        "......g......",
        "...nnngnnn...",
        ".nnnnnnnnnnn.",
        "nnnynnnnnnonn",
        "nnnnnnnnnnnnn",
        "nnonnnnnynnnn",
        "nnnnnnnnnnnnn",
        ".nnnnnonnnnn.",
        "..nnnnnnnnn.."])


@glyph(B, "wind_pampero")
def _(g):
    centered(g, [
        "...sssss.........",
        "..s.....s........",
        "........s........",
        "sssssssss........",
        ".................",
        "...sssssssssss...",
        "..............s..",
        "..........s...s..",
        "...........sss...",
        ".................",
        "ssssssssss.......",
        "..........s......",
        "......s...s......",
        ".......sss......."])


@glyph(B, "electric_storm")
def _(g):
    centered(g, [
        "....####.......",
        "..##w######....",
        ".###########...",
        "##############.",
        ".#############.",
        "...yyyy........",
        "..yyyy.........",
        ".yyyyyyy.......",
        "....yyy..yyyy..",
        "...yyy..yyyy...",
        "..yy...yyyyyyy.",
        ".y........yyy..",
        ".........yyy...",
        "........yy.....",
        ".......y......."])


@glyph(B, "iron_forge")
def _(g):
    centered(g, [
        "......y..y.......",
        ".......yy........",
        "sssssssssssss....",
        "swsssssssssssssss",
        ".sssssssssssssss.",
        "..ssssssssssss...",
        ".....ssssss......",
        ".....ssssss......",
        ".....ssssss......",
        "....ssssssss.....",
        "..ssssssssssss...",
        "..ssssssssssss..."])


@glyph(B, "copper_wire")
def _(g):
    centered(g, [
        "n..............",
        ".n.............",
        "..nnnnnnnnnnn..",
        ".nwn.......nnn.",
        "..nnnnnnnnnnn..",
        ".nnn.......nnn.",
        "..nnnnnnnnnnn..",
        ".nnn.......nnn.",
        "..nnnnnnnnnnn..",
        ".nnn.......nnn.",
        "..nnnnnnnnnnn..",
        ".............n.",
        "..............n"])


@glyph(B, "gold_fever")
def _(g):
    centered(g, [
        "..........w....",
        ".........www...",
        "..........w....",
        "...yyyyy.......",
        "..yyyyyyyy.....",
        ".yywyyyyyyy....",
        ".ywyyyyyyyyy...",
        "yyyyyyyyyyyyy..",
        "yyyyyyyyoyyyyy.",
        ".yyyyyyyyyyyy..",
        "..yyyyyyyyyy...",
        "....yyyyyy....."])


@glyph(B, "wood_quebracho")
def _(g):
    g.disc(8.5, 8.5, 7.9, "n")
    g.ring(8.5, 8.5, 5.0, 5.9, "#")
    g.ring(8.5, 8.5, 2.3, 3.2, "#")
    g.set(8, 8, "o")
    g.line(9, 9, 15, 14, "o")


@glyph(B, "aces")
def _(g):
    centered(g, [
        "..y...y...y..",
        "..yy.yyy.yy..",
        "..yyyyyyyyy..",
        "..yyyyyyyyy..",
        ".............",
        "....rrrrr....",
        "...rrrrrrr...",
        "..rrwrrrrrr..",
        "..rwrrrrrrr..",
        "..rrrrrrrrr..",
        "..rrrrrrrrr..",
        "...rrrrrrr...",
        "....rrrrr...."])


@glyph(B, "lucky_number")
def _(g):
    for cx, cy in ((5.0, 5.0), (12.0, 5.0), (5.0, 12.0), (12.0, 12.0)):
        g.disc(cx, cy, 4.1, "g")
    g.disc(8.5, 8.5, 2.0, "y")
    g.set(3, 3, "w")


@glyph(B, "full_moon")
def _(g):
    g.disc(8.5, 8.5, 7.9, "y")
    for x, y in ((5, 5), (10, 4), (11, 10), (6, 11), (8, 8)):
        g.set(x, y, "n")
        g.set(x + 1, y, "n")
    g.set(4, 3, "w")
    g.set(3, 4, "w")


@glyph(B, "long_brew")
def _(g):
    centered(g, [
        "...........s.",
        "..........s..",
        ".........s...",
        "...nnnnnysn..",
        "..nggggggsgn.",
        "..nnnnnnnnnn.",
        ".nnwnnnnnnnnn",
        ".nwnnnnnnnnnn",
        ".nnnnnnnnnnnn",
        "..nnnnnnnnnn.",
        "...nnnnnnnn..",
        ".....nnnn...."])


@glyph(B, "yerba")
def _(g):
    centered(g, [
        ".......g.........",
        "......ggg........",
        ".....ggwgg..gg...",
        ".....gggggggggg..",
        "......ggg.ggwg...",
        "...gg..g.........",
        "..gwgg.g..ggg....",
        ".ggggggg.ggggg...",
        "..gggg.gggggg....",
        ".......g.........",
        ".......g........."])


@glyph(B, "eternal_brewer")
def _(g):
    centered(g, [
        "....rr.....",
        "..oooooo...",
        "ssyyyyyy...",
        "s.#wssss...",
        "s.#wssss...",
        "s.#wssss...",
        "s.#wssss...",
        "..#wssss...",
        "..yyyyyy...",
        "..oooooo...",
        "...........",
        ".yy...yy...",
        "y..y.y..y..",
        "y...y...y..",
        ".yy...yy..."])


@glyph(B, "fans")
def _(g):
    centered(g, [
        "s.............s",
        ".s...........s.",
        "..s.........s..",
        "...#########...",
        "..###########..",
        "..bbbbbbbbbbb..",
        "..###########..",
        "..bbbbbbbbbbb..",
        "..###########..",
        "..bbbbbbbbbbb..",
        "...#########...",
        "....yyyyyyy...."])


@glyph(B, "counterpower")
def _(g):
    g.ring(8.5, 8.5, 6.4, 8.4, "r")
    g.art(5, 4, [".#.#.#.", ".#.#.#.", "##.#.#.", "#######", "#######", ".#####.", "..###.."])
    g.line(3, 3, 13, 13, "r", 2)


@glyph(B, "on_credit")
def _(g):
    centered(g, [
        ".###########.",
        "s###########.",
        ".#ooooooo###.",
        "s###########.",
        ".#ooooo##rr#.",
        "s#######rrrr.",
        ".#ooooo#rr##.",
        "s########rr#.",
        ".#ooo##rrrr#.",
        "s#######rr##.",
        ".###########.",
        ".###########."])


@glyph(B, "all_or_nothing")
def _(g):
    g.disc(8.5, 8.5, 7.9, "y")
    for y in range(g.h):
        for x in range(9, g.w):
            if g.g[y][x] == "y":
                g.set(x, y, "o")
    g.ring(8.5, 8.5, 6.6, 7.9, "#")
    g.set(4, 4, "w")


@glyph(B, "the_house")
def _(g):
    g.disc(8.5, 8.5, 7.9, "r")
    g.ring(8.5, 8.5, 4.2, 5.3, "#")
    for a in range(0, 360, 60):
        x = 8.5 + math.cos(math.radians(a)) * 6.8
        y = 8.5 + math.sin(math.radians(a)) * 6.8
        g.rect(int(x) - 1, int(y) - 1, 2, 2, "#")
    g.disc(8.5, 8.5, 2.3, "y")


@glyph(B, "napa")
def _(g):
    centered(g, [
        "....y...y....",
        ".....y.y.....",
        "......y......",
        "..rrrr#rrrr..",
        ".rrrrr#rrrrr.",
        ".rwrrr#rrrrr.",
        ".rrrrr#rrrrr.",
        ".#####y#####.",
        ".rrrrr#rrrrr.",
        ".rrrrr#rrrrr.",
        ".rrrrr#rrrrr.",
        "..rrrr#rrrr.."])


@glyph(B, "orbit")
def _(g):
    centered(g, [
        "..............sss",
        "............ss...",
        "......nnnnnsn....",
        "....nnwnnnsnnn...",
        "...nnwnnnsnnnnn..",
        "...nnnnnsnnnnnn..",
        "...nnnnsnnnnnnn..",
        "...nnnsnnnnnnnn..",
        "....nsnnnnnnnn...",
        "...s..nnnnnnn....",
        ".ss..............",
        "s................"])


@glyph(B, "instant")
def _(g):
    centered(g, [
        "yyyyyyyyyyy",
        ".s.......s.",
        ".s#######s.",
        "..s#####s..",
        "...s###s...",
        "....s#s....",
        ".....s.....",
        "....s.s....",
        "...s..#s...",
        "..s..###s..",
        ".s.#######s",
        ".s#######s.",
        "yyyyyyyyyyy"])


@glyph(B, "all_seeing_eye")
def _(g):
    poly(g, [(8.5, 0.5), (16.6, 15.5), (0.4, 15.5)], "y")
    g.art(4, 8, ["..#####..", ".##ooo##.", "##oo#oo##", ".##ooo##.", "..#####.."])


# Icónicas argentinas (30/11/2026): obelisco, asado, copa del mundo, tango (bandoneón) y mate.
@glyph(B, "icon_debut")
def _(g):
    centered(g, [
        "......#......",
        ".....###.....",
        ".....#w#.....",
        ".....#w#.....",
        ".....#w#.....",
        ".....#w#.....",
        "....##w##....",
        "....##w##....",
        "....##w##....",
        "....##w##....",
        "....##o##....",
        "....##o##....",
        "..#########..",
        ".sssssssssss."])


@glyph(B, "icon_elements")
def _(g):
    centered(g, [
        "..rrrr...rrr.",
        ".rwrrrr.rrnnr",
        ".rrrrrr.rrrrr",
        "..rrrr...rrr.",
        "sssssssssssss",
        "s.s.s.s.s.s.s",
        "sssssssssssss",
        "..n.y..n..y..",
        ".nyn.nyn.nyn.",
        "nyyynyyynyyyn",
        "ooooooooooooo"])


@glyph(B, "icon_materials")
def _(g):
    centered(g, [
        "...yyyyy...",
        "..yywyyyy..",
        "..yyyyyyy..",
        "...yyyyy...",
        "...y.yyy...",
        "....yyy....",
        "...yy.yy...",
        "....yyy....",
        "...yyyyy...",
        "...ggggg...",
        "...yyyyy...",
        "...ggggg...",
        "..yyyyyyy.."])


@glyph(B, "icon_electrician")
def _(g):
    centered(g, [
        "nnn.........nnn",
        "n#n.o.o.o.o.n#n",
        "n#n#o#o#o#o#n#n",
        "n#n.o.o.o.o.n#n",
        "n#n#o#o#o#o#n#n",
        "n#n.o.o.o.o.n#n",
        "n#n#o#o#o#o#n#n",
        "n#n.o.o.o.o.n#n",
        "nnn.........nnn"])


@glyph(B, "icon_mixed")
def _(g):
    centered(g, [
        ".........s..",
        "........s...",
        ".......s....",
        "...ggggsg...",
        "..g#####g...",
        ".nnnnsnnnn..",
        ".nwnnsnnnnn.",
        "nnnnnnnnnnnn",
        "nnnnnnnnnnnn",
        "nnnnnnnnnnnn",
        ".nnnnnnnnnn.",
        "..nnnnnnnn..",
        "...nnnnnn..."])


# ---- Medallas de sinergia (tema 7, 01/12/2026): grupo «syn», forma de eslabón doble.
@glyph(B, "syn_affinity")
def _(g):
    centered(g, [
        "..yyyy.......",
        ".y....y......",
        "y......y.....",
        "y...ssssss...",
        "y..s...y..s..",
        ".y.s..y...s..",
        "..yyyy....s..",
        "...s......s..",
        "...s.....s...",
        "....ssssss...",
    ])


@glyph(B, "syn_forge")
def _(g):
    centered(g, [
        "..ssssssss.....",
        ".swssssssss....",
        ".ssssssssss....",
        "..ssssssss.....",
        ".....nn........",
        ".....nn...y.y..",
        ".....nn....y...",
        ".....nn...y.y..",
        ".....nn........",
        "..ssssssssss...",
        ".sssssssssss...",
        "...sssssss.....",
    ])


@glyph(B, "syn_cable")
def _(g):
    centered(g, [
        "y.y..........",
        ".y...........",
        "y.nn.........",
        "...nnn.......",
        "....n#n......",
        ".....n#n.....",
        "......n#n....",
        ".......n#n...",
        "........nnn..",
        ".........nn.y",
        "...........y.",
        "..........y.y",
    ])


@glyph(B, "syn_goldsmith")
def _(g):
    centered(g, [
        ".....tt.....",
        "....twtt....",
        "....tttt....",
        ".....yy.....",
        "...yyyyyy...",
        "..yy....yy..",
        ".yy......yy.",
        ".y........y.",
        ".y........y.",
        ".yy......yy.",
        "..yy....yy..",
        "...yyyyyy...",
    ])


@glyph(B, "syn_carpenter")
def _(g):
    centered(g, [
        "nnnn...........",
        "n##n...........",
        "n##nsssssssssss",
        "n##nswsssssssss",
        "n##nsssssssssss",
        "nnnns.s.s.s.s.s",
    ])


@glyph(B, "syn_stove")
def _(g):
    centered(g, [
        "......r......",
        ".....rr...r..",
        "....rrnr..rr.",
        "...rrnnrrrnr.",
        "..rrnnynnrnr.",
        "..rnnyyynnnr.",
        "..rnyywyynnr.",
        "...nyyyyyn...",
        "#############",
        "#.#.#.#.#.#.#",
        "#############",
    ])


@glyph(B, "syn_cistern")
def _(g):
    centered(g, [
        "....nnnnn....",
        "...nnnnnnn...",
        "..n...s...n..",
        "..n...s...n..",
        "..n..sss..n..",
        "..n..sbs..n..",
        "#############",
        "#bbbbbbbbbbb#",
        "#bwbbbbbbbbb#",
        "#############",
        "#.###.###.#.#",
    ])


@glyph(B, "syn_rod")
def _(g):
    centered(g, [
        "......w......",
        "......s......",
        "......s..yy..",
        "......s.yy...",
        "......syyyy..",
        "......s..yy..",
        "......s.yy...",
        "......sy.....",
        "......s......",
        "....sssss....",
        "...#######...",
        "..#########..",
    ])


@glyph(B, "syn_furrow")
def _(g):
    centered(g, [
        "...g.....g.....",
        "..ggg...ggg....",
        "...g.....g.....",
        "nnnnnnnnnnnnnnn",
        ".nnnnnnnnnnnnn.",
        "...............",
        "nnnnnnnnnnnnnnn",
        ".nnnnnnnnnnnnn.",
        "...............",
        "nnnnnnnnnnnnnnn",
        ".nnnnnnnnnnnnn.",
    ])


@glyph(B, "syn_whirl")
def _(g):
    centered(g, [
        "....ttttt....",
        "..tt.....tt..",
        ".t...ttt...t.",
        "t...t...t...t",
        "t..t..w..t..t",
        "t..t...t.t..t",
        "t...ttt..t..t",
        ".t......t..t.",
        "..tt..tt..t..",
        "....tt...t...",
        ".........t...",
    ])


@glyph(B, "syn_chain")
def _(g):
    centered(g, [
        ".rrr.....bbb.",
        "r...r...b...b",
        "r...ryyyb...b",
        "r..yr...by..b",
        ".rrry...bbbb.",
        "....y...y....",
        "....yyyyy....",
    ])


@glyph(B, "syn_alchemist")
def _(g):
    centered(g, [
        "....###....",
        ".....#.....",
        ".....#..g..",
        ".....#.g.g.",
        "....#.#....",
        "...#...#...",
        "..#.g...#..",
        ".#ggggggg#.",
        "#ggwgggggg#",
        "#ggggggggg#",
        ".#########.",
    ])


# ---- Maestría y Calavera (tema 8, 02/12/2026; bocetos aprobados)
@glyph(B, "mastery_pair")
def _(g):  # recompensa: caja de regalo con moño y tres fichas
    centered(g, [
        "...r.....r...",
        "..r.r...r.r..",
        "...rr.r.rr...",
        ".....rrr.....",
        "#####rrr#####",
        "#####rrr#####",
        ".....rrr.....",
        ".####rrr####.",
        ".####rrr####.",
        ".####rrr####.",
        ".####rrr####.",
        ".####rrr####.",
        "..............",
        "..yy..yy..yy..",
        "..yy..yy..yy..",
    ])


@glyph(B, "mastery_twopair")
def _(g):  # espejo ovalado: un dado y su reflejo celeste
    g.ring(8.5, 7.5, 6.6, 8.2, "s")
    g.disc(8.5, 7.5, 6.6, "b")
    g.die(3, 4, 5, 2)
    g.die(9, 4, 5, 2, "t")
    g.line(8, 1, 8, 13, "s")
    g.rect(7, 15, 3, 2, "s")


@glyph(B, "mastery_trio")
def _(g):  # saltear dos veces: doble flecha y dos fichas
    centered(g, [
        "##.....##......",
        "###....###.....",
        ".###....###....",
        "..###....###...",
        "...###....###..",
        "..###....###...",
        ".###....###....",
        "###....###.....",
        "##.....##......",
        "...............",
        "..yyy.....yyy..",
        ".yyyyy...yyyyy.",
        "..yyy.....yyy..",
    ])


@glyph(B, "mastery_straight")
def _(g):  # escalera con una moneda arriba
    centered(g, [
        "..........yyy..",
        ".........yy#yy.",
        ".........yyyyy.",
        "..........yyy..",
        "...........####",
        "...........####",
        "........#######",
        "........#######",
        ".....##########",
        ".....##########",
        "..#############",
        "..#############",
        "###############",
    ])


@glyph(B, "mastery_full")
def _(g):  # casa llena: casa con signo de plata
    poly(g, [(8.5, 0), (17, 7.5), (0, 7.5)])
    g.rect(2, 7, 13, 9)
    g.rect(5, 8, 7, 8, "o")
    g.text(6, 8, "$", "y")


@glyph(B, "mastery_poker")
def _(g):  # mazo marcado: naipes con una marca roja
    centered(g, [
        "....#######....",
        "...########....",
        "..#########....",
        ".##########....",
        ".#########r#...",
        ".########rrr...",
        ".#########r#...",
        ".##########....",
        ".####b#####....",
        ".###bbb####....",
        ".####b#####....",
        ".##########....",
        "..#########....",
    ])


@glyph(B, "mastery_generala")
def _(g):  # en blanco: el campo vacío con un destello
    centered(g, [
        "......w......",
        "......w......",
        "....w.w.w....",
        ".....www.....",
        "wwwwwwwwwwwww",
        ".....www.....",
        "....w.w.w....",
        "......w......",
        "......w......",
    ])


@glyph(B, "skull")
def _(g):  # calavera marfil sobre negro
    centered(g, [
        "...#######...",
        "..#########..",
        ".###########.",
        ".###########.",
        ".##ooo#ooo##.",
        ".##ooo#ooo##.",
        ".##ooo#ooo##.",
        "..####o####..",
        "...###o###...",
        "...#######...",
        "...#.#.#.#...",
        "...#######...",
    ])
