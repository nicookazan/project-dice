"""Bocetos de música, segunda ronda: dos arreglos más suaves del mismo tango (la melodía y los acordes de SONG_B).

B · «Orquesta del paño»  la que está en el juego.
C · «Trío de salón»      guitarra, contrabajo y bandoneón con sordina; la melodía entra de a frases y el piano o el
                         violín contestan. Más lenta, sin percusión fuerte.
D · «Bruma»              la melodía a la mitad de velocidad sobre cuerdas largas y un piano que arpegia; el ritmo de
                         tango queda apenas insinuado.

Cada opción tiene ocho versiones (niveles 1 a 7 y La Semilla) y suena unos 3,5 dB más bajo que B.
Uso: py -3.13 tools/audio/bocetos/musica_suave.py [C1 D7 ...]
"""
import json
import sys
from pathlib import Path

import numpy as np

import musica as M
import synth as S

OUT = M.OUT
BARS = M.BARS
SONG = M.SONG_B
TARGET_RMS_DB = -21.0  # B queda en -17,5

# ------------------------------------------------------------------ instrumentos con sordina


def guitar(m, dur, rng, vel=1.0):
    """Cuerda de nylon pulsada (Karplus-Strong afinada con precisión)."""
    f = S.hz(m)
    period = int(S.SR / f - 0.5)
    f_real = S.SR / (period + 0.5)
    n = S.samples(dur + 0.3)
    n_src = int(n * f / f_real) + 8
    excite = np.zeros(n_src)
    excite[:period] = S.filt(rng.uniform(-1, 1, period), "low", 2800)
    gain = 10 ** (-3 / (f_real * 1.5))
    a = np.zeros(period + 2)
    a[0], a[period], a[period + 1] = 1.0, -gain / 2, -gain / 2
    from scipy import signal
    string = signal.lfilter([1.0], a, excite)
    out = np.interp(np.arange(n) * f / f_real, np.arange(n_src), string)
    out = S.filt(S.peak(out, 210, 3, 1.0), "low", 4200)
    t = S.times(n)
    out *= np.exp(-np.maximum(0, t - dur) / 0.09) * np.minimum(1, t / 0.002)
    return out * vel * 1.4


def soft_bandoneon(m, dur, rng, bend=0.0):
    x = M.bandoneon(m, dur, rng, bend)
    t = S.times(len(x))
    return S.filt(x, "low", 3000, 2) * np.minimum(1, t / 0.07) * 0.9


def soft_violin(m, dur, rng, bend=0.0):
    x = M.violin(m, dur, rng, bend)
    return S.filt(x, "low", 3600, 2) * 0.85


def soft_piano(m, dur, rng, vel=1.0):
    return S.filt(M.piano(m, dur, rng, .45), "low", 3200, 2) * vel


def brush(rng):
    """Escobilla sobre el parche: un roce corto."""
    n = S.samples(0.12)
    t = S.times(n)
    return S.filt(rng.uniform(-1, 1, n), "band", (2200, 8500)) * np.minimum(1, t / 0.025) * np.exp(-t / 0.045)


def distant_step(rng):
    """Un golpe grave y mullido, como un paso en otro cuarto."""
    n = S.samples(0.3)
    t = S.times(n)
    return S.filt(S.sine(52 + 40 * np.exp(-t / .03), n) * np.exp(-t / .09), "low", 220)


# ------------------------------------------------------------------ niveles

