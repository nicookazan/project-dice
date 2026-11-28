"""Bocetos de la libreta pixel art con el detalle de cálculo. No toca el juego.

Lee base-*.png y escenarios.json (los genera base_review.gd con la puntuación real) y escribe:
  boceto-a2-<escenario>.png    la mesa con el boceto A y las cajas de puntos y mult
  detalle-a2-<escenario>.png   lo mismo con un recuadro de cálculo abierto
  bocetos.html                        página para pasar el mouse por los números
  py -3.13 tools/art/bocetos-libreta/make_libreta.py
"""
from __future__ import annotations

import base64
import io
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parent))
import fuente_pixel as fuente  # noqa: E402

# Libreta en la grilla lógica (1 px lógico = 2×2 en pantalla): x 18..342, y 18..670.
OX, OY, W, H = 9, 9, 162, 326


def rgb(h: str):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def num(v: float) -> str:
    return str(int(v)) if v == int(v) else ("%.3f" % v).rstrip("0").rstrip(".")


# Un color por origen. "papel": tintas oscuras; "oscuro": los de la ficha del dado (die_card.gd).
PAPEL = {
    "tinta": "2e2420", "tenue": "8a7a68", "base": "2e2420", "dado": "2e2420", "numero": "6a34a8",
    "steel": "54657e", "copper": "b4561c", "gold": "9a7000", "wood": "7a4a18",
    "fire": "d8480a", "water": "0a78b8", "electricity": "8a7c00", "earth": "8a5a2a", "wind": "1f8a5c",
    "emerald": "0c8a40", "sapphire": "1c48cc", "ruby": "c80c28", "diamond": "0c8c94",
    "coin": "a06c00", "sticker": "b0207c", "boss": "7a1030", "total": "2e2420", "lapicera": "244b91"}
OSCURO = {
    "tinta": "f2ecd8", "tenue": "93a496", "base": "f2ecd8", "dado": "f2ecd8", "numero": "c8a8ff",
    "steel": "b8c4d4", "copper": "e89a5c", "gold": "f0c850", "wood": "c8904e",
    "fire": "ff8e30", "water": "52bcf2", "electricity": "ffe24f", "earth": "d8ae78", "wind": "a4e6c6",
    "emerald": "55d890", "sapphire": "84acff", "ruby": "ff6a78", "diamond": "bff4ff",
    "coin": "ffc83c", "sticker": "ff8ad0", "boss": "ff4a4a", "total": "ffe488", "lapicera": "9ac8ff"}

NOMBRE = {"steel": "Hierro", "copper": "Cobre", "gold": "Oro", "wood": "Madera",
          "fire": "Fuego", "water": "Agua", "electricity": "Electricidad", "earth": "Tierra", "wind": "Viento",
          "emerald": "Esmeralda", "sapphire": "Zafiro", "ruby": "Rubí", "diamond": "Diamante"}

REGLA = {
    "emerald": "Duplica los puntos propios del dado.",
    "sapphire": "Suma +2 al multiplicador del grupo.",
    "ruby": "Multiplica ×1.5 el multiplicador, después de todas las sumas.",
    "diamond": "Añade una copia del resultado final del grupo.",
    "fire": "+5 puntos si muestra 4, 5 o 6 y está en un grupo.",
    "water": "+5 puntos si muestra 1, 2 o 3 y está en un grupo.",
    "steel": "+3 puntos cada vez que se conserva al relanzar. Si se relanza, vuelve a 0.",
    "coin:full": "+1 al multiplicador de cada full.",
    "coin:full_pts": "+18 puntos al anotar un full.",
    "coin:twopair_pts": "+14 puntos al anotar un doble par."}

ICONOS = {  # 5×5: la forma dice el tipo de origen aunque no se distinga el color
    "gema": "..#../.###./#####/.###./..#..", "elemento": "..#../..##./.###./#####/.###.",
    "metal": "...../.####/#####/####./.....", "coin": ".###./##.##/#.#.#/##.##/.###.",
    "sticker": "####./#####/#####/#####/#####", "numero": "..#../.###./#.#.#/..#../..#..",
    "boss": "#...#/.#.#./..#../.#.#./#...#"}


def familia(fuente_id: str):
    """(clave de color, icono) de un origen de la puntuación."""
    p = fuente_id.split(":")
    if p[0] == "shell":
        return p[1], "gema"
    if p[0] == "element":
        return p[1], "elemento"
    if p[0] == "material":
        return p[1], "metal"
    if p[0] == "number":
        return "numero", "numero"
    if p[0] in ("coin", "consumable"):
        return "coin", "coin"
    if p[0] == "sticker":
        return "sticker", "sticker"
    return "boss", "boss"


