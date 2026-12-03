"""Economía y comportamiento de compra de una versión de simulación (v2 en adelante).

Uso:  py -3.13 tools/sim/economia.py v2 [perfiles]
Cuánta plata sobra al salir de cada tienda, cuántos cambios de medalla y usos de monedas de un uso hay por campaña.
"""
import glob, json, os, statistics, sys
from collections import Counter, defaultdict

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def cargar(version):
    por_perfil = defaultdict(list)
    for ruta in glob.glob(os.path.join(RAIZ, "test-results", "sim", version, "*.jsonl")):
        with open(ruta, encoding="utf-8") as f:
            for linea in f:
                if linea.strip():
                    r = json.loads(linea)
                    por_perfil[r["profile"]].append(r)
    return por_perfil


def pct(a, b):
    return round(100.0 * a / b, 1) if b else 0.0


def mediana(v):
    return statistics.median(v) if v else 0


def main():
    version = sys.argv[1]
    filtro = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    datos = cargar(version)
    for perfil, campanias in datos.items():
        if filtro and perfil not in filtro:
            continue
        if not campanias or "shops" not in campanias[0]:
            continue
        tiendas = [s for r in campanias for s in r["shops"] if not s.get("seed")]
        n = len(campanias)
        print(f"\n== {perfil}: {n} campañas, {len(tiendas)} visitas a la tienda (sin el maletín)")
        sobra = [s["cash_out"] for s in tiendas]
        print(f"   plata al salir: mediana ${mediana(sobra)}, media ${statistics.mean(sobra):.1f}, p90 ${sorted(sobra)[int(.9*len(sobra))-1]}; "
              f"≥10: {pct(sum(1 for x in sobra if x>=10), len(sobra))}%  ≥20: {pct(sum(1 for x in sobra if x>=20), len(sobra))}%  ≥40: {pct(sum(1 for x in sobra if x>=40), len(sobra))}%")
        entra = [s["cash_in"] for s in tiendas]
        print(f"   plata al entrar: mediana ${mediana(entra)}; compras por visita {statistics.mean(s['bought'] for s in tiendas):.2f}; "
              f"cambios por visita {statistics.mean(s['swaps'] for s in tiendas):.2f}; renovaciones {statistics.mean(s['refreshes'] for s in tiendas):.2f}")
        print(f"   ofertas que alcanzaban y no se compraron: media {statistics.mean(s['affordable_left'] for s in tiendas):.2f}; visitas con alguna: {pct(sum(1 for s in tiendas if s['affordable_left']>0), len(tiendas))}%")
        por_nivel = defaultdict(list)
        for s in tiendas:
            por_nivel[s["level"]].append(s)
        print("   por nivel (entra / sale / compras / cambios): " + " | ".join(
            f"{l}: ${mediana([s['cash_in'] for s in v])}/${mediana([s['cash_out'] for s in v])}/{statistics.mean(s['bought'] for s in v):.1f}/{statistics.mean(s['swaps'] for s in v):.1f}" for l, v in sorted(por_nivel.items())))
        medallas = [s["medals"] for s in tiendas]
        print(f"   medallas al salir: media {statistics.mean(medallas):.1f} de 5; monedas de un uso: media {statistics.mean(s['consumables'] for s in tiendas):.2f} de 2")
        cambios = [len(r["swaps"]) for r in campanias]
        print(f"   cambios de medalla/moneda por campaña: media {statistics.mean(cambios):.1f}; campañas sin ninguno: {pct(sum(1 for c in cambios if c==0), n)}%")
        usos = Counter(u["kind"] for r in campanias for u in r["uses"])
        print(f"   usos de monedas de un uso por campaña: {sum(usos.values())/n:.1f}; por tipo: {dict(usos.most_common(10))}")
        compras = Counter(p["what"].split(":")[0] for r in campanias for p in r["purchases"])
        print(f"   compras por tipo (por campaña): { {k: round(v/n,1) for k,v in compras.most_common()} }")
        sale = Counter(s["out"] for r in campanias for s in r["swaps"])
        entra_m = Counter(s["in"] for r in campanias for s in r["swaps"])
        print(f"   se venden más: {sale.most_common(6)}")
        print(f"   se compran para cambiar: {entra_m.most_common(6)}")


if __name__ == "__main__":
    main()