C_LEVELS = [
    {"id": "1", "name": "Nivel 1", "place": "Día", "mood": "El mate está caliente", "bpm": 100, "shift": 0,
     "bass": "dos", "comp": "dos", "perc": None, "pad": 0.0, "bells": False, "answer": "piano", "lead": "bandoneon",
     "stac": .9, "wet": .14, "echo": 0.0, "lp": 6500, "wobble": 0.0, "bits": None,
     "what": "Guitarra, contrabajo y bandoneón con sordina: la melodía entra de a frases y el piano contesta."},
    {"id": "2", "name": "Nivel 2", "place": "Tarde", "mood": "Las miradas, no tanto", "bpm": 106, "shift": 0,
     "bass": "sincopa", "comp": "sincopa", "perc": "esc", "pad": 0.0, "bells": False, "answer": "violin",
     "lead": "bandoneon", "stac": .9, "wet": .14, "echo": 0.0, "lp": 6500, "wobble": 0.0, "bits": None,
     "what": "Entra la síncopa y las escobillas; contesta el violín."},
    {"id": "3", "name": "Nivel 3", "place": "Noche", "mood": "Afuera ya cerraron", "bpm": 90, "shift": -1,
     "bass": "habanera", "comp": "habanera", "perc": None, "pad": 0.0, "bells": False, "answer": "violin",
     "lead": "bandoneon", "stac": 1.0, "wet": .26, "echo": .25, "lp": 4800, "wobble": 0.0, "bits": None,
     "what": "Milonga lenta, más grave y con eco."},
    {"id": "4", "name": "Nivel 4", "place": "Cierre", "mood": "Taparon las ventanas", "bpm": 112, "shift": 0,
     "bass": "cuatro", "comp": "marcato", "perc": "esc", "pad": 0.0, "bells": False, "answer": "bandoneon",
     "lead": "bandoneon", "stac": .65, "wet": .08, "echo": 0.0, "lp": 6000, "wobble": 0.0, "bits": None,
     "what": "Pulso parejo y melodía cortada: apenas más tensa."},
    {"id": "5", "name": "Nivel 5", "place": "Espacio", "mood": "El barrio quedó lejos", "bpm": 94, "shift": 0,
     "bass": "larga", "comp": "arpegio", "perc": None, "pad": .8, "bells": False, "answer": "bell",
     "lead": "violin", "stac": 1.0, "wet": .38, "echo": .4, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Arpegios de guitarra y cuerdas largas: mucho aire."},
    {"id": "6", "name": "Nivel 6", "place": "Agujero negro", "mood": "No mires afuera", "bpm": 104, "shift": -3,
     "bass": "caida", "comp": "tres", "perc": "esc", "pad": .5, "bells": False, "answer": "violin",
     "lead": "bandoneon", "stac": .8, "wet": .2, "echo": .2, "lp": 5200, "wobble": .004, "bits": 10,
     "what": "Acento 3-3-2 y bajo que cae, con la cinta apenas deformada."},
    {"id": "7", "name": "Nivel 7", "place": "Cielo · Dios", "mood": "Ahora anotá sin bajar la mirada", "bpm": 100,
     "shift": 2, "bass": "dos", "comp": "dos", "perc": "esc", "pad": .9, "bells": True, "answer": "violin",
     "lead": "bandoneon", "stac": .9, "wet": .32, "echo": .12, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Sube un tono: cuerdas, campanitas y violín que acompaña."},
    {"id": "8", "name": "La Semilla", "place": "Jefe final", "mood": "El mismo tango, mal copiado", "bpm": 112,
     "shift": 1, "bass": "pulso", "comp": "datos", "perc": None, "pad": .35, "bells": False, "answer": "piano",
     "lead": "bandoneon", "stac": .55, "wet": .12, "echo": .2, "lp": None, "wobble": .002, "bits": 8,
     "what": "El tema se corta y tartamudea, bajito."},
]

D_LEVELS = [
    {"id": "1", "name": "Nivel 1", "place": "Día", "mood": "El mate está caliente", "bpm": 100, "shift": 0,
     "arp": "piano", "bass": "dos", "lead": "bandoneon", "pad": .5, "bells": False, "thud": False,
     "wet": .22, "echo": 0.0, "lp": 6000, "wobble": 0.0, "bits": None,
     "what": "La melodía a mitad de velocidad sobre cuerdas largas y un piano que arpegia."},
    {"id": "2", "name": "Nivel 2", "place": "Tarde", "mood": "Las miradas, no tanto", "bpm": 104, "shift": 0,
     "arp": "ambos", "bass": "dos", "lead": "violin", "pad": .4, "bells": False, "thud": False,
     "wet": .22, "echo": 0.0, "lp": 6000, "wobble": 0.0, "bits": None,
     "what": "Se suma la guitarra y el violín lleva la melodía."},
    {"id": "3", "name": "Nivel 3", "place": "Noche", "mood": "Afuera ya cerraron", "bpm": 88, "shift": -1,
     "arp": "piano", "bass": "largo", "lead": "violin", "pad": .5, "bells": False, "thud": False,
     "wet": .34, "echo": .3, "lp": 4600, "wobble": 0.0, "bits": None,
     "what": "Más lenta y oscura, con eco."},
    {"id": "4", "name": "Nivel 4", "place": "Cierre", "mood": "Taparon las ventanas", "bpm": 96, "shift": 0,
     "arp": "acordes", "bass": "pulso4", "lead": "bandoneon", "pad": .25, "bells": False, "thud": True,
     "wet": .12, "echo": 0.0, "lp": 5200, "wobble": 0.0, "bits": None,
     "what": "Pasos lejanos y acordes secos: más cerrada."},
    {"id": "5", "name": "Nivel 5", "place": "Espacio", "mood": "El barrio quedó lejos", "bpm": 90, "shift": 0,
     "arp": "guitar", "bass": "largo", "lead": "ambos", "pad": .8, "bells": True, "thud": False,
     "wet": .42, "echo": .45, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Casi sin ritmo: cuerdas, campanitas y mucho eco."},
    {"id": "6", "name": "Nivel 6", "place": "Agujero negro", "mood": "No mires afuera", "bpm": 100, "shift": -3,
     "arp": "piano", "bass": "sub", "lead": "violin", "pad": .6, "bells": False, "thud": False,
     "wet": .25, "echo": .2, "lp": 5000, "wobble": .005, "bits": 10,
     "what": "Grave y deformada, con un bajo largo que pesa."},
    {"id": "7", "name": "Nivel 7", "place": "Cielo · Dios", "mood": "Ahora anotá sin bajar la mirada", "bpm": 100,
     "shift": 2, "arp": "ambos", "bass": "dos", "lead": "ambos", "pad": .7, "bells": True, "thud": False,
     "wet": .34, "echo": .12, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Sube un tono: todas las voces y campanitas."},
    {"id": "8", "name": "La Semilla", "place": "Jefe final", "mood": "El mismo tango, mal copiado", "bpm": 108,
     "shift": 1, "arp": "datos", "bass": "pulso4", "lead": "bandoneon", "pad": .3, "bells": False, "thud": False,
     "wet": .14, "echo": .2, "lp": None, "wobble": .002, "bits": 8,
     "what": "El tema se corta y tartamudea, bajito."},
]

OPTIONS = {
    "B": {"name": "Orquesta del paño", "desc": "La que está en el juego.", "levels": M.LEVELS},
    "C": {"name": "Trío de salón", "desc": "Guitarra, contrabajo y bandoneón con sordina. La melodía entra de a frases y el piano o el violín contestan.", "levels": C_LEVELS},
    "D": {"name": "Bruma", "desc": "La misma melodía a mitad de velocidad sobre cuerdas largas y un piano que arpegia. El ritmo de tango apenas se insinúa.", "levels": D_LEVELS},
}

GAINS = {
    "C": {"melodia": .27, "respuesta": .53, "guitarra": .77, "bajo": .36, "escobilla": 1.85, "colchon": .052, "campanas": .12},
    "D": {"melodia": .22, "melodia2": .19, "arpegio": .22, "guitarra": .68, "bajo": .47, "paso": .50, "colchon": .13, "campanas": .20},
}
SEND = {"melodia": 1.2, "melodia2": 1.3, "respuesta": 1.1, "guitarra": .9, "arpegio": 1.0, "bajo": .25, "escobilla": .7,
        "colchon": 1.0, "campanas": 1.5, "paso": .5}
LEADS = ("melodia", "melodia2", "respuesta", "campanas")

# ------------------------------------------------------------------ opción C: trío de salón

FULL_BARS = {0, 1, 4, 5, 8, 9, 12, 13}   # compases en que la melodía suena entera


def lead_voice(kind, m, dur, rng, bend=0.0):
    if kind == "violin":
        return soft_violin(m, dur, rng, bend)
    return soft_bandoneon(m, dur, rng, bend)


def guitar_comp_events(style, bar):
    if style == "dos":
        return [(1, .45, .8), (3, .45, .8)]
    return M.comp_events(style, bar)


def arrange_c(level):
    spb = 60.0 / level["bpm"]
    loop = M.Loop(spb, ("suave", "C", level["id"]))
    rng = S.rng_for("arreglo", "C", level["id"])
    shift = level["shift"]
    chords = SONG["chords"]
    broken = level["id"] == "8"
    for bar in range(BARS):
        base = bar * 4
        events = M.parse(SONG["melody"][bar])
        if bar in FULL_BARS:
            for at, length, note in events:
                m = note + shift
                dur = length * spb * (level["stac"] if length <= 1 else .96)
                accent = 1.0 if at in (0.0, 2.0) else .85
                if broken:
                    roll = rng.random()
                    if roll < .2:
                        continue
                    if roll < .45:
                        for k in range(max(2, int(length / .25))):
                            loop.put("melodia", soft_bandoneon(m + (12 if k % 3 == 2 else 0), spb * .13, rng), base + at + k * .25, accent * .8, rng.uniform(-.5, .5))
                        continue
                loop.put("melodia", lead_voice(level["lead"], m, dur, rng, 1.0 if length >= 1.5 and at == 0 else 0.0), base + at, accent, -.15, .004)
        else:  # contestan solo con las notas largas
            longest = sorted([e for e in events if e[1] >= 1.0], key=lambda e: -e[1])[:2]
            for at, length, note in sorted(longest):
                m = note + shift
                if level["answer"] == "piano":
                    loop.put("respuesta", soft_piano(m, length * spb, rng, .9), base + at, .8, .25, .004)
                elif level["answer"] == "violin":
                    loop.put("respuesta", soft_violin(m, length * spb * .95, rng), base + at, .8, .3, .004)
                elif level["answer"] == "bell":
                    loop.put("campanas", M.bell(m, 1.0, rng), base + at, 1.0, .4)
                else:
                    loop.put("respuesta", soft_bandoneon(m, length * spb * .8, rng), base + at, .8, -.3)
        # guitarra
        if level["comp"] in ("arpegio", "datos"):
            step = .25 if level["comp"] == "datos" else .5
            for k in range(int(4 / step)):
                if level["comp"] == "datos" and rng.random() < .3:
                    continue
                ch = M.chord_at(chords, bar, k * step)
                notes = M.voicing(ch, 52)
                notes = notes + [notes[0] + 12]
                order = notes + notes[-2:0:-1]
                m = order[k % len(order)] + shift
                if level["comp"] == "datos":
                    m = notes[int(rng.integers(len(notes)))] + shift + 12 * int(rng.integers(2))
                loop.put("guitarra", guitar(m, spb * .5, rng, .9 if k % 2 == 0 else .65), base + k * step, 1.0, -.3 + .1 * (k % 3))
        else:
            for at, length, accent in guitar_comp_events(level["comp"], bar):
                notes = [m + shift for m in M.voicing(M.chord_at(chords, bar, at), 52)]
                for k, m in enumerate(notes):
                    loop.put("guitarra", guitar(m, length * spb, rng, .75 * accent), base + at + k * .02, 1.0, -.3)
        # bajo con las cuerdas pulsadas
        for at, length, note, force, slide in M.bass_events(level["bass"], bar, chords):
            m = note + shift
            m = m - 12 if m > 52 else m + 12 if m < 33 else m
            loop.put("bajo", M.contrabass(m, length * spb, rng, 0.0), base + at, force * .9, 0.0, .004)
        # escobillas
        if level["perc"] == "esc":
            for at in (1, 3):
                loop.put("escobilla", brush(rng), base + at, .6 if at == 1 else .45, .4, .003)
        if level["pad"]:
            parts = len(chords[bar].split("|"))
            for p in range(parts):
                for k, m in enumerate(M.voicing(M.chord_at(chords, bar, p * 2), 55)):
                    loop.put("colchon", M.strings_pad(m + shift, 4 / parts * spb, rng), base + p * 2, level["pad"], (k - 1) * .6)
        if level["bells"] and bar % 2 == 0:
            for k, m in enumerate(M.voicing(M.chord_at(chords, bar, 0), 69)):
                loop.put("campanas", M.bell(m + shift, 1.0, rng), base + k * .15, .7, (k - 1) * .7)
    return loop


# ------------------------------------------------------------------ opción D: bruma

def source_bar(out_bar):
    return out_bar // 2 if out_bar < 8 else 8 + (out_bar - 8) // 2


def arrange_d(level):
    spb = 60.0 / level["bpm"]
    loop = M.Loop(spb, ("suave", "D", level["id"]))
    rng = S.rng_for("arreglo", "D", level["id"])
    shift = level["shift"]
    chords = SONG["chords"]
    broken = level["id"] == "8"
    # melodía a mitad de velocidad: cada compás de origen ocupa dos
    for src in (0, 1, 2, 3, 8, 9, 10, 11):
        start = (2 * src if src < 8 else 8 + 2 * (src - 8)) * 4
        for at, length, note in M.parse(SONG["melody"][src]):
            m = note + shift
            beat, dur = start + at * 2, length * 2 * spb
            if broken:
                roll = rng.random()
                if roll < .22:
                    continue
                if roll < .45:
                    for k in range(max(2, int(length * 2 / .5))):
                        loop.put("melodia", soft_bandoneon(m, spb * .2, rng), beat + k * .5, .7, rng.uniform(-.5, .5))
                    continue
            accent = 1.0 if at in (0.0, 2.0) else .88
            kinds = ("bandoneon", "violin") if level["lead"] == "ambos" else (level["lead"],)
            for j, kind in enumerate(kinds):
                x = lead_voice(kind, m + (12 if j and kind == "violin" and level["lead"] == "ambos" and False else 0), dur * .97, rng, 1.0 if at == 0 and length >= 1.5 else 0.0)
                loop.put("melodia" if j == 0 else "melodia2", x, beat, accent * (1.0 if j == 0 else .75), -.2 if j == 0 else .3, .004)
            if level["bells"] and at in (0.0, 2.0) and length >= 1:
                loop.put("campanas", M.bell(m, 1.0, rng), beat, .8, .5)
    for bar in range(BARS):
        base = bar * 4
        src = source_bar(bar)
        ch = M.chord_at(chords, src, 0 if bar % 2 == 0 else 2)
        notes = [m + shift for m in M.voicing(ch, 55)]
        top = notes + [notes[0] + 12]
        # arpegio lento
        if level["arp"] in ("piano", "ambos"):
            for k in range(8):
                m = top[[0, 1, 2, 3, 2, 1, 2, 3][k]] + 12
                loop.put("arpegio", soft_piano(m, spb * .9, rng, .9 if k % 4 == 0 else .6), base + k * .5, 1.0, .25, .004)
        elif level["arp"] == "guitar":
            for k in range(8):
                loop.put("guitarra", guitar(top[[0, 1, 2, 3, 2, 1, 2, 3][k]] + 12, spb * .9, rng, .8 if k % 4 == 0 else .55), base + k * .5, 1.0, -.3)
        elif level["arp"] == "acordes":
            for at in (0, 2):
                for k, m in enumerate(notes):
                    loop.put("arpegio", soft_piano(m + 12, spb * 1.4, rng, .8), base + at + k * .01, 1.0, .2)
        elif level["arp"] == "datos":
            for k in range(16):
                if rng.random() < .35:
                    continue
                m = top[int(rng.integers(len(top)))] + 12 * int(rng.integers(2))
                loop.put("guitarra", guitar(m, spb * .25, rng, .6), base + k * .25, 1.0, rng.uniform(-.7, .7))
        if level["arp"] == "ambos":
            for k in range(0, 8, 2):
                loop.put("guitarra", guitar(top[[0, 2, 1, 3][k // 2]], spb * 1.8, rng, .7), base + k * .5, 1.0, -.35)
        # bajo
        root = M.bass_note(ch) + shift
        root = root - 12 if root > 52 else root + 12 if root < 33 else root
        if level["bass"] == "dos":
            loop.put("bajo", M.contrabass(root, spb * 1.8, rng), base, .8, 0.0, .004)
            loop.put("bajo", M.contrabass(root + 7 if root + 7 <= 52 else root - 5, spb * 1.6, rng), base + 2, .55, 0.0, .004)
        elif level["bass"] == "largo":
            loop.put("bajo", M.contrabass(root, spb * 3.6, rng), base, .8, 0.0, .004)
        elif level["bass"] == "pulso4":
            for k in range(4):
                loop.put("bajo", M.contrabass(root, spb * .8, rng), base + k, .75 if k % 2 == 0 else .5, 0.0, .004)
        else:  # sub: una nota grave y larga por compás, una octava más abajo
            loop.put("bajo", M.contrabass(root - 12 if root - 12 >= 28 else root, spb * 3.8, rng), base, .9, 0.0)
        if level["thud"]:
            for at in (0, 2):
                loop.put("paso", distant_step(rng), base + at, .9 if at == 0 else .6, -.2, .004)
        if level["pad"]:
            for k, m in enumerate(M.voicing(ch, 55)):
                loop.put("colchon", M.strings_pad(m + shift, 4 * spb, rng), base, level["pad"], (k - 1) * .6)
    return loop


# ------------------------------------------------------------------ máster

def master(option, level):
    loop = (arrange_c if option == "C" else arrange_d)(level)
    n = loop.n
    gains = GAINS[option]
    dry = np.zeros((2, n))
    send = np.zeros((2, n))
    for name, data in loop.bus.items():
        x = data * gains[name]
        if level["echo"] and name in LEADS:
            d = int(round(loop.spb * .75 * S.SR))
            e1 = M.periodic(lambda v: S.filt(v, "low", 2600), x)
            x = x + level["echo"] * np.roll(e1[::-1], d, axis=1) + level["echo"] ** 2 * np.roll(e1, 2 * d, axis=1)
        dry += x
        send += x * SEND[name]
    big = level["wet"] > .2
    mix = dry + level["wet"] * 1.6 * M.circular_reverb(send, (option, level["id"]), .5 if big else .2, 5200)
    mix = M.periodic(lambda v: S.filt(v, "high", 34), mix)
    if level["lp"]:
        mix = M.periodic(lambda v: S.filt(v, "low", level["lp"], 2), mix)
    if level["wobble"]:
        idx = np.arange(n)
        pos = idx + level["wobble"] * S.SR * np.sin(2 * np.pi * 7 * idx / n)
        mix = np.stack([np.interp(pos, idx, mix[ch], period=n) for ch in range(2)])
    mix *= 10 ** (TARGET_RMS_DB / 20) / np.sqrt(np.mean(mix ** 2))
    if level["bits"]:
        rough = S.crush(mix, level["bits"], 11025 if level["id"] == "8" else 16000)
        mix = mix * .55 + rough * .45
    if level["id"] == "8":  # saltos de cinta: repite pedacitos del propio tema, bajito
        r = S.rng_for("saltos", option)
        slice_len = int(round(loop.spb * .25 * S.SR))
        for bar in (1, 3, 6, 9, 11, 13, 15):
            start = int(round((bar * 4 + float(r.integers(1, 4))) * loop.spb * S.SR))
            piece = mix[:, start:start + slice_len].copy()
            fade = np.minimum(1, np.minimum(np.arange(piece.shape[1]), piece.shape[1] - np.arange(piece.shape[1])) / 90)
            for k in range(1, 3):
                a = start + k * slice_len
                if a + piece.shape[1] <= n:
                    mix[:, a:a + piece.shape[1]] = piece * fade
    grain = S.crush(mix, 11, 22050)  # acabado de 16 bits, igual que B
    mix = mix * .72 + M.periodic(lambda v: S.filt(v, "low", 10500, 4), grain) * .28
    mix = M.periodic(lambda v: S.peak(S.filt(v, "low", 13500, 2), 4200, 3.0, 0.6), mix)
    knee = 0.62
    over = np.abs(mix) > knee
    mix[over] = np.sign(mix[over]) * (knee + (0.89 - knee) * np.tanh((np.abs(mix[over]) - knee) / (0.89 - knee)))
    return mix, n


def render(option, level_id):
    level = next(l for l in OPTIONS[option]["levels"] if l["id"] == level_id)
    mix, n = master(option, level)
    pad = S.samples(0.4)  # relleno periódico: el reproductor repite exactamente n muestras sin costura
    padded = np.concatenate([mix[:, -pad:], mix, mix[:, :pad * 2]], axis=1)
    folder = OUT / "wav"
    folder.mkdir(parents=True, exist_ok=True)
    S.write_wav(folder / f"{option}{level_id}.wav", padded)
    np.save(folder / f"{option}{level_id}.npy", mix.astype(np.float32))
    return n / S.SR


def main():
    wanted = sys.argv[1:] or [o + l["id"] for o in "CD" for l in OPTIONS[o]["levels"]]
    OUT.mkdir(parents=True, exist_ok=True)
    meta_path = OUT / "musica.json"
    meta = json.loads(meta_path.read_text("utf-8")) if meta_path.exists() else {}
    loops = {k: v for k, v in meta.get("loops", {}).items() if k[0] == "B"}
    for key in wanted:
        loops[key] = round(render(key[0], key[1:]), 6)
        print(key, f"{loops[key]:.2f} s", flush=True)
    meta["loops"] = loops
    meta["lead_in"] = 0.4
    meta["opciones"] = {o: {"name": v["name"], "desc": v["desc"],
                            "levels": [{k: l[k] for k in ("id", "name", "place", "mood", "bpm", "what")} for l in v["levels"]]}
                        for o, v in OPTIONS.items()}
    meta.pop("songs", None)
    meta.pop("levels", None)
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=1), "utf-8")


if __name__ == "__main__":
    main()
