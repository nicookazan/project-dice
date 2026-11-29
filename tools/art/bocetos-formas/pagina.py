"""Arma la página de revisión de los bocetos de formas (28/11/2026): test-results/bocetos-formas/pagina.html.
Uso: py -3.13 tools/art/bocetos-formas/pagina.py   (después de capturas.gd, stickers_formas.py y medallas.py)
"""
from __future__ import annotations

import base64
import html
import io
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import medallas as md  # noqa: E402
import stickers_formas as sf  # noqa: E402

OUT = md.OUT
E = html.escape


def uri(img) -> str:
    if isinstance(img, str):
        img = Image.open(os.path.join(OUT, img))
    b = io.BytesIO()
    img.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def img(src, w, h, alt, cls="px"):
    return f'<img class="{cls}" src="{uri(src)}" width="{w}" height="{h}" alt="{E(alt)}">'


def sized(name, alt, cls="px", scale=1.0):
    im = Image.open(os.path.join(OUT, name))
    return img(name, int(im.width * scale), int(im.height * scale), alt, cls)


STICKER_PROPS = [
    ("A", "Clásicas", "Formas de calcomanía de siempre, con lados rectos y curvos mezclados."),
    ("B", "Con onda", "Siluetas más marcadas. Es la que más se distingue en el termo."),
    ("C", "Troqueladas", "El borde sigue a los dados. Luce en grande; en el termo las formas se parecen más entre sí."),
]
STICKER_C_SHORT = {"pair_loose": "Maní", "trio": "Trébol", "straight": "Rampa", "full": "Hexágono ancho", "poker": "Cuadrado blando", "generala": "Cruz blanda"}


def sticker_section():
    out = []
    for prop, title, note in STICKER_PROPS:
        rows = []
        for gold, label in ((False, "Nivel 1 a 9"), (True, "Nivel 10 o más")):
            cells = []
            for sid in sf.IDS:
                cv, _ = sf.render(prop, sid, True, gold)
                shape = STICKER_C_SHORT[sid] if prop == "C" else sf.SHAPES[prop][sid][0]
                cap = "" if gold else f"<figcaption><b>{E(sf.NAMES[sid])}</b><span>{E(shape)}</span></figcaption>"
                cells.append(f"<figure>{img(cv.image(), 128, 128, sf.NAMES[sid] + ' ' + shape)}{cap}</figure>")
            rows.append(f'<p class="lvl">{label}</p><div class="stickers">{"".join(cells)}</div>')
        arts = {sid: sf.render(prop, sid, False, False)[0].image() for sid in sf.IDS}
        _, moved = sf.fit_spots(arts, sf.SMALL_CELL)
        moves = ", ".join(f"{sf.NAMES[k]} {abs(v[0]) + abs(v[1])} px" for k, v in moved.items())
        move_text = f"Para que no se encimen se corren apenas: {moves}." if moves else "Todos quedan en su lugar de hoy."
        out.append(f'<article class="prop" id="sticker-{prop}"><h3><i>{prop}</i> {E(title)}</h3><p>{E(note)} {E(move_text)}</p>{"".join(rows)}</article>')
    return "".join(out)


def thermos_section():
    blocks = []
    for key, label, where, suffix in (("mesa", "En la mesa", "mesa", ""), ("tienda", "En la tienda", "tienda", ""), ("oro", "Nivel 10 o más", "mesa", "-oro")):
        cells = []
        for prop, cap in (("hoy", "Hoy"), ("A", "A · Clásicas"), ("B", "B · Con onda"), ("C", "C · Troqueladas")):
            if prop == "hoy" and not suffix:  # lo de hoy es la captura del juego, no una composición
                src = Image.open(os.path.join(OUT, f"fondo-{where}-hoy.png")).crop(sf.CROPS[where])
                src = src.resize((src.width * 3, src.height * 3), Image.NEAREST)
            else:
                src = Image.open(os.path.join(OUT, f"termo-{where}-{prop}{suffix}.png"))
            cells.append(f"<figure>{img(src, src.width // 2 * 1, src.height // 2 * 1, label + ' ' + cap, 'shot')}<figcaption><b>{cap}</b></figcaption></figure>")
        blocks.append(f'<div class="view" data-group="termo" data-key="{key}"{"" if key == "mesa" else " hidden"}><div class="thermos">{"".join(cells)}</div></div>')
    tabs = "".join(f'<button type="button" data-tab="termo" data-key="{k}" aria-pressed="{str(k == "mesa").lower()}">{t}</button>'
                   for k, t in (("mesa", "En la mesa"), ("tienda", "En la tienda"), ("oro", "Dorados")))
    full = "".join(f"<figure>{sized(f'pantalla-mesa-stickers-{p}.png', 'Mesa completa con stickers ' + p, 'shot', .5)}<figcaption><b>Mesa completa · {p}</b></figcaption></figure>" for p in "ABC")
    return f'<div class="tabs">{tabs}</div>{"".join(blocks)}<details><summary>Ver la pantalla completa de cada propuesta</summary><div class="screens">{full}</div></details>'


