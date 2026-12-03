"""Detalle por nivel de una versión: margen mediano, muertes por nivel y tipo. Uso: py -3.13 tools/sim/detalle.py t2 [perfil ...]"""
import glob, json, os, statistics as st, sys
from collections import Counter, defaultdict
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
version = sys.argv[1]
perfiles = sys.argv[2:] or ["competente", "optimizador", "novato"]
for p in perfiles:
    C = [json.loads(l) for f in glob.glob(os.path.join(RAIZ, "test-results", "sim", version, f"{p}-*.jsonl")) for l in open(f, encoding="utf-8")]
    if not C: continue
    byl = defaultdict(list); d = Counter(); manos = defaultdict(list)
    for r in C:
        for e in r["encounters"]:
            byl[e["level"]].append(e["margin"])
            if e["won"]: manos[e["level"]].append(e["hands"])
        if r["result"] == "lost": d[(r["encounters"][-1]["level"], r["encounters"][-1]["kind"])] += 1
    g22 = sum(r["result"] == "won" for r in C) / len(C)
    print(f"{p} n={len(C)} gana22={100*g22:.0f}%")
    print("  margen mediano:", {l: round(st.median(v), 2) for l, v in sorted(byl.items())})
    print("  manos usadas al ganar:", {l: round(st.mean(v), 2) for l, v in sorted(manos.items())})
    print("  muertes:", sorted(d.items()))