class Hoja:
    """Capa de la libreta en píxeles lógicos, con las zonas sensibles al mouse."""

    def __init__(self, w: int, h: int, colores: dict):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.c = colores
        self.zonas = []  # (x, y, w, h, recuadro)
        self.selectores = []  # (x, y, w, h, grupo que pasan a mostrar las cajas)

    def color(self, k):
        return rgb(self.c[k] if k in self.c else k)

    def rect(self, x, y, w, h, col):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=self.color(col) if isinstance(col, str) else col)

    def marco(self, x, y, w, h, col):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], outline=self.color(col) if isinstance(col, str) else col)

    def texto(self, s, x, y, col="tinta", negrita=False, escala=1, sombra=None, derecha=False, centro=False):
        w = fuente.ancho(s, negrita, escala)
        if derecha:
            x -= w
        elif centro:
            x -= w // 2
        capas = [(1, 1, sombra)] if sombra else []
        capas.append((0, 0, col))
        for dx, dy, c in capas:
            color = self.color(c) if isinstance(c, str) else c
            for px, py in fuente.pixeles(s, negrita):
                self.rect(x + px * escala + dx, y + py * escala + dy, escala, escala, color)
        return (x, y, w, fuente.ALTO * escala)

    def icono(self, nombre, x, y, col):
        for j, fila in enumerate(ICONOS[nombre].split("/")):
            for i, ch in enumerate(fila):
                if ch == "#":
                    self.rect(x + i, y + j, 1, 1, col)

    def zona(self, caja, recuadro):
        x, y, w, h = caja
        self.zonas.append((x, y, w, h, recuadro))

    def parrafo(self, s, x, y, ancho_max, col="tinta", paso=10, negrita=False, max_lineas=9):
        for i, linea in enumerate(partir(s, ancho_max, negrita)[:max_lineas]):
            self.texto(linea, x, y + i * paso, col, negrita)
        return y + paso * min(max_lineas, len(partir(s, ancho_max, negrita)))


def partir(s: str, ancho_max: int, negrita=False):
    lineas, actual = [], ""
    for palabra in s.split():
        prueba = (actual + " " + palabra).strip()
        if actual and fuente.ancho(prueba, negrita) > ancho_max:
            lineas.append(actual)
            actual = palabra
        else:
            actual = prueba
    return lineas + [actual] if actual else lineas


# ---------- desglose: de la puntuación real a términos con su explicación ----------

class Termino:
    def __init__(self, op, valor, color, icono, nombre, titulo, cuerpo, cuenta, die=None):
        self.op, self.valor, self.color, self.icono = op, valor, color, icono
        self.nombre, self.die = nombre, die
        self.recuadro = (titulo, color, cuerpo, cuenta)

    def texto(self):
        if self.op == "":
            return num(self.valor)
        signo = "-" if self.valor < 0 else self.op
        return signo + num(abs(self.valor))


