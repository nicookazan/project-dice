"""Mediciones de los bocetos (no reemplazan escucharlos) y una hoja de espectrogramas para revisar a ojo.

Uso: py -3.13 tools/audio/bocetos/verificar.py   (después de musica.py y sonidos.py)
"""
import json

import numpy as np
from PIL import Image, ImageDraw
from scipy import signal

import musica as M
import sonidos as F
import synth as S

OUT = M.OUT


def db(v):
    return 20 * np.log10(max(v, 1e-9))


def bands(x):
    spec = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / S.SR)
    total = spec.sum()
    return [100 * spec[(f >= a) & (f < b)].sum() / total for a, b in ((0, 200), (200, 1000), (1000, 4000), (4000, 22050))]


def spectrogram(x, width=360, height=120):
    f, t, p = signal.spectrogram(x, S.SR, nperseg=2048 if len(x) > S.SR * 5 else 512,
                                 noverlap=256 if len(x) < S.SR * 5 else 1024)
    freqs = np.geomspace(60, 14000, height)[::-1]
    rows = np.stack([p[np.argmin(np.abs(f - q))] for q in freqs])
    level = 10 * np.log10(rows + 1e-12)
    level = np.clip((level - level.max() + 72) / 72, 0, 1)
    rgb = np.stack([np.clip(level * 2, 0, 1), np.clip(level * 2 - .7, 0, 1), np.clip(.35 * level + (level > .85) * .6, 0, 1)], -1)
    return Image.fromarray((rgb * 255).astype(np.uint8)).resize((width, height), Image.BILINEAR)


def sheet(items, columns, path, width=360, height=120):
    rows = (len(items) + columns - 1) // columns
    image = Image.new("RGB", (columns * (width + 6), rows * (height + 18)), (12, 12, 16))
    draw = ImageDraw.Draw(image)
    for k, (label, x) in enumerate(items):
        cx, cy = (k % columns) * (width + 6), (k // columns) * (height + 18)
        draw.text((cx + 3, cy + 3), label, fill=(220, 220, 220))
        image.paste(spectrogram(x, width, height), (cx, cy + 16))
    image.save(path)


def music_report():
    items = []
    print("tema  seg    rms    pico  costura  <200  -1k  -4k  >4k  ancho")
    for s in "B":
        for level in M.LEVELS:
            key = s + level["id"]
            x = np.load(OUT / "wav" / f"{key}.npy").astype(float)
            mono = x.mean(0)
            steps = np.abs(np.diff(mono))
            seam = abs(mono[0] - mono[-1]) / np.percentile(steps, 99)
            side = np.sqrt(np.mean((x[0] - x[1]) ** 2)) / np.sqrt(np.mean((x[0] + x[1]) ** 2))
            low, lowmid, mid, high = bands(mono)
            print(f"{key}   {x.shape[1] / S.SR:5.1f} {db(np.sqrt(np.mean(x ** 2))):6.1f} {db(np.abs(x).max()):6.1f}"
                  f"   {seam:5.2f}  {low:4.0f} {lowmid:4.0f} {mid:4.0f} {high:4.1f}  {side:.2f}")
            items.append((key, mono))
    sheet(items, 4, OUT / "espectro-musica.png")


def stems_report():
    print("\nnivel relativo de cada instrumento (dB rms, antes del máster)")
    for s in "AB":
        for lid in ("1", "4", "7"):
            level = next(l for l in M.LEVELS if l["id"] == lid)
            loop = M.arrange(M.SONGS[s], level)
            parts = {k: db(np.sqrt(np.mean((v * M.GAINS[s][k]) ** 2))) for k, v in loop.bus.items()}
            print(s + lid, "  ".join(f"{k}={v:.1f}" for k, v in parts.items()))


def harmony_report():
    print("\nnotas largas en tiempo fuerte que no son del acorde (revisar a oído)")
    for song in M.SONGS.values():
        found = []
        for bar in range(M.BARS):
            for at, length, note in M.parse(song["melody"][bar]):
                if at in (0.0, 2.0) and length >= 1:
                    pc, ivs = M.chord_at(song["chords"], bar, at)
                    if (note - pc) % 12 not in ivs:
                        found.append(f"c{bar + 1} pulso {at + 1:g}: intervalo {(note - pc) % 12} sobre {song['chords'][bar]}")
        print(song["id"], found or "ninguna")


def sound_report():
    meta = json.loads((OUT / "sonidos.json").read_text("utf-8"))
    items = []
    print("\nsonido                    ms    pico   oído  centro(Hz)  energía sobre 3 kHz")
    names = {"mix": ("S1", "Mezclar"), "throw": ("T3", "Tirar"), "land": ("M1", "Mesa")}
    for group in ([{"id": i, "name": n, "files": meta["elegidos"][k]} for k, (i, n) in names.items()],):
        for entry in group:
            x = S.read_wav(OUT / entry["files"][0])[0]
            power = np.abs(np.fft.rfft(x)) ** 2
            f = np.fft.rfftfreq(len(x), 1 / S.SR)
            print(f"{entry['id']} {entry['name']:18s} {1000 * len(x) / S.SR:5.0f} {db(np.abs(x).max()):6.1f}"
                  f" {db(F.heard(x)):6.1f} {np.sum(power * f) / power.sum():7.0f} {100 * power[f > 3000].sum() / power.sum():10.2f} %")
            items.append((entry["id"], x))
    sheet(items, 5, OUT / "espectro-sonidos.png", 270, 120)


if __name__ == "__main__":
    if (OUT / "wav").exists():  # los intermedios se borran después de convertir a MP3
        music_report()
        stems_report()
    harmony_report()
    sound_report()