def legend():
    rows = []
    for group, name, ids in md.GROUPS:
        sample = ids[0]
        a = img(f"medallas/A-{sample}.png", 60, 82, name + " A")
        b = img(f"medallas/B-{sample}.png", 64, 72, name + " B")
        rows.append(f"<li><div class='pair'>{a}{b}</div><div><b>{E(name)}</b><span><i>A</i> {E(md.SHAPES_A[group][0])}</span>"
                    f"<span><i>B</i> {E(md.SHAPES_B[group][0])}</span><small>{len(ids)} medallas</small></div></li>")
    return f'<ul class="legend">{"".join(rows)}</ul>'


def catalog_section(data):
    rarity = {"common": "Común", "rare": "Rara", "epic": "Épica", "legendary": "Legendaria"}
    out = []
    for group, name, ids in md.GROUPS:
        cards = []
        for cid in ids:
            d = data[cid]
            a = img(f"medallas/A-{cid}.png", 90, 123, d["name"] + ", boceto A")
            b = img(f"medallas/B-{cid}.png", 96, 108, d["name"] + ", boceto B")
            cards.append(f"<li><div class='pair'><span>{a}<i>A</i></span><span>{b}<i>B</i></span></div><b>{E(d['name'])}</b>"
                         f"<small>{d['code']} · {rarity[d['rarity']]}</small><p>{E(d['description'])}</p></li>")
        out.append(f'<section class="group"><h3>{E(name)}</h3><ul class="medals">{"".join(cards)}</ul></section>')
    return "".join(out)


def inventory_section():
    blocks = []
    for prop in "AB":
        parts = [f'<h4>En la mesa</h4>']
        for key in ("1", "2"):
            parts.append(sized(f"inv-mesa-{prop}-{key}-zoom.png", f"Inventario de la mesa, propuesta {prop}", "shot wide", 1.0))
        parts.append('<h4>En la tienda (5 lugares, y 7 con Bolsillo)</h4>')
        for key in ("1", "2", "7"):
            parts.append(sized(f"inv-tienda-{prop}-{key}-zoom.png", f"Bandeja de la tienda, propuesta {prop}", "shot tray", .5))
        parts.append("<h4>Pantallas completas</h4><div class='screens'>")
        parts.append(f"<figure>{sized(f'inv-mesa-{prop}-1.png', 'Mesa con medallas ' + prop, 'shot', .5)}</figure>")
        parts.append(f"<figure>{sized(f'inv-tienda-{prop}-1.png', 'Tienda con medallas ' + prop, 'shot', .5)}</figure></div>")
        blocks.append(f'<div class="view" data-group="inv" data-key="{prop}"{"" if prop == "A" else " hidden"}>{"".join(parts)}</div>')
    tabs = "".join(f'<button type="button" data-tab="inv" data-key="{k}" aria-pressed="{str(k == "A").lower()}">{t}</button>'
                   for k, t in (("A", "A · Condecoraciones"), ("B", "B · Insignias")))
    return f'<div class="tabs">{tabs}</div>{"".join(blocks)}'


