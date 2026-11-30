"""Arma la página de escucha en test-results/bocetos-audio/ (después de musica.py, sonidos.py y a_mp3.ps1).

Uso: py -3.13 tools/audio/bocetos/armar_pagina.py
"""
import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "test-results" / "bocetos-audio"

data = {"musica": json.loads((OUT / "musica.json").read_text("utf-8")),
        "sfx": json.loads((OUT / "sonidos.json").read_text("utf-8"))}
# de la primera vuelta solo queda el tango B
music = data["musica"]
music["loops"] = {k: v for k, v in music["loops"].items() if k.startswith("B")}
music["songs"] = {"B": {**music["songs"]["B"], "name": "Orquesta del paño"}}

art = OUT / "art"
art.mkdir(exist_ok=True)
for source, name in (("vaso-v3.png", "vaso.png"), ("vaso-frente-v3.png", "frente.png")):
    Image.open(ROOT / "assets/art/pixel-v3" / source).save(art / name)
die = Image.open(ROOT / "assets/art/ivory-die-front-v4.png").convert("RGBA")
die.crop(die.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()).resize((31, 31), Image.LANCZOS).save(art / "dado.png")

page = (HERE / "pagina.html").read_text("utf-8")
assert page.count("/*DATOS*/null") == 1
page = page.replace("/*DATOS*/null", json.dumps(data, ensure_ascii=False))
(OUT / "index.html").write_text(page, "utf-8")

files = [f"musica/{key}.mp3" for key in data["musica"]["loops"]]
files += [path for paths in data["sfx"]["elegidos"].values() for path in paths]
files += ["art/vaso.png", "art/frente.png", "art/dado.png"]
missing = [f for f in files if not (OUT / f).exists()]
assert not missing, missing
(OUT / "archivos.json").write_text(json.dumps({f: f for f in files}), "utf-8")
print(len(files), "archivos,", round(sum((OUT / f).stat().st_size for f in files) / 1e6, 1), "MB")
