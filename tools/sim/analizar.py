"""Resume las corridas de simulación de una versión de balance.

Uso:  py -3.13 tools/sim/analizar.py --version base [--salida test-results/sim/base/resumen.json]
Lee test-results/sim/<version>/*.jsonl y calcula las métricas de docs/BALANCE-SIMULACION.md.
"""
import argparse, glob, json, os, statistics, sys
from collections import Counter, defaultdict

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FRANJAS = [("paliza", 0.0, 0.60), ("derrota_ajustada", 0.60, 1.0), ("victoria_ajustada", 1.0, 1.25),
           ("victoria_comoda", 1.25, 2.0), ("victoria_aplastante", 2.0, 5.0), ("roto", 5.0, 1e18)]
PERFILES = ["azar", "novato", "competente", "especialista", "optimizador"]


def cargar(version):
    por_perfil = defaultdict(list)
    for ruta in glob.glob(os.path.join(RAIZ, "test-results", "sim", version, "*.jsonl")):
        with open(ruta, encoding="utf-8") as f:
            for linea in f:
                if linea.strip():
                    r = json.loads(linea)
                    por_perfil[r["profile"]].append(r)
    return por_perfil


def franja(margen, gano):
    # El margen de una derrota nunca llega a 1; el de una victoria nunca baja de 1.
    for nombre, bajo, alto in FRANJAS:
        if bajo <= margen < alto:
            return nombre
    return "roto"


def pct(parte, total):
    return round(100.0 * parte / total, 1) if total else 0.0


def mejor_mano(r):
    mejor = 0
    for e in r["encounters"]:
        for _, total in e.get("plays", []):
            mejor = max(mejor, total)
    return mejor