CSS = """
/* Una sola columna; el fondo es el capitoné azul noche del inventario. */
:root{--bg:#0e1530;--panel:#17214a;--line:#34427c;--ink:#f6ecd2;--dim:#b4b8d8;--gold:#f0c850;--felt:#3a0d18;
--display:'Pixelify Sans',ui-monospace,monospace;--body:'IBM Plex Sans',system-ui,sans-serif;color-scheme:dark}
body{background:var(--bg);color:var(--ink);font:15px/1.55 var(--body)}
main{max-width:1060px;margin:0 auto;padding-block:28px 60px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
h1,h2,h3,h4{font-family:var(--display);line-height:1.2;text-wrap:balance;margin:0}
h1{font-size:34px;color:var(--gold)}
h2{font-size:26px;color:var(--gold);margin-top:48px;border-top:2px solid var(--line);padding-top:20px}
h3{font-size:20px;margin-top:26px}h4{font-size:16px;color:var(--dim);margin:18px 0 8px}
p{max-width:68ch;margin:8px 0}
nav{display:flex;flex-wrap:wrap;gap:8px 18px;margin-top:10px}a{color:var(--gold)}
i{font-style:normal;font-family:var(--display);color:var(--bg);background:var(--gold);padding:0 6px}
.px{image-rendering:pixelated;max-width:100%;height:auto}
.shot{image-rendering:pixelated;max-width:100%;height:auto;display:block}
figure{margin:0;min-width:0}figcaption{display:flex;flex-direction:column;text-align:center}figcaption span{color:var(--dim);font-size:13px}
.stickers{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:8px;background:var(--felt);padding:12px;justify-items:center}
.lvl{color:var(--dim);font-size:13px;margin:12px 0 4px}
.thermos{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;justify-items:center}
.tabs{display:flex;flex-wrap:wrap;gap:8px;margin:14px 0}
button{font:600 14px var(--display);background:var(--panel);color:var(--ink);border:2px solid var(--line);padding:8px 14px;cursor:pointer}
button[aria-pressed=true]{background:var(--gold);color:var(--bg);border-color:var(--gold)}
button:focus-visible,summary:focus-visible,a:focus-visible{outline:2px solid var(--ink);outline-offset:2px}
details{margin-top:14px}summary{cursor:pointer;color:var(--gold)}
.screens{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(420px,100%),1fr));gap:14px;margin-top:10px}
ul{list-style:none;padding:0;margin:12px 0}
.legend{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(320px,100%),1fr));gap:10px}
.legend li{display:flex;gap:14px;align-items:center;background:var(--panel);padding:10px 12px}
.legend li>div:last-child{display:flex;flex-direction:column;min-width:0}.legend span{font-size:13px}.legend small{color:var(--dim)}
.pair{display:flex;gap:10px;align-items:flex-end;justify-content:center}
.medals{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(230px,100%),1fr));gap:10px}
.medals li{background:var(--panel);padding:12px;display:flex;flex-direction:column;min-width:0}
.medals .pair span{display:flex;flex-direction:column;align-items:center;gap:4px}.medals .pair i{font-size:12px}
.medals b{margin-top:8px}.medals small{color:var(--dim)}.medals p{font-size:13px;margin:4px 0 0}
.wide,.tray{margin-bottom:8px}
@media(max-width:640px){.stickers{grid-template-columns:repeat(3,minmax(0,1fr))}.thermos{grid-template-columns:repeat(2,minmax(0,1fr))}}
"""

JS = """
document.querySelectorAll('button[data-tab]').forEach(function(b){b.addEventListener('click',function(){
var g=b.dataset.tab,k=b.dataset.key;
document.querySelectorAll('button[data-tab="'+g+'"]').forEach(function(o){o.setAttribute('aria-pressed',String(o===b))});
document.querySelectorAll('.view[data-group="'+g+'"]').forEach(function(v){v.hidden=v.dataset.key!==k});});});
"""


def main():
    data = md.catalog()
    page = f"""<title>Stickers y medallas: bocetos</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Pixelify+Sans:wght@500;700&family=IBM+Plex+Sans:wght@400;600&display=swap">
<style>{CSS}</style>
<main>
<h1>Stickers y medallas</h1>
<p>Bocetos para elegir. Nada está integrado al juego. Las monedas de un uso quedan como hoy.</p>
<nav><a href="#stickers">Stickers</a><a href="#termo">En el termo</a><a href="#grupos">Formas de las medallas</a><a href="#medallas">Las 58 medallas</a><a href="#inventario">Inventario</a></nav>

<h2 id="stickers">Stickers: tres juegos de formas</h2>
<p>Cambia solo la silueta. Los colores, los dados, el borde de vinilo y el dorado desde el nivel 10 son los de hoy.</p>
{sticker_section()}

<h2 id="termo">Cómo quedan en el termo</h2>
<p>Con los seis pegados, en su lugar y con su giro. «Hoy» en mesa y tienda es una captura del juego.</p>
{thermos_section()}

<h2 id="grupos">Medallas: una forma por grupo</h2>
<p>La forma y el color dicen qué hace. El metal del borde dice la rareza, como hoy: cobre común, plata rara, violeta épica, oro legendaria. El dibujo de adentro dice cuál es.</p>
<p><i>A</i> Condecoraciones: dije geométrico colgado de una cinta del color del grupo. <i>B</i> Insignias: sin cinta, con una silueta que alude a lo que hace el grupo.</p>
{legend()}

<h2 id="medallas">Las 58 medallas, dos bocetos de cada una</h2>
{catalog_section(data)}

<h2 id="inventario">Cómo quedan en el inventario</h2>
<p>Sobre capturas reales, a la escala del juego (cada píxel del dibujo ocupa 2×2 en pantalla). La moneda «×2» es de un uso y no cambia. Con 7 lugares la tienda queda muy justa: las medallas se tocan y el contador «7/7» pisa la última, así que al integrar habría que correrlo.</p>
{inventory_section()}

<h2>Qué decirme</h2>
<p>Para los stickers, A, B o C, o qué forma de cuál para cada categoría. Para las medallas, A o B como estilo, y los dibujos que quieras tomar del otro o rehacer.</p>
</main>
<script>{JS}</script>
"""
    path = os.path.join(OUT, "pagina.html")
    open(path, "w", encoding="utf-8").write(page)
    print(path, round(len(page.encode()) / 1e6, 2), "MB")


if __name__ == "__main__":
    main()