def desglose(fila: dict, esc: dict) -> dict:
    cat = fila["category"]
    nombres = esc["names"]
    puntos, mult, copias = [], [], []
    servida = fila["served_bonus"]
    cuerpo = ["Todo grupo suma el valor fijo de su categoría."]
    cuenta = ["%s: %s" % (cat, num(fila["category_base"]))]
    if servida:
        cuerpo.append("Salió en la primera tirada (servida).")
        cuenta = ["%s %s + servida %s = %s" % (cat, num(fila["category_base"]), num(servida), num(fila["base"]))]
    puntos.append(Termino("", fila["base"], "base", None, "Base" + (" servida" if servida else ""), "Base · " + cat, cuerpo, cuenta))

    caras = [num(d["number"]) for d in fila["die_rows"]]
    suma_caras = " + ".join(caras) + (" = " + num(fila["dice"]) if len(caras) > 1 else "")
    puntos.append(Termino("+", fila["dice"], "dado", None, "Dados " + " ".join(caras), "Caras de los dados",
                          ["Cada dado suma el número que muestra."], [suma_caras]))

    # Mejora global: se junta en un solo término por número.
    mejoras = {}
    for d in fila["die_rows"]:
        for e in d["point_additions"]:
            if e["source"].startswith("number:"):
                mejoras.setdefault(e["source"], []).append((d, e["amount"]))
    for origen, usos in mejoras.items():
        n = origen.split(":")[-1]
        total = sum(a for _, a in usos)
        puntos.append(Termino("+", total, "numero", "numero", "Mejora del %s ×%d" % (n, len(usos)), "Mejora global del " + n,
                              ["Cada %s que anotás vale +%s." % (n, num(usos[0][1]))],
                              ["%d dado(s) × %s = +%s" % (len(usos), num(usos[0][1]), num(total))]))

    for d in fila["die_rows"]:
        i = d["id"] + 1
        for e in d["point_additions"]:
            origen = e["source"]
            if origen.startswith("number:"):
                continue
            col, ico = familia(origen)
            nombre = NOMBRE.get(col, nombres.get(origen, origen))
            detalle = ["Dado %d muestra %s: +%s puntos." % (i, num(d["number"]), num(e["amount"]))]
            if col == "steel":
                detalle = ["Dado %d: acumulado %s = %d veces × 3." % (i, num(e["amount"]), int(e["amount"] // 3))]
            puntos.append(Termino("+", e["amount"], col, ico, "%s d%d" % (nombre, i), "%s · dado %d" % (nombre, i),
                                  [REGLA.get(col, REGLA.get(origen, ""))], detalle, die=d["id"]))
        for e in d["point_factors"]:
            col, ico = familia(e["source"])
            extra = d["points"] - d["before_factors"]
            partes = [num(d["base_points"])] + [num(a["amount"]) for a in d["point_additions"]]
            antes = "(%s)" % " + ".join(partes) if len(partes) > 1 else partes[0]
            puntos.append(Termino("+", extra, col, ico, "%s d%d" % (NOMBRE[col], i), "%s · dado %d" % (NOMBRE[col], i),
                                  [REGLA[col]], ["%s × %s = %s" % (antes, num(e["amount"]), num(d["points"])),
                                                 "Agrega +%s a los puntos." % num(extra)], die=d["id"]))

    sticker = fila.get("sticker_effect")
    if sticker and sticker["points"]:
        puntos.append(Termino("+", sticker["points"], "sticker", "sticker", "Sticker " + sticker["name"], "Sticker · " + sticker["name"],
                              ["Nivel %s en el termo." % num(sticker["level"])],
                              ["%s por nivel × %s = +%s puntos" % (num(sticker["points"] / sticker["level"]), num(sticker["level"]), num(sticker["points"]))]))
    for e in fila["coin_points"]:
        nombre = nombres[e["source"]]
        puntos.append(Termino("+", e["amount"], "coin", "coin", nombre, "Moneda · " + nombre,
                              [REGLA.get(e["source"], "")], ["+%s puntos al grupo" % num(e["amount"])]))

    mult.append(Termino("", fila["multiplier_base"], "base", None, "Mult inicial", "Multiplicador inicial",
                        ["Todo grupo arranca en ×1."], ["×" + num(fila["multiplier_base"])]))
    for e in fila["multiplier_additions"]:
        origen = e["source"]
        col, ico = familia(origen)
        if col == "sticker":
            s = fila["sticker_effect"]
            nombre, titulo = "Sticker " + s["name"], "Sticker · " + s["name"]
            cuerpo = ["Nivel %s en el termo." % num(s["level"])]
            cuenta = ["%s por nivel × %s = +%s mult" % (num(e["amount"] / s["level"]), num(s["level"]), num(e["amount"]))]
            die = None
        elif col == "coin":
            nombre, titulo = nombres[origen], "Moneda · " + nombres[origen]
            cuerpo, cuenta, die = [REGLA.get(origen, "")], ["+%s al multiplicador" % num(e["amount"])], None
        else:
            die = int(origen.split(":")[-1])
            nombre = "%s d%d" % (NOMBRE[col], die + 1)
            titulo = "%s · dado %d" % (NOMBRE[col], die + 1)
            cuerpo, cuenta = [REGLA.get(col, "")], ["+%s al multiplicador" % num(e["amount"])]
        mult.append(Termino("+", e["amount"], col, ico, nombre, titulo, cuerpo, cuenta, die=die))
    sumandos = " + ".join(num(v) for v in [fila["multiplier_base"]] + [e["amount"] for e in fila["multiplier_additions"]])
    for e in fila["multiplier_factors"]:
        col, ico = familia(e["source"])
        die = int(e["source"].split(":")[-1])
        mult.append(Termino("×", e["amount"], col, ico, "%s d%d" % (NOMBRE[col], die + 1), "%s · dado %d" % (NOMBRE[col], die + 1),
                            [REGLA[col]], ["(%s) × %s = %s" % (sumandos, num(e["amount"]), num(fila["multiplier"]))], die=die))
    for e in fila["copies"]:
        col, ico = familia(e["source"])
        die = int(e["source"].split(":")[-1])
        copias.append(Termino("×", 1 + e["amount"], col, ico, "%s d%d" % (NOMBRE[col], die + 1), "%s · dado %d" % (NOMBRE[col], die + 1),
                              [REGLA[col]], ["Resultado %s + una copia" % num(fila["original_total"]),
                                             "%s × %s = %s" % (num(fila["original_total"]), num(1 + e["amount"]), num(fila["total"]))], die=die))

    suma_puntos = " ".join(([puntos[0].texto()] + [("- " if t.valor < 0 else "+ ") + num(abs(t.valor)) for t in puntos[1:]]))
    t_puntos = ("Puntos del grupo", "base", ["La suma de todo lo que aporta puntos."], [suma_puntos + " = " + num(fila["subtotal"])])
    cadena = sumandos
    for e in fila["multiplier_factors"]:
        cadena = "(%s) × %s" % (cadena, num(e["amount"]))
    t_mult = ("Multiplicador del grupo", "base", ["Primero las sumas, después los ×."], [cadena + " = " + num(fila["multiplier"])])
    final = ["%s puntos × %s mult = %s" % (num(fila["subtotal"]), num(fila["multiplier"]), num(fila["original_total"]))]
    if fila["copy_count"]:
        final.append("%s × %s (copia) = %s" % (num(fila["original_total"]), num(1 + fila["copy_count"]), num(fila["total"])))
    t_total = ("Total · " + cat, "total", ["Puntos × multiplicador."], final)
    return {"cat": cat, "fila": fila, "puntos": puntos, "mult": mult, "copias": copias,
            "t_puntos": t_puntos, "t_mult": t_mult, "t_total": t_total}


def total_mano(esc):
    s = esc["score"]
    partes = " + ".join(num(r["total"]) for r in s["rows"])
    cuenta = [partes + (" = " + num(s["raw_total"]) if len(s["rows"]) > 1 else "")]
    if s["raw_total"] != s["total"]:
        cuenta.append("Redondeado: " + num(s["total"]))
    return ("Total de mano", "total", ["Suma de los grupos. Se redondea una sola vez (0.5 hacia arriba)."], cuenta)


def regla_jefe(esc):
    return (esc["boss"], "boss", [esc["rule"].split(": ", 1)[-1]], [])


# ---------- recuadro de cálculo (terciopelo y filete dorado, como los del juego) ----------

TERCIOPELO = Image.open(AQUI.parents[2] / "assets/art/pixel-v3/terciopelo-v3.png").convert("RGBA")
TERCIOPELO = TERCIOPELO.resize((TERCIOPELO.width // 2, TERCIOPELO.height // 2), Image.NEAREST)


def recuadro(datos) -> Image.Image:
    titulo, color, cuerpo, cuenta = datos
    ancho = 150
    lineas = [(l, "tenue") for p in cuerpo if p for l in partir(p, ancho - 20)]
    cuentas = [(l, "total") for p in cuenta for l in partir(p, ancho - 20, True)]
    alto = 12 + 11 + 3 + len(lineas) * 10 + (6 if cuentas else 0) + len(cuentas) * 10 + 8
    h = Hoja(ancho, alto, OSCURO)
    for y in range(0, alto, TERCIOPELO.height):
        for x in range(0, ancho, TERCIOPELO.width):
            h.im.paste(TERCIOPELO, (x, y))
    h.marco(0, 0, ancho, alto, "a86826")
    h.marco(1, 1, ancho - 2, alto - 2, "f5cc77")
    h.marco(2, 2, ancho - 4, alto - 4, "a86826")
    h.texto(titulo, 10, 8, "dado" if color == "base" else color, negrita=True, sombra="190a10")
    y = 23
    for l, _ in lineas:
        h.texto(l, 10, y, "e8d8c0", sombra="190a10")
        y += 10
    if cuentas:
        h.rect(10, y + 3, ancho - 20, 1, "a86826")
        y += 6
        for l, _ in cuentas:
            h.texto(l, 10, y, "total", negrita=True, sombra="190a10")
            y += 10
    return h.im


# ---------- piezas comunes ----------

def chip(h: Hoja, t: Termino, x, y, fondo=True, tinte=0.84):
    s = t.texto()
    w = fuente.ancho(s, True) + 5 + (7 if t.icono else 0)
    if fondo:
        base = h.color(t.color)
        papel = rgb("fbf2da")
        h.rect(x, y, w, 12, tuple(int(papel[i] * tinte + base[i] * (1 - tinte)) for i in range(3)))
        h.rect(x, y + 12, w, 1, t.color)
    cx = x + 3
    if t.icono:
        h.icono(t.icono, cx, y + 4, t.color)
        cx += 7
    h.texto(s, cx, y, t.color, negrita=True)
    h.zona((x, y, w, 13), t.recuadro)
    return w


def dado_mini(h: Hoja, x, y, valor, color_pip):
    h.rect(x + 1, y, 13, 15, rgb("2a1a14"))
    h.rect(x, y + 1, 15, 13, rgb("2a1a14"))
    h.rect(x + 1, y + 1, 13, 13, rgb("fff6dc"))
    h.rect(x + 1, y + 12, 13, 2, rgb("c9a36a"))
    pos = {1: [(1, 1)], 2: [(0, 0), (2, 2)], 3: [(0, 0), (1, 1), (2, 2)], 4: [(0, 0), (2, 0), (0, 2), (2, 2)],
           5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)], 6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)]}
    for u, v in pos[valor]:
        h.rect(x + 3 + u * 4, y + 2 + v * 4, 2, 2, color_pip)


def gema_del_dado(fila, indice):
    for d in fila["die_rows"]:
        if d["id"] == indice and d.get("shell_effect"):
            return d["shell_effect"]["id"]
    return None


# ---------- variante A: cuaderno de almacén ----------

def cuaderno(esc, activo=0) -> Hoja:
    h = Hoja(W, H, PAPEL)
    # tapa de cuero, hojas apiladas y espiral
    h.rect(3, 8, W - 3, H - 8, rgb("1c0d07"))
    h.rect(2, 7, W - 4, H - 10, rgb("6a3a18"))
    h.rect(0, 5, W - 6, H - 8, rgb("2a1a14"))
    h.rect(1, 6, W - 8, H - 10, rgb("d8c49a"))
    h.rect(1, 6, W - 9, H - 12, rgb("f4e8c8"))
    for y in range(80, H - 12, 11):
        h.rect(3, y, W - 13, 1, rgb("d4ccb4"))
    h.rect(11, 14, 1, H - 24, rgb("d8908a"))
    for x in range(12, W - 18, 11):
        h.rect(x, 9, 4, 4, rgb("2a1a14"))
        h.rect(x + 1, 0, 2, 11, rgb("8c96ac"))
        h.rect(x + 1, 0, 1, 11, rgb("dce2ec"))
        h.rect(x + 3, 1, 1, 9, rgb("444c60"))
    # esquina doblada
    for i in range(10):
        h.rect(W - 18 + i, H - 7 - i, 10 - i, 1, rgb("b89c6c"))
    izq, der = 15, W - 13

    h.texto("PUNTOS", izq, 17, "tenue")
    h.texto(str(esc["points"]), izq, 27, "tinta", negrita=True, escala=2)
    h.texto("/ %s" % esc["target"], izq + fuente.ancho(str(esc["points"]), True, 2) + 5, 33, "tenue", negrita=True)
    h.texto("$%s" % esc["cash"], der, 27, "coin", negrita=True, escala=2, derecha=True)
    h.texto("Mano %s/%s" % (esc["hand"], esc["hands"]), izq, 48, "tinta", negrita=True)
    h.texto("Tiradas", der - 20, 48, "tinta", negrita=True, derecha=True)
    for i in range(3):
        x = der - 16 + i * 6
        h.marco(x, 51, 5, 5, "tinta")
        if i < esc["rolls"]:
            h.rect(x + 1, 52, 3, 3, "lapicera")
    # cinta del jefe
    h.rect(izq - 1, 60, der - izq + 2, 15, rgb("e8c4b0"))
    h.icono("boss", izq + 3, 65, "boss")
    caja = h.texto("Jefe: " + esc["boss"], izq + 12, 62, "boss", negrita=True)
    h.zona((izq - 1, 60, der - izq + 2, 15), regla_jefe(esc))
    h.texto("Nivel %s · Rival %s/%s" % (esc["level"], esc["rival"], esc["rivals"]), der, 17, "tenue", derecha=True)

    filas = esc["score"]["rows"]
    y = 80
    for n, fila in enumerate(filas):
        g = desglose(fila, esc)
        titulo = g["cat"].upper() if g["cat"] != "Sin combinación" else "SUELTOS"
        if len(filas) > 1 and n == activo:  # resaltador sobre el grupo que muestran las cajas
            h.rect(izq - 2, y + 1, der - izq + 4, 10, rgb("ffe27a"))
        h.texto(titulo, izq, y, "tinta", negrita=True)
        if len(filas) > 1:
            h.selectores.append((izq - 2, y, fuente.ancho(titulo, True) + 24, 11, n))
        caja = h.texto(num(fila["total"]), der, y, "tinta", negrita=True, derecha=True)
        h.zona(caja, g["t_total"])
        h.rect(izq, y + 11, der - izq, 1, "tinta")
        y += 14
        for etiqueta, terminos, resumen, valor in (("Puntos", g["puntos"], g["t_puntos"], num(fila["subtotal"])),
                                                   ("Mult", g["mult"], g["t_mult"], "×" + num(fila["multiplier"]))):
            caja = h.texto("%s = %s" % (etiqueta, valor), izq, y, "tenue", negrita=True)
            h.zona(caja, resumen)
            y += 10
            x = izq
            for t in terminos:
                w = fuente.ancho(t.texto(), True) + 5 + (7 if t.icono else 0)
                if x + w > der:
                    x, y = izq, y + 15
                x += chip(h, t, x, y) + 3
            y += 15
        for t in g["copias"]:
            h.texto("Copia", izq, y, "tenue", negrita=True)
            chip(h, t, izq + 34, y)
            y += 16
        y += 2

    pie = H - 60
    cy = pie - 48  # 3 px de aire arriba y abajo de las cajas
    assert y <= cy - 6, "Los grupos pisan las cajas: %d > %d" % (y, cy - 6)
    cajas_puntos_mult(h, desglose(filas[activo], esc), izq, der, cy)

    h.rect(izq, pie - 3, der - izq, 1, "tinta")
    h.rect(izq, pie - 1, der - izq, 1, "tinta")
    cifra = fuente.ancho(num(esc["score"]["total"]), True, 2)
    cabe = fuente.ancho("TOTAL DE MANO", True) + cifra + 8 <= der - izq
    h.texto("TOTAL DE MANO" if cabe else "TOTAL", izq, pie + 2, "tinta", negrita=True)
    estado = "Previsión" + (" · SERVIDA" if esc["score"]["served"] else "")
    if fuente.ancho(estado) + cifra + 8 > der - izq:
        estado = "Prev. servida"
    h.texto(estado, izq, pie + 13, "tenue")
    caja = h.texto(num(esc["score"]["total"]), der, pie, "tinta", negrita=True, escala=2, derecha=True)
    h.zona(caja, total_mano(esc))
    h.parrafo(esc["message"], izq, pie + 24, der - izq, "lapicera", paso=9, max_lineas=3)
    return h


def cajas_puntos_mult(h: Hoja, g: dict, x0: int, x1: int, y: int):
    """Las dos cajas del pedido: puntos (azul) y multiplicador (rojo) del grupo, bajo una raya gruesa.

    Van de x0 a x1, la misma columna que el texto: a la derecha del margen rosa.
    """
    alto = 42
    medio = (x0 + x1) // 2
    h.rect(x0, y - 6, x1 - x0, 3, rgb("140d0a"))
    h.rect(x0, y, x1 - x0, alto, rgb("2a1a14"))
    blanco, sombra = rgb("ffffff"), rgb("1a0c10")
    for izq, der, tonos, valor, rotulo, resumen in (
            (x0 + 1, medio, ("5cc8ff", "0c8ce0", "085c9c"), num(g["fila"]["subtotal"]), "PUNTOS", g["t_puntos"]),
            (medio + 1, x1 - 1, ("ff6a6a", "dc202c", "90101c"), num(g["fila"]["multiplier"]), "×MULT", g["t_mult"])):
        w = der - izq
        h.rect(izq, y + 1, w, alto - 2, rgb(tonos[1]))
        h.rect(izq, y + 1, w, 2, rgb(tonos[0]))
        h.rect(izq, y + alto - 4, w, 3, rgb(tonos[2]))
        centro = izq + w // 2
        escala = 2 if fuente.ancho(valor, True, 2) <= w - 6 else 1
        h.texto(valor, centro, y + 3, blanco, negrita=True, escala=escala, sombra=sombra, centro=True)
        h.texto(rotulo, centro, y + 24, blanco, negrita=True, sombra=sombra, centro=True)
        h.zona((izq, y + 1, w, alto - 2), resumen)
        if rotulo == "×MULT" and g["copias"]:  # el diamante no es puntos ni mult: sello en la esquina
            copia = g["copias"][0]
            ancho_sello = fuente.ancho(copia.texto(), True) + 12
            h.rect(der - ancho_sello - 1, y - 8, ancho_sello + 2, 15, rgb("2a1a14"))
            chip(h, copia, der - ancho_sello, y - 7)


# ---------- variante B: pizarra del bar ----------

def pizarra(esc) -> Hoja:
    h = Hoja(W, H, OSCURO)
    h.rect(0, 0, W, H, rgb("1c0d07"))
    h.rect(1, 1, W - 2, H - 2, rgb("9c4a16"))
    h.rect(1, 1, W - 2, 2, rgb("e08a32"))
    h.rect(1, 1, 2, H - 2, rgb("c4661f"))
    h.rect(5, 5, W - 10, H - 10, rgb("3b1608"))
    h.rect(6, 6, W - 12, H - 12, rgb("17261f"))
    # polvo de tiza (hash fijo: mismo dibujo siempre)
    for y in range(8, H - 8):
        for x in range(8, W - 8):
            n = (x * 374761393 + y * 668265263) & 0x7FFFFFFF
            n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
            if n % 29 == 0:
                h.rect(x, y, 1 + n % 3, 1, rgb("1e3128"))
    for x, y in ((3, 3), (W - 5, 3), (3, H - 5), (W - 5, H - 5)):
        h.rect(x, y, 2, 2, rgb("f0c850"))
    izq, der = 11, W - 11

    caja = h.texto("%s / %s" % (esc["points"], esc["target"]), W // 2, 10, "tinta", negrita=True, escala=2, centro=True)
    h.texto("Mano %s/%s" % (esc["hand"], esc["hands"]), izq, 32, "tenue", negrita=True)
    h.texto("$%s" % esc["cash"], W // 2 + 4, 32, "coin", negrita=True, centro=True)
    h.texto("Tiros %s" % esc["rolls"], der, 32, "tenue", negrita=True, derecha=True)
    h.icono("boss", izq, 47, "boss")
    h.texto("Jefe: " + esc["boss"], izq + 9, 44, "boss", negrita=True)
    h.zona((izq, 43, der - izq, 13), regla_jefe(esc))
    h.rect(izq, 57, der - izq, 1, "tenue")

    y = 59
    for fila in esc["score"]["rows"]:
        g = desglose(fila, esc)
        h.texto(g["cat"].upper() if g["cat"] != "Sin combinación" else "SUELTOS", izq, y, "total", negrita=True)
        caja = h.texto(num(fila["total"]), der, y, "total", negrita=True, derecha=True)
        h.zona(caja, g["t_total"])
        y += 11
        for terminos, etiqueta, resumen, valor in ((g["puntos"], "PUNTOS", g["t_puntos"], num(fila["subtotal"])),
                                                   (g["mult"], "MULT", g["t_mult"], "×" + num(fila["multiplier"]))):
            for t in terminos:
                if t.icono:
                    h.icono(t.icono, izq, y + 4, t.color)
                h.texto(t.nombre, izq + 8, y, t.color)
                s = t.texto()
                h.texto(s, der, y, t.color, negrita=True, derecha=True)
                ini = izq + 8 + fuente.ancho(t.nombre) + 3
                for px in range(ini, der - fuente.ancho(s, True) - 3, 4):
                    h.rect(px, y + 8, 1, 1, rgb("4a6456"))
                h.zona((izq, y + 1, der - izq, 10), t.recuadro)
                y += 10
            h.rect(izq + 60, y + 1, der - izq - 60, 1, "tenue")
            h.texto(etiqueta, der - fuente.ancho(valor, True) - 8, y + 1, "tinta", negrita=True, derecha=True)
            h.texto(valor, der, y + 1, "tinta", negrita=True, derecha=True)
            h.zona((izq + 60, y + 2, der - izq - 60, 10), resumen)
            y += 12
        for t in g["copias"]:
            h.icono(t.icono, izq, y + 4, t.color)
            h.texto("Copia " + t.nombre, izq + 8, y, t.color)
            h.texto(t.texto(), der, y, t.color, negrita=True, derecha=True)
            h.zona((izq, y + 1, der - izq, 10), t.recuadro)
            y += 10
        y += 3

    pie = H - 33
    h.rect(izq, pie - 2, der - izq, 1, "tinta")
    h.texto("TOTAL DE MANO", izq, pie, "tinta", negrita=True)
    h.texto("Previsión" + (" · SERVIDA" if esc["score"]["served"] else ""), izq, pie + 11, "tenue")
    caja = h.texto(num(esc["score"]["total"]), der, pie + 1, "total", negrita=True, escala=2, derecha=True)
    h.zona(caja, total_mano(esc))
    return h


# ---------- variante C: planilla de generala (una columna por dado) ----------

def planilla(esc) -> Hoja:
    h = Hoja(W, H, PAPEL)
    h.rect(2, 3, W - 2, H - 3, rgb("3a2408"))
    h.rect(0, 0, W - 3, H - 4, rgb("2a1a14"))
    h.rect(1, 1, W - 5, H - 6, rgb("fbf4e0"))
    # troquel superior y cinta
    for x in range(4, W - 8, 6):
        h.rect(x, 3, 2, 2, rgb("c9a36a"))
    h.rect(4, 8, W - 11, 17, rgb("6e1424"))
    h.rect(5, 9, W - 13, 1, rgb("a62838"))
    h.texto("GENERALA", 9, 11, rgb("f0c850"), negrita=True, sombra=rgb("2a0a12"))
    h.texto("N%s · Rival %s/%s" % (esc["level"], esc["rival"], esc["rivals"]), W - 11, 11, rgb("fff0c7"), derecha=True)
    izq, der = 7, W - 10
    cajas = (("PUNTOS", "%s/%s" % (esc["points"], esc["target"]), 44, "tinta"),
             ("MANO", "%s/%s" % (esc["hand"], esc["hands"]), 31, "tinta"),
             ("TIROS", str(esc["rolls"]), 35, "tinta"), ("PLATA", "$%s" % esc["cash"], 35, "coin"))
    x = izq
    for etiqueta, valor, w, col in cajas:
        h.marco(x, 28, w + 1, 24, rgb("c9a36a"))
        h.texto(etiqueta, x + w // 2 + 1, 29, "tenue", centro=True)
        h.texto(valor, x + w // 2 + 1, 39, col, negrita=True, centro=True)
        x += w
    h.icono("boss", izq + 1, 59, "boss")
    h.texto("Jefe: " + esc["boss"], izq + 10, 56, "boss", negrita=True)
    h.zona((izq, 55, der - izq, 13), regla_jefe(esc))

    y = 70
    for fila in esc["score"]["rows"]:
        g = desglose(fila, esc)
        h.rect(izq, y, der - izq, 13, rgb("e8d8ac"))
        h.texto(g["cat"].upper() if g["cat"] != "Sin combinación" else "SUELTOS", izq + 3, y + 1, "tinta", negrita=True)
        caja = h.texto(num(fila["total"]), der - 3, y + 1, "tinta", negrita=True, derecha=True)
        h.zona(caja, g["t_total"])
        y += 16
        if fila["category"] == "Sin combinación":
            # Los sobrantes van compactos: dos renglones de fichas, sin columnas.
            for etiqueta, terminos, resumen in (("Pts", g["puntos"][1:], g["t_puntos"]), ("Mult", g["mult"], g["t_mult"])):
                caja = h.texto(etiqueta, izq + 1, y, "tenue", negrita=True)
                h.zona(caja, resumen)
                x = izq + 26
                for t in terminos:
                    x += chip(h, t, x, y) + 2
                y += 15
            continue
        # columnas por dado
        n = len(fila["die_rows"])
        col_w = (der - izq) // 5
        propios = {}
        for d in fila["die_rows"]:
            lista = []
            for e in d["point_additions"]:
                col, ico = familia(e["source"])
                if col == "numero":
                    t = Termino("+", e["amount"], col, None, "", "Mejora global del %s" % e["source"].split(":")[-1],
                                ["Cada %s que anotás vale +%s." % (e["source"].split(":")[-1], num(e["amount"]))],
                                ["Dado %d: +%s" % (d["id"] + 1, num(e["amount"]))])
                else:
                    t = next(t for t in g["puntos"] if t.die == d["id"] and t.color == col)
                lista.append(t)
            for e in d["point_factors"]:
                col, _ = familia(e["source"])
                base = next(t for t in g["puntos"] if t.die == d["id"] and t.color == col)
                lista.append(Termino("×", e["amount"], col, None, "", *[base.recuadro[0], base.recuadro[2], base.recuadro[3]]))
            propios[d["id"]] = lista
        alto_extra = max([len(v) for v in propios.values()] + [0])
        for k, d in enumerate(fila["die_rows"]):
            cx = izq + k * col_w + col_w // 2
            gema = gema_del_dado(fila, d["id"])
            dado_mini(h, cx - 7, y, int(d["number"]), gema if gema else "2e2420")
            caja = h.texto(num(d["number"]), cx, y + 16, "dado", negrita=True, centro=True)
            h.zona((cx - 7, y, 15, 27), ("Dado %d" % (d["id"] + 1), "base", ["Suma el número que muestra."], ["+%s puntos" % num(d["number"])]))
            yy = y + 27
            for t in propios[d["id"]]:
                caja = h.texto(t.texto(), cx, yy, t.color, negrita=True, centro=True)
                h.rect(caja[0], yy + 10, caja[2], 1, t.color)
                h.zona((cx - col_w // 2 + 1, yy, col_w - 2, 11), t.recuadro)
                yy += 11
            h.rect(cx - col_w // 2 + 2, y + 28 + alto_extra * 11, col_w - 4, 1, "tinta")
            caja = h.texto(num(d["points"]), cx, y + 28 + alto_extra * 11, "tinta", negrita=True, centro=True)
            partes = [num(d["base_points"])] + [num(a["amount"]) for a in d["point_additions"]]
            cuenta = " + ".join(partes)
            for e in d["point_factors"]:
                cuenta = "(%s) × %s" % (cuenta, num(e["amount"]))
            h.zona((cx - col_w // 2 + 1, y + 28 + alto_extra * 11, col_w - 2, 11),
                   ("Dado %d vale" % (d["id"] + 1), "base", ["Sus puntos propios."], [cuenta + " = " + num(d["points"])]))
        y += 28 + alto_extra * 11 + 14
        # renglones del grupo
        suma_dados = sum(d["points"] for d in fila["die_rows"])
        renglones = [(g["puntos"][0].nombre, g["puntos"][0]), ("Dados", None)]
        renglones += [(t.nombre, t) for t in g["puntos"] if t.color in ("sticker", "coin")]
        for nombre, t in renglones:
            if t is None:
                s, color = "+" + num(suma_dados), "tinta"
                datos = ("Suma de los dados", "base", ["Lo que vale cada columna."], [" + ".join(num(d["points"]) for d in fila["die_rows"]) + " = " + num(suma_dados)])
            else:
                s, color, datos = t.texto(), t.color, t.recuadro
                if t.icono:
                    h.icono(t.icono, izq + 1, y + 4, color)
            h.texto(nombre, izq + (9 if t is not None and t.icono else 1), y, color)
            h.texto(s, der - 1, y, color, negrita=True, derecha=True)
            h.zona((izq, y + 1, der - izq, 10), datos)
            y += 10
        h.rect(izq, y + 2, der - izq, 1, "tinta")
        y += 5
        caja = h.texto("Puntos = " + num(fila["subtotal"]), izq + 1, y, "tinta", negrita=True)
        h.zona(caja, g["t_puntos"])
        y += 13
        h.texto("Mult", izq + 1, y, "tenue", negrita=True)
        x = izq + 26
        for t in g["mult"]:
            w = fuente.ancho(t.texto(), True) + 5 + (7 if t.icono else 0)
            if x + w > der:
                x, y = izq + 26, y + 15
            x += chip(h, t, x, y) + 2
        y += 16
        caja = h.texto("= ×" + num(fila["multiplier"]), izq + 1, y, "tinta", negrita=True)
        h.zona(caja, g["t_mult"])
        if g["copias"]:
            h.texto("Copia", der - 33, y, "tenue", negrita=True, derecha=True)
            chip(h, g["copias"][0], der - 29, y)
        y += 16

    pie = H - 34
    h.rect(4, pie - 2, W - 11, 27, rgb("2a1a14"))
    h.rect(5, pie - 1, W - 13, 25, rgb("0f2048"))
    h.texto("TOTAL DE MANO", 10, pie + 1, rgb("fff0c7"), negrita=True)
    h.texto("Previsión" + (" · SERVIDA" if esc["score"]["served"] else ""), 10, pie + 12, rgb("9ac8ff"))
    caja = h.texto(num(esc["score"]["total"]), der - 2, pie + 1, rgb("ffe488"), negrita=True, escala=2, derecha=True)
    h.zona(caja, total_mano(esc))
    return h


# ---------- salida ----------

ESCENARIOS = [("comun", "Mano común"), ("cargada", "Mano cargada")]
VISTA = (720, 690)  # recorte de la mesa que muestra la página


def data_uri(im: Image.Image) -> str:
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def doble(im: Image.Image) -> Image.Image:
    return im.resize((im.width * 2, im.height * 2), Image.NEAREST)


def pos_recuadro(zona, tip: Image.Image):
    """Posición en pantalla: a la derecha de la libreta, a la altura del número."""
    x, y, w, h_ = zona
    px = (OX + W) * 2 + 10
    py = (OY + y + h_ // 2) * 2 - tip.height // 2
    return px, max(10, min(py, VISTA[1] - tip.height - 10))


def montar(hoja: Hoja, clave: str) -> Image.Image:
    mesa = Image.open(AQUI / ("base-%s.png" % clave)).convert("RGBA")
    capa = doble(hoja.im)
    # la libreta vieja queda tapada: sombra del tamaño de la nueva
    sombra = Image.new("RGBA", capa.size, (10, 4, 8, 150))
    sombra.putalpha(capa.getchannel("A").point(lambda a: 150 if a else 0))
    relleno = Image.new("RGBA", mesa.size, (0, 0, 0, 0))
    relleno.alpha_composite(sombra, (OX * 2 + 4, OY * 2 + 6))
    mesa.alpha_composite(relleno)
    mesa.alpha_composite(capa, (OX * 2, OY * 2))
    return mesa


def principal():
    """Segunda vuelta: boceto A con las cajas. (Las capturas de la primera vuelta quedan como estaban.)"""
    datos = json.loads((AQUI / "escenarios.json").read_text(encoding="utf-8"))
    escenarios = {}
    for clave, titulo in ESCENARIOS:
        estados = []
        for activo in range(len(datos[clave]["score"]["rows"])):
            hoja = cuaderno(datos[clave], activo)
            mesa = montar(hoja, clave)
            sufijo = clave + ("-grupo%d" % (activo + 1) if activo else "")
            mesa.convert("RGB").save(AQUI / ("boceto-a2-%s.png" % sufijo))
            zonas = []
            for (x, y, w, h_, info) in hoja.zonas:
                tip = doble(recuadro(info))
                px, py = pos_recuadro((x, y, w, h_), tip)
                zonas.append({"x": (OX + x) * 2, "y": (OY + y) * 2, "w": w * 2, "h": h_ * 2, "tx": px, "ty": py,
                              "tw": tip.width, "th": tip.height, "img": data_uri(tip),
                              "alt": " ".join([info[0] + "."] + info[2] + info[3])})
                if activo == 0 and info[0].startswith("Puntos del grupo") and y > 180:
                    demo = mesa.copy()
                    ImageDraw.Draw(demo).rectangle([(OX + x) * 2 - 2, (OY + y) * 2 - 2, (OX + x + w) * 2 + 1, (OY + y + h_) * 2 + 1], outline=(255, 190, 40, 255), width=2)
                    demo.alpha_composite(tip, (px, py))
                    demo.crop((0, 0) + VISTA).convert("RGB").save(AQUI / ("detalle-a2-%s.png" % clave))
            selectores = [{"x": (OX + x) * 2, "y": (OY + y) * 2, "w": w * 2, "h": h_ * 2, "grupo": n}
                          for (x, y, w, h_, n) in hoja.selectores]
            estados.append({"img": data_uri(mesa.crop((0, 0) + VISTA).convert("RGB")), "zonas": zonas,
                            "selectores": selectores, "mesa": data_uri(mesa.convert("RGB"))})
            print(sufijo, "zonas:", len(zonas), "selectores:", len(selectores))
        antes = Image.open(AQUI / ("boceto-a-%s.png" % clave)).convert("RGB").crop((0, 0) + VISTA)
        escenarios[clave] = {"titulo": titulo, "estados": estados, "antes": data_uri(antes)}
    plantilla = (AQUI / "plantilla.html").read_text(encoding="utf-8")
    html = plantilla.replace("__DATOS__", json.dumps(escenarios, ensure_ascii=False))
    (AQUI / "bocetos.html").write_text(html, encoding="utf-8")
    print("bocetos.html", (AQUI / "bocetos.html").stat().st_size)


if __name__ == "__main__":
    principal()