def resumen_perfil(campanias):
    n = len(campanias)
    gano22 = sum(1 for r in campanias if r["result"] == "won")
    gano21 = sum(1 for r in campanias if r["encounters_won"] >= 21)
    trabadas = sum(1 for r in campanias if r["result"].startswith("stuck"))
    todos = [e for r in campanias for e in r["encounters"]]
    bandas = Counter(franja(e["margin"], e["won"]) for e in todos)
    # Supervivencia por encuentro (índice global 1..22) y por nivel.
    por_indice = defaultdict(lambda: [0, 0])
    por_nivel = defaultdict(lambda: [0, 0])
    por_tipo = defaultdict(lambda: [0, 0])
    por_jefe = defaultdict(lambda: [0, 0])
    for r in campanias:
        for i, e in enumerate(r["encounters"], start=1):
            por_indice[i][0] += 1
            por_indice[i][1] += 1 if e["won"] else 0
            por_nivel[e["level"]][0] += 1
            por_nivel[e["level"]][1] += 1 if e["won"] else 0
            por_tipo[e["kind"]][0] += 1
            por_tipo[e["kind"]][1] += 1 if e["won"] else 0
            if e["kind"] == "boss":
                por_jefe[e["boss"]][0] += 1
                por_jefe[e["boss"]][1] += 1 if e["won"] else 0
    muertes_nivel = Counter(r["level_reached"] for r in campanias if r["result"] == "lost")
    muertes_tipo = Counter(r["encounters"][-1]["kind"] for r in campanias if r["result"] == "lost" and r["encounters"])
    # Variación entre campañas: margen medio de lo jugado y reparto de dónde terminan.
    medias = [statistics.mean(e["margin"] for e in r["encounters"]) for r in campanias if r["encounters"]]
    fin = Counter(len(r["encounters"]) for r in campanias)
    manos = [r["encounters"] and sum(e["hands"] for e in r["encounters"]) or 0 for r in campanias]
    mejores = [mejor_mano(r) for r in campanias]
    mejores.sort()
    puntos_mano = [t for r in campanias for e in r["encounters"] for _, t in e.get("plays", [])]
    ganadoras = [r for r in campanias if r["result"] == "won"]
    return {
        "campanias": n, "gano_21": pct(gano21, n), "gano_22": pct(gano22, n), "trabadas": trabadas,
        "encuentros": len(todos),
        "franjas_pct": {nombre: pct(bandas.get(nombre, 0), len(todos)) for nombre, _, _ in FRANJAS},
        "centro_pct": pct(sum(bandas.get(x, 0) for x in ("derrota_ajustada", "victoria_ajustada", "victoria_comoda")), len(todos)),
        "supervivencia_por_encuentro": {i: [v[0], pct(v[1], v[0])] for i, v in sorted(por_indice.items())},
        "victoria_por_nivel": {l: [v[0], pct(v[1], v[0])] for l, v in sorted(por_nivel.items())},
        "victoria_por_tipo": {t: [v[0], pct(v[1], v[0])] for t, v in por_tipo.items()},
        "victoria_por_jefe": {j: [v[0], pct(v[1], v[0])] for j, v in sorted(por_jefe.items())},
        "muertes_por_nivel": dict(sorted(muertes_nivel.items())),
        "muertes_por_tipo": dict(muertes_tipo),
        "margen_medio_campania": {"media": round(statistics.mean(medias), 2) if medias else 0,
                                   "desvio": round(statistics.pstdev(medias), 2) if medias else 0,
                                   "p10": round(sorted(medias)[int(0.1 * len(medias))], 2) if medias else 0,
                                   "p50": round(sorted(medias)[len(medias) // 2], 2) if medias else 0,
                                   "p90": round(sorted(medias)[int(0.9 * len(medias)) - 1], 2) if medias else 0},
        "encuentros_jugados_por_campania": {"media": round(statistics.mean(len(r["encounters"]) for r in campanias), 1),
                                              "reparto": dict(sorted(fin.items()))},
        "manos_por_campania": round(statistics.mean(manos), 1) if manos else 0,
        "mejor_mano": {"mediana": mejores[len(mejores) // 2] if mejores else 0, "p90": mejores[int(0.9 * len(mejores)) - 1] if mejores else 0,
                        "maxima": mejores[-1] if mejores else 0},
        "puntos_por_mano_medio": round(statistics.mean(puntos_mano), 1) if puntos_mano else 0,
        "rotas_pct": pct(sum(1 for r in campanias if any(e["margin"] >= 5.0 for e in r["encounters"])), n),
        "ganadoras_21_pct_margen_medio_alto": pct(sum(1 for r in ganadoras if statistics.mean(e["margin"] for e in r["encounters"]) >= 2.0), len(ganadoras)),
        "ms_medio": round(statistics.mean(r["ms"] for r in campanias)),
    }


def uso_de_piezas(campanias):
    """Qué monedas, elementos y metales aparecen en las campañas que ganan frente a las que pierden."""
    ganan = [r for r in campanias if r["encounters_won"] >= 21]
    resto = [r for r in campanias if r["encounters_won"] < 21]
    def conteo(grupo):
        c = Counter()
        for r in grupo:
            piezas = set(r["build"]["coins"])
            for d in r["build"]["dice"]:
                if d["material"] != "basic": piezas.add("material:" + d["material"])
                if d["element"]: piezas.add("element:" + d["element"])
                if d["shell"]: piezas.add("shell:" + d["shell"])
            for id_, nivel in r["build"]["stickers"].items():
                piezas.add("sticker:" + id_)
            c.update(piezas)
        return c
    a, b = conteo(ganan), conteo(resto)
    filas = []
    for pieza in set(a) | set(b):
        pg = a[pieza] / len(ganan) if ganan else 0
        pr = b[pieza] / len(resto) if resto else 0
        filas.append({"pieza": pieza, "en_ganadoras_pct": round(100 * pg, 1), "en_resto_pct": round(100 * pr, 1), "diferencia": round(100 * (pg - pr), 1),
                      "total": a[pieza] + b[pieza]})
    filas = [f for f in filas if f["total"] >= 8]
    filas.sort(key=lambda f: -f["diferencia"])
    return {"ganadoras": len(ganan), "resto": len(resto), "mas_asociadas_a_ganar": filas[:12], "mas_asociadas_a_perder": filas[-8:][::-1]}


def compras(campanias):
    c = Counter()
    for r in campanias:
        for p in r["purchases"]:
            c[p["what"].split(":")[0]] += 1
    return dict(c.most_common())


def rotas(campanias, tope=8):
    filas = []
    for r in campanias:
        filas.append((mejor_mano(r), r))
    filas.sort(key=lambda x: -x[0])
    salida = []
    for mano, r in filas[:tope]:
        salida.append({"semilla": r["seed"], "mejor_mano": mano, "resultado": r["result"], "nivel": r["level_reached"], "monedas": r["build"]["coins"],
                       "dados": [f'{d["material"]}/{d["element"] or "-"}/{d["shell"] or "-"}' for d in r["build"]["dice"]],
                       "numeros": r["build"]["global_points"], "stickers": r["build"]["stickers"]})
    return salida


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--version", default="base")
    p.add_argument("--salida", default="")
    a = p.parse_args()
    datos = cargar(a.version)
    if not datos:
        sys.exit("No hay corridas para esa versión.")
    resultado = {"version": a.version, "perfiles": {}}
    for perfil in PERFILES:
        if perfil not in datos: continue
        resultado["perfiles"][perfil] = resumen_perfil(datos[perfil])
        resultado["perfiles"][perfil]["compras"] = compras(datos[perfil])
        resultado["perfiles"][perfil]["piezas"] = uso_de_piezas(datos[perfil])
        resultado["perfiles"][perfil]["campanias_rotas"] = rotas(datos[perfil])
    salida = a.salida or os.path.join(RAIZ, "test-results", "sim", a.version, "resumen.json")
    with open(salida, "w", encoding="utf-8") as f:
        json.dump(resultado, f, ensure_ascii=False, indent=1)
    # Vista corta en consola.
    for perfil, r in resultado["perfiles"].items():
        print(f"\n== {perfil}: {r['campanias']} campañas, gana 21: {r['gano_21']}%  gana 22: {r['gano_22']}%  trabadas: {r['trabadas']}")
        print("   franjas %:", r["franjas_pct"], " centro:", r["centro_pct"])
        print("   margen medio por campaña:", r["margen_medio_campania"], " rotas %:", r["rotas_pct"])
        print("   victoria por nivel:", {k: v[1] for k, v in r["victoria_por_nivel"].items()}, " tipo:", {k: v[1] for k, v in r["victoria_por_tipo"].items()})
        print("   mejor mano:", r["mejor_mano"], " pts/mano:", r["puntos_por_mano_medio"], " ms:", r["ms_medio"])
    print("\nGuardado en", salida)


if __name__ == "__main__":
    main()
