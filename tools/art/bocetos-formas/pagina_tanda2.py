"""Página de revisión de la segunda tanda (30/11/2026): test-results/bocetos-tanda2/index.html.

Lee items.json y los PNG que deja bocetos_tanda2.py. Uso: py -3.13 tools/art/bocetos-formas/pagina_tanda2.py
"""
from __future__ import annotations

import html
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import medallas as md  # noqa: E402

OUT = os.path.join(ROOT, "test-results", "bocetos-tanda2")
RARITY = {"common": "Común", "rare": "Rara", "epic": "Épica", "legendary": "Legendaria", "iconic": "Icónica"}
SHAPE = {g: name for g, (name, _, _) in md.SHAPES_B.items()}
NEW_GROUPS = {"elem", "boss", "risk", "iconic"}

CSS = """
:root{--table:#161f40;--panel:#1e2a52;--line:#33427a;--ivory:#fff2d2;--muted:#b9c2e0;--common:#d8854a;--rare:#aeb8c8;--epic:#a874e0;--legendary:#ecbc42;--iconic:#8ccaf0;
--display:"Pixelify Sans","Silkscreen",ui-monospace,monospace;--body:"Inter",system-ui,sans-serif;color-scheme:dark}
body{background:var(--table);color:var(--ivory);font-family:var(--body);line-height:1.5}
main{max-width:1180px;margin:0 auto;padding-block:32px 64px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));display:grid;gap:40px}
h1,h2{font-family:var(--display);font-weight:600;text-wrap:balance;margin:0}
h1{font-size:2.1rem}h2{font-size:1.35rem}
.lede{color:var(--muted);max-width:68ch;margin:8px 0 0}
section{display:grid;gap:14px}
.group-head{display:flex;flex-wrap:wrap;align-items:baseline;gap:6px 14px}
.shape{color:var(--muted);font-size:.9rem}
.tag{font-size:.72rem;letter-spacing:.06em;text-transform:uppercase;border:1px solid var(--line);padding:1px 8px;border-radius:99px;color:var(--iconic)}
.context{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:10px;overflow-x:auto}
.context img{image-rendering:pixelated;display:block;max-width:none;height:120px}
.context figcaption{color:var(--muted);font-size:.82rem;margin-top:6px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:14px}
.card{display:grid;grid-template-columns:96px 1fr;gap:12px;align-items:start;background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:12px;min-width:0}
.card img{image-rendering:pixelated;width:96px;height:auto}
.card h3{margin:0;font-size:1rem}
.meta{font-size:.78rem;color:var(--muted);font-variant-numeric:tabular-nums;display:flex;gap:8px;flex-wrap:wrap;margin:2px 0 6px}
.r{font-weight:600}.r-common{color:var(--common)}.r-rare{color:var(--rare)}.r-epic{color:var(--epic)}.r-legendary{color:var(--legendary)}.r-iconic{color:var(--iconic)}
.card p{margin:0;font-size:.88rem;min-width:0}
.notes{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:16px 20px}
.notes ul{margin:8px 0 0;padding-left:20px;display:grid;gap:6px}
"""


def card(item, prefix):
    rid = item["rarity"]
    return (f'<article class="card"><img src="{prefix}-{item["id"]}.png" alt="{html.escape(item["name"])}">'
            f'<div><h3>{html.escape(item["name"])}</h3><div class="meta"><span>{item["code"]}</span>'
            f'<span class="r r-{rid}">{RARITY[rid]}</span></div><p>{html.escape(item["description"])}</p></div></article>')


def main():
    items = json.load(open(os.path.join(OUT, "items.json"), encoding="utf-8"))
    by_id = {i["id"]: i for i in items}
    parts = []
    for group, title, ids in md.GROUPS:
        new = [cid for cid in ids if cid in by_id]
        if not new:
            continue
        tag = '<span class="tag">Grupo nuevo</span>' if group in NEW_GROUPS else ""
        context = "" if group in NEW_GROUPS else (
            f'<figure class="context"><img src="grupo-{group}.png" alt="Medallas del grupo {html.escape(title)}">'
            f'<figcaption>El grupo completo: primero las que ya están en el juego, a la derecha las nuevas.</figcaption></figure>')
        cards = "".join(card(by_id[cid], "medalla") for cid in new)
        parts.append(f'<section><div class="group-head"><h2>{html.escape(title)}</h2><span class="shape">Silueta: {html.escape(SHAPE[group])}</span>{tag}</div>'
                     f'{context}<div class="grid">{cards}</div></section>')
    uses = "".join(card(i, "moneda") for i in items if i["kind"] == "moneda")
    page = f"""<title>Medallas, segunda tanda</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600&family=Pixelify+Sans:wght@500;600&display=swap">
<style>{CSS}</style>
<main>
<header><h1>Medallas y monedas, segunda tanda</h1>
<p class="lede">Bocetos para aprobar antes de integrarlos al juego: 29 medallas y 10 monedas de un uso. Cada medalla usa la silueta y el esmalte de su grupo, y el borde de metal de su rareza; las icónicas estrenan un borde celeste. Las imágenes están a 6×.</p></header>
{''.join(parts)}
<section><div class="group-head"><h2>Monedas de un uso</h2><span class="shape">Ficha esmaltada naranja, como las 18 actuales</span></div><div class="grid">{uses}</div></section>
<aside class="notes"><h2>Para revisar</h2><ul>
<li>Cuatro grupos nuevos con silueta propia: elementos (orbe), jefes (chapa octogonal), riesgo (rombo de naipe) e icónicas (Sol de Mayo).</li>
<li>Las icónicas tienen nombres provisionales hasta que traigas las referencias argentinas.</li>
<li>Las legendarias van en el grupo de su mecánica, con el borde dorado de siempre.</li>
</ul></aside>
</main>"""
    open(os.path.join(OUT, "index.html"), "w", encoding="utf-8").write(page)
    print("ok", os.path.join(OUT, "index.html"))


if __name__ == "__main__":
    main()
