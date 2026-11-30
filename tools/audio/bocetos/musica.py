"""Bocetos de música: dos tangos originales, cada uno en ocho versiones (niveles 1 a 7 y La Semilla).

A · «Tango del paño»   consola de 8 bits (pulsos, triángulo escalonado y ruido).
B · «Orquesta del vaso» orquesta típica sintetizada con acabado de 16 bits (bandoneón, violín, piano, contrabajo).

Cada versión es un bucle de 16 compases sin costura: las colas de reverberación y eco dan la vuelta al inicio.
Uso: py -3.13 tools/audio/bocetos/musica.py [A1 B7 ...]
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import signal

import synth as S

OUT = Path(__file__).resolve().parents[3] / "test-results" / "bocetos-audio"
BARS = 16

# ------------------------------------------------------------------ composiciones (originales)
# Cada compás: "NOTA:pulsos" ('-' es silencio). Los acordes con "|" cambian a mitad de compás.

SONG_A = {
    "id": "A", "name": "Tango del paño", "key": "re menor",
    "chords": ["Dm", "A7", "Gm", "A7", "Bb", "Gm|E7", "A7", "Dm|A7",
               "F", "C7", "C7", "F", "Gm", "Dm", "E7", "A7"],
    "melody": [
        "-:.5 A4:.5 D5:.5 F5:.5 E5:.75 D5:.25 C#5:.5 D5:.5",
        "A4:1 -:.5 A4:.25 Bb4:.25 A4:.5 G#4:.5 A4:1",
        "-:.5 Bb4:.5 D5:.5 G5:.5 F5:.75 E5:.25 D5:.5 Bb4:.5",
        "C#5:1.5 E5:.5 A4:1 -:1",
        "F5:1 D5:.5 F5:.5 Bb5:1.5 A5:.5",
        "G5:.75 F5:.25 D5:.5 Bb4:.5 G#4:.5 B4:.5 E5:1",
        "A4:.5 C#5:.5 E5:.5 G5:.5 F5:.5 E5:.5 D5:.5 C#5:.5",
        "D5:1 -:1 C#5:.5 -:.5 D5:.5 -:.5",
        "C5:1.5 F5:.5 A5:2",
        "G5:.5 F#5:.5 G5:.5 Bb5:.5 E5:2",
        "C5:1.5 E5:.5 G5:2",
        "F5:.5 E5:.5 F5:.5 A5:.5 C5:1 -:1",
        "D5:.5 G5:.5 Bb5:1.5 A5:.5 G5:1",
        "A5:.5 F5:.5 D5:1.5 E5:.5 F5:1",
        "E5:.75 F5:.25 E5:.5 D5:.5 G#4:.5 B4:.5 D5:.5 F5:.5",
        "E5:1.5 C#5:.5 A4:.5 -:.5 A4:.25 B4:.25 C#5:.5",
    ],
}

SONG_B = {
    "id": "B", "name": "Orquesta del paño", "key": "la menor",
    "chords": ["Am", "E7", "E7", "Am", "Dm", "Am", "B7", "E7",
               "Dm", "G7", "C", "F", "Bm7b5", "E7", "Am", "E7"],
    "melody": [
        "E5:.5 E5:.5 -:.5 E5:.5 F5:.5 E5:.5 D#5:.5 E5:.5",
        "B4:1.5 G#4:.5 E4:1 -:1",
        "D5:.5 D5:.5 -:.5 D5:.5 E5:.5 D5:.5 C#5:.5 D5:.5",
        "C5:1.5 A4:.5 E4:1 -:.5 A4:.25 B4:.25",
        "C5:.5 D5:.5 F5:.5 A5:1.5 G5:.5 F5:.5",
        "E5:1.5 C5:.5 A4:1 B4:.5 C5:.5",
        "D#5:.5 F#5:.5 A5:.5 B5:1 A5:.5 F#5:.5 D#5:.5",
        "E5:2 -:.5 G#4:.5 B4:.5 D5:.5",
        "F5:2.5 E5:.5 D5:1",
        "B4:.5 D5:.5 G5:2 F5:1",
        "E5:2.5 D5:.5 C5:1",
        "A4:.5 C5:.5 F5:2 E5:1",
        "D5:1.5 F5:.5 A5:1.5 F5:.5",
        "G#5:1.5 F5:.5 E5:1 D5:.5 B4:.5",
        "C5:.5 E5:.5 A5:1.5 E5:.5 C5:.5 A4:.5",
        "B4:1 G#4:.5 E4:.5 E5:.5 -:.5 G#4:.5 B4:.5",
    ],
}

SONGS = {"A": SONG_A, "B": SONG_B}

# ------------------------------------------------------------------ cómo cambia al avanzar

LEVELS = [
    {"id": "1", "name": "Nivel 1", "place": "Día", "mood": "El mate está caliente",
     "bpm": 108, "shift": 0, "comp": "marcato", "bass": "dos", "perc": None, "counter": None, "pad": 0.0,
     "bells": False, "stac": 0.9, "wet": 0.10, "echo": 0.0, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Lo mínimo: melodía, bajo en dos y acordes suaves."},
    {"id": "2", "name": "Nivel 2", "place": "Tarde", "mood": "Las miradas, no tanto",
     "bpm": 114, "shift": 0, "comp": "sincopa", "bass": "sincopa", "perc": "remate", "counter": "B", "pad": 0.0,
     "bells": False, "stac": 0.9, "wet": 0.11, "echo": 0.0, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Entra la síncopa, una segunda voz en la parte B y remates de percusión."},
    {"id": "3", "name": "Nivel 3", "place": "Noche", "mood": "Afuera ya cerraron",
     "bpm": 98, "shift": -1, "comp": "habanera", "bass": "habanera", "perc": "suave", "counter": "todo", "pad": 0.0,
     "bells": False, "stac": 1.0, "wet": 0.24, "echo": 0.28, "lp": 5200, "wobble": 0.0, "bits": None,
     "what": "Se vuelve milonga lenta: más grave, más oscura y con eco."},
    {"id": "4", "name": "Nivel 4", "place": "Cierre", "mood": "Taparon las ventanas",
     "bpm": 124, "shift": 0, "comp": "marcato", "bass": "yumba", "perc": "marcha", "counter": None, "pad": 0.0,
     "bells": False, "stac": 0.62, "wet": 0.05, "echo": 0.0, "lp": 7500, "wobble": 0.0, "bits": None,
     "what": "Marcato pesado, melodía cortada y golpes secos. Sala cerrada."},
    {"id": "5", "name": "Nivel 5", "place": "Espacio", "mood": "El barrio quedó lejos",
     "bpm": 104, "shift": 0, "comp": "arpegio", "bass": "larga", "perc": "aire", "counter": "B", "pad": 0.7,
     "bells": False, "stac": 1.0, "wet": 0.36, "echo": 0.42, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Arpegios, notas largas y mucho espacio alrededor."},
    {"id": "6", "name": "Nivel 6", "place": "Agujero negro", "mood": "No mires afuera",
     "bpm": 128, "shift": -3, "comp": "tres", "bass": "caida", "perc": "tres", "counter": "B", "pad": 0.35,
     "bells": False, "stac": 0.75, "wet": 0.16, "echo": 0.18, "lp": 6500, "wobble": 0.0055, "bits": 9,
     "what": "Acento 3-3-2, bajo que cae por semitonos y la cinta que se deforma."},
    {"id": "7", "name": "Nivel 7", "place": "Cielo · Dios", "mood": "Ahora anotá sin bajar la mirada",
     "bpm": 120, "shift": 2, "comp": "marcato", "bass": "cuatro", "perc": "grande", "counter": "todo", "pad": 0.8,
     "bells": True, "stac": 0.85, "wet": 0.30, "echo": 0.15, "lp": None, "wobble": 0.0, "bits": None,
     "what": "Sube un tono: toda la orquesta, coro, campanas y melodía doblada."},
    {"id": "8", "name": "La Semilla", "place": "Jefe final", "mood": "El mismo tango, mal copiado",
     "bpm": 136, "shift": 1, "comp": "datos", "bass": "pulso", "perc": "falla", "counter": None, "pad": 0.45,
     "bells": False, "stac": 0.5, "wet": 0.10, "echo": 0.22, "lp": None, "wobble": 0.0025, "bits": 7,
     "what": "El tema tartamudea y se corta; bajo a pulso fijo y sonido digital roto."},
]

QUALITIES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m6": [0, 3, 7, 9], "m7b5": [0, 3, 6, 10]}


def chord(symbol):
    root = symbol[0]
    rest = symbol[1:]
    if rest[:1] in ("#", "b"):
        root += rest[0]
        rest = rest[1:]
    pc = S.midi(root + "0") % 12
    return pc, QUALITIES[rest]


def chord_at(chords, bar, beat):
    parts = chords[bar % BARS].split("|")
    return chord(parts[1] if len(parts) > 1 and beat >= 2 else parts[0])


def in_range(pc, low):
    return low + (pc - low) % 12


def voicing(ch, low=57):
    pc, ivs = ch
    tones = ivs[1:] if len(ivs) > 3 else ivs
    return sorted(in_range((pc + i) % 12, low) for i in tones)


def bass_note(ch, interval=0):
    return in_range(ch[0], 38) + interval


def parse(bar_text):
    events, at = [], 0.0
    for token in bar_text.split():
        name, length = token.split(":")
        length = float(length)
        if name != "-":
            events.append((at, length, S.midi(name)))
        at += length
    assert abs(at - 4.0) < 1e-6, "compás que no suma 4: " + bar_text
    return events


# ------------------------------------------------------------------ instrumentos

def vib(f, n, rate, cents, delay):
    t = S.times(n)
    amount = np.clip((t - delay) / 0.12, 0, 1)
    return f * 2 ** (cents * amount * np.sin(2 * np.pi * rate * t) / 1200)


# 8 bits
def chip_lead(m, dur, rng, duty=0.25, bend=0.0):
    n = S.samples(dur + 0.03)
    f = vib(S.hz(m), n, 6.0, 14, 0.18)
    if bend:
        f = f * 2 ** (-bend / 12 * np.exp(-S.times(n) / 0.035))
    x = S.pulse(f, n, duty) * 0.62 + S.pulse(f * 1.0055, n, 0.5) * 0.30
    return np.round(x * S.envelope(n, 0.006, 0.18, 0.68, 0.025) * 15) / 15


def chip_counter(m, dur, rng):
    n = S.samples(dur + 0.04)
    x = S.pulse(vib(S.hz(m), n, 5.2, 10, 0.25), n, 0.125)
    return np.round(x * S.envelope(n, 0.03, 0.3, 0.7, 0.05) * 15) / 15


def chip_chord(notes, dur, rng):
    """Acorde hecho con una sola voz que salta de nota 50 veces por segundo."""
    n = S.samples(dur)
    step = S.samples(0.02)
    f = np.array([S.hz(m) for m in notes])[(np.arange(n) // step) % len(notes)]
    return np.round(S.pulse(f, n, 0.25) * S.envelope(n, 0.002, 0.09, 0.45, 0.02) * 15) / 15


def chip_pluck(m, dur, rng):
    n = S.samples(dur)
    return S.pulse(S.hz(m), n, 0.125) * S.envelope(n, 0.002, 0.07, 0.2, 0.02)


def chip_bass(m, dur, rng, slide=0.0):
    n = S.samples(dur)
    f = np.full(n, S.hz(m))
    if slide:
        f = f * 2 ** (-slide / 12 * np.exp(-S.times(n) / 0.05))
    return S.triangle_steps(f, n) * S.envelope(n, 0.003, 0.35, 0.75, 0.02)


def chip_pad(m, dur, rng):
    n = S.samples(dur + 0.2)
    x = S.pulse(S.hz(m) * 0.997, n, 0.5) + S.pulse(S.hz(m) * 1.003, n, 0.5)
    return S.filt(x * 0.5, "low", 1700) * S.envelope(n, 0.25, 1.0, 0.8, 0.3)


def chip_bell(m, dur, rng):
    n = S.samples(0.9)
    x = S.pulse(S.hz(m + 12), n, 0.5) * 0.6 + S.sine(S.hz(m + 24), n) * 0.4
    return np.round(x * np.exp(-S.times(n) / 0.16) * 15) / 15


def chip_drum(kind, rng):
    if kind == "bombo":
        n = S.samples(0.13)
        f = 45 + 150 * np.exp(-S.times(n) / 0.025)
        return S.triangle_steps(f, n) * np.exp(-S.times(n) / 0.05)
    length, rate, decay = {"caja": (0.11, 9000, 0.028), "plato": (0.05, 22000, 0.012),
                           "chicharra": (0.13, 6000, 0.09), "golpe": (0.04, 3000, 0.01)}[kind]
    n = S.samples(length)
    x = S.held_noise(n, rate, rng) * np.exp(-S.times(n) / decay)
    if kind == "chicharra":
        x *= (S.pulse(70, n, 0.4) > 0) * 1.0
    return x


# orquesta
def bandoneon(m, dur, rng, bend=0.0):
    n = S.samples(dur + 0.05)
    f = vib(S.hz(m), n, 5.0, 7, 0.28)
    if bend:
        f = f * 2 ** (-bend / 12 * np.exp(-S.times(n) / 0.045))
    x = (S.saw(f * 1.0018, n, rng.random()) * 0.45 + S.saw(f * 0.9982, n, rng.random()) * 0.45
         + S.pulse(f * 2.001, n, 0.36, rng.random()) * 0.26)
    x = S.peak(S.peak(x, 620, 6, 1.1), 1650, 4, 1.4)
    x = S.filt(S.filt(x, "low", 6200), "high", 170)
    x = S.peak(x, 3400, 4, 0.9)
    t = S.times(n)
    bellows = 1 + 0.14 * np.sin(np.pi * np.clip(t / max(dur, 0.1), 0, 1))
    air = S.noise_burst(n, rng, 0.03, low=3000, high=700) * 0.16
    return (x * bellows * S.envelope(n, 0.022, 0.12, 0.82, 0.045) + air) * 0.8


def violin(m, dur, rng, bend=0.0, from_m=None):
    n = S.samples(dur + 0.09)
    t = S.times(n)
    f = vib(S.hz(m), n, 5.7, 24, 0.14)
    if from_m is not None:
        f = f * (S.hz(from_m) / S.hz(m)) ** np.exp(-t / 0.03)
    if bend:
        f = f * 2 ** (-bend / 12 * np.exp(-t / 0.05))
    x = S.saw(f, n, rng.random()) * 0.6 + S.saw(f * 1.0027, n, rng.random()) * 0.35
    x = S.peak(S.peak(S.peak(x, 300, 5, 2), 950, 3, 1.5), 2900, 5, 1.8)
    x = S.filt(S.filt(x, "low", 7200), "high", 220)
    bow = S.filt(rng.uniform(-1, 1, n), "band", (1500, 5000)) * 0.035
    return (x + bow) * S.envelope(n, 0.075, 0.4, 0.85, 0.09) * 0.75


def piano(m, dur, rng, bright=1.0):
    n = S.samples(dur + 0.14)
    t = S.times(n)
    f = S.hz(m)
    out = np.zeros(n)
    for k in range(1, 12):
        fk = k * f * np.sqrt(1 + 0.00045 * k * k)
        if fk > 9000:
            break
        amp = bright ** (k - 1) / k ** 1.25
        decay = 1.1 * (220 / f) ** 0.35 / (1 + 0.45 * (k - 1))
        out += amp * np.exp(-t / decay) * (np.sin(2 * np.pi * fk * t + rng.random() * 6.28)
                                           + 0.5 * np.sin(2 * np.pi * fk * 1.0016 * t + rng.random() * 6.28))
    hammer = S.noise_burst(n, rng, 0.004, low=3500, high=400) * 0.35
    out = out * 0.55 + hammer
    out[:90] *= np.linspace(0, 1, 90)
    r = S.samples(0.12)
    out[-r:] *= np.linspace(1, 0, r) ** 2
    return out


def contrabass(m, dur, rng, slide=0.0):
    """Cuerda pulsada (Karplus-Strong) con el cuerpo del instrumento reforzado."""
    n = S.samples(dur + 0.08)
    f = S.hz(m)
    period = int(round(S.SR / f - 0.5))
    excite = np.zeros(n)
    excite[:period] = S.filt(rng.uniform(-1, 1, period), "low", 1100)
    gain = 10 ** (-3 / (f * 1.6))
    a = np.zeros(period + 2)
    a[0], a[period], a[period + 1] = 1.0, -gain / 2, -gain / 2
    string = signal.lfilter([1.0], a, excite)
    t = S.times(n)
    fs = np.full(n, f)
    if slide:
        fs = f * 2 ** (-slide / 12 * np.exp(-t / 0.05))
    body = S.sine(fs, n) * np.exp(-t / 0.45) * 0.7 + S.sine(fs * 2, n) * np.exp(-t / 0.2) * 0.25
    out = S.filt(string, "low", 2200) * 1.1 + body
    out[:60] *= np.linspace(0, 1, 60)
    r = S.samples(0.07)
    out[-r:] *= np.linspace(1, 0, r)
    return out * 0.85


def strings_pad(m, dur, rng):
    n = S.samples(dur + 0.35)
    f = S.hz(m)
    x = sum(S.saw(vib(f * d, n, 4.6 + k * 0.4, 12, 0.0), n, rng.random())
            for k, d in enumerate((0.996, 1.0, 1.005))) / 3
    x = S.peak(S.peak(x, 780, 8, 2.5), 1180, 6, 3)
    return S.filt(x, "low", 2600) * S.envelope(n, 0.3, 1.0, 0.85, 0.4)


def bell(m, dur, rng):
    n = S.samples(1.8)
    t = S.times(n)
    f = S.hz(m + 12)
    mod = np.sin(2 * np.pi * f * 3.5 * t) * 2.2 * np.exp(-t / 0.35)
    return np.sin(2 * np.pi * f * t + mod) * np.exp(-t / 0.55) * np.minimum(1, t / 0.002)


def orch_drum(kind, rng):
    if kind == "bombo":
        n = S.samples(0.35)
        t = S.times(n)
        return (S.sine(48 + 70 * np.exp(-t / 0.03), n) * np.exp(-t / 0.11)
                + S.noise_burst(n, rng, 0.008, low=900) * 0.5)
    if kind == "caja":
        n = S.samples(0.12)
        return (S.modal(n, [(430, 0.025, 0.8), (910, 0.018, 0.6), (1850, 0.008, 0.35)], rng, 0.04)
                + S.noise_burst(n, rng, 0.006, high=1500) * 0.5)
    if kind == "golpe":
        n = S.samples(0.09)
        return S.modal(n, [(760, 0.016, 1.0), (1330, 0.01, 0.5)], rng, 0.03)
    if kind == "plato":
        n = S.samples(0.09)
        return S.noise_burst(n, rng, 0.018, high=6500) * 0.6
    n = S.samples(0.16)
    t = S.times(n)
    x = S.filt(rng.uniform(-1, 1, n), "band", (2300, 6200))
    x *= 0.15 + 0.85 * (np.sin(2 * np.pi * 82 * t) > 0.2)
    return x * np.minimum(1, t / 0.012) * np.exp(-np.maximum(0, t - 0.09) / 0.02)


# ------------------------------------------------------------------ mezcla en bucle

class Loop:
    def __init__(self, seconds_per_beat, key):
        self.spb = seconds_per_beat
        self.n = int(round(BARS * 4 * seconds_per_beat * S.SR))
        self.bus = {}
        self.rng = S.rng_for(*key)

    def put(self, bus, x, beat, gain=1.0, pan=0.0, jitter=0.0):
        if bus not in self.bus:
            self.bus[bus] = np.zeros((2, self.n))
        start = int(round((beat * self.spb + self.rng.normal(0, jitter)) * S.SR))
        idx = (start + np.arange(len(x))) % self.n
        angle = (pan + 1) * np.pi / 4
        self.bus[bus][0, idx] += x * gain * np.cos(angle) * 1.414
        self.bus[bus][1, idx] += x * gain * np.sin(angle) * 1.414


def periodic(fn, x):
    """Aplica un filtro como si el bucle ya viniera sonando."""
    return fn(np.concatenate([x, x], axis=-1))[..., x.shape[-1]:]


def circular_reverb(x, key, decay, low):
    n = x.shape[-1]
    wet = np.zeros_like(x)
    for ch in range(2):
        ir = S.impulse(min(decay * 4, 2.4), decay, S.rng_for("rev", key, ch), low=low, high=250, predelay=0.018)
        wet[ch] = np.fft.irfft(np.fft.rfft(x[ch]) * np.fft.rfft(ir, n), n)
    return wet


# ------------------------------------------------------------------ arreglo

def comp_events(style, bar):
    """[(pulso, largo, acento)] del acompañamiento."""
    if style == "marcato":
        return [(0, .38, 1.0), (1, .3, .6), (2, .38, .85), (3, .3, .6)]
    if style == "sincopa":
        if bar % 4 == 3:
            return [(0, .38, 1.0), (1, .3, .65), (2, .38, .9), (3, .3, .65)]
        return [(0, .3, .6), (.5, .85, 1.0), (1.5, .3, .55), (2, .35, .8), (3, .35, .65)]
    if style == "habanera":
        return [(.5, .3, .6), (1.5, .3, .75), (2.5, .3, .6), (3.5, .3, .75)]
    if style == "tres":
        return [(0, .5, 1.0), (1.5, .5, .95), (3, .4, .85), (1, .15, .35), (2.5, .15, .35)]
    return []


def bass_events(style, bar, chords):
    """[(pulso, largo, nota, fuerza, arrastre en semitonos)]."""
    now = chord_at(chords, bar, 0)
    half = chord_at(chords, bar, 2)
    nxt = chord_at(chords, bar + 1, 0)
    third, fifth = now[1][1], now[1][2]
    approach = bass_note(nxt) - 1
    if style == "dos":
        return [(0, 1.4, bass_note(now), 1.0, 0), (2, 1.4, bass_note(half, half[1][2] - 12) if half == now else bass_note(half), .85, 0)]
    if style == "cuatro":
        return [(0, .75, bass_note(now), 1.0, 0), (1, .6, bass_note(now, third), .75, 0),
                (2, .75, bass_note(half, half[1][2]), .9, 0), (3, .6, approach, .75, 0)]
    if style == "sincopa":
        return [(0, .35, bass_note(now), .8, 0), (.5, .9, bass_note(now, fifth), 1.0, 0),
                (2, .75, bass_note(half), .9, 0), (3, .6, approach, .75, 0)]
    if style == "habanera":
        out = []
        for start, ch in ((0, now), (2, half)):
            out += [(start, .65, bass_note(ch), 1.0, 0), (start + .75, .22, bass_note(ch, ch[1][2]), .55, 0),
                    (start + 1, .45, bass_note(ch, 12), .8, 0), (start + 1.5, .4, bass_note(ch, ch[1][2]), .65, 0)]
        return out
    if style == "yumba":
        return [(0, .8, bass_note(now), 1.25, 2.0), (1, .3, bass_note(now, fifth), .5, 0),
                (2, .8, bass_note(half), 1.15, 2.0), (3, .3, bass_note(half, half[1][2]), .5, 0),
                (3.5, .4, approach, .8, 3.0)]
    if style == "larga":
        return [(0, 3.7, bass_note(now), .85, 0)] if half == now else [(0, 1.9, bass_note(now), .85, 0), (2, 1.8, bass_note(half), .85, 0)]
    if style == "caida":
        root = bass_note(now, 12)
        return [(0, 1.3, root, 1.1, 0), (1.5, 1.3, root - 1, 1.0, 0), (3, .85, root - 2, .95, 0)]
    # pulso: corcheas fijas sobre la fundamental, con la quinta disminuida al final
    return [(k * .5, .3, bass_note(now) + (6 if k == 7 else 12 if k % 4 == 2 else 0), 1.0 if k % 2 == 0 else .65, 0)
            for k in range(8)]


def perc_events(style, bar, rng):
    """[(pulso, golpe, fuerza)]."""
    out = []
    if style == "remate" and bar % 4 == 3:
        out = [(2.5, "golpe", .6), (3, "golpe", .8), (3.5, "chicharra", .7)]
    elif style == "suave":
        out = [(0, "golpe", .35), (1.5, "golpe", .25), (2, "golpe", .3)]
        if bar % 8 == 7:
            out.append((3.5, "chicharra", .35))
    elif style == "marcha":
        out = [(0, "bombo", 1.0), (1, "caja", .55), (2, "bombo", .85), (3, "caja", .65), (3.5, "chicharra", .7)]
        if bar % 4 == 3:
            out += [(3.75, "caja", .5)]
    elif style == "aire":
        out = [(k + .5, "plato", .3) for k in range(4)]
    elif style == "tres":
        out = [(0, "bombo", 1.0), (1.5, "bombo", .85), (3, "caja", .85), (.75, "plato", .4), (2.25, "plato", .4), (3.5, "chicharra", .5)]
    elif style == "grande":
        out = [(0, "bombo", .95), (2, "bombo", .7), (1, "golpe", .5), (3, "golpe", .5), (3.5, "chicharra", .5)]
        if bar % 8 == 7:
            out += [(3, "caja", .8), (3.25, "caja", .6), (3.75, "caja", .9)]
    elif style == "falla":
        for k in range(16):
            roll = rng.random()
            if k in (0, 6, 12):
                out.append((k * .25, "bombo", 1.0))
            elif roll < .34:
                out.append((k * .25, ("golpe", "plato", "caja", "chicharra")[int(rng.integers(4))], .3 + rng.random() * .4))
    return out


def counter_line(chords):
    """Segunda voz: notas largas del acorde, moviéndose por el camino más corto."""
    out, prev = [], 69
    for bar in range(BARS):
        for start in (0, 2):
            ch = chord_at(chords, bar, start)
            options = [in_range((ch[0] + i) % 12, low) for i in ch[1][1:] for low in (60, 72)]
            prev = min(options, key=lambda m: (abs(m - prev) + (3 if m == prev else 0), m))
            out.append((bar * 4 + start, 1.9, prev, bar))
    return out


def arrange(song, level):
    orch = song["id"] == "B"
    spb = 60.0 / level["bpm"]
    loop = Loop(spb, ("musica", song["id"], level["id"]))
    rng = S.rng_for("arreglo", song["id"], level["id"])
    shift = level["shift"]
    human = 0.006 if orch else 0.0
    chords = song["chords"]
    broken = level["id"] == "8"

    # melodía
    previous = None
    for bar in range(BARS):
        for at, length, note in parse(song["melody"][bar]):
            beat = bar * 4 + at
            m = note + shift
            dur = length * spb * (level["stac"] if length <= 1 else 0.96)
            accent = 1.0 if at in (0.0, 2.0) else 0.86
            bend = 1.0 if (length >= 1.5 and at == 0) else 0.0
            if broken:
                roll = rng.random()
                if roll < 0.16:
                    continue
                if roll < 0.46:  # tartamudea en semicorcheas
                    for k in range(max(2, int(length / 0.25))):
                        x = (bandoneon if orch else chip_lead)(m + (12 if k % 3 == 2 else 0), spb * .13, rng)
                        loop.put("melodia", x, beat + k * .25, accent * .85, -.15 if k % 2 else .25)
                    continue
                if roll > 0.9:
                    m += 6
            if orch:
                use_violin = bar >= 8 and not broken
                if use_violin:
                    x = violin(m, max(dur, .12), rng, bend, previous if length >= 1 else None)
                    loop.put("violin", x, beat, accent, .28, human)
                else:
                    loop.put("melodia", bandoneon(m, dur, rng, bend), beat, accent, -.18, human)
                if level["bells"]:
                    loop.put("melodia", bandoneon(m - 12, dur, rng, bend), beat, accent * .55, -.35, human)
                    if bar >= 8:
                        loop.put("violin", violin(m + 12, dur, rng), beat, accent * .35, .45, human)
            else:
                duty = 0.125 if bar >= 8 else 0.25
                loop.put("melodia", chip_lead(m, dur, rng, duty, bend), beat, accent, 0.0)
                if level["bells"]:
                    loop.put("melodia", chip_lead(m - 12, dur, rng, 0.5, bend), beat, accent * .45, -.3)
            previous = m

    # segunda voz
    if level["counter"]:
        for beat, length, note, bar in counter_line(chords):
            if level["counter"] == "B" and bar < 8:
                continue
            m = note + shift - (12 if note > 74 else 0)
            if orch:
                inst = violin if bar < 8 else bandoneon
                loop.put("contra", inst(m, length * spb, rng), beat, 1.0, .35 if bar < 8 else -.3, human)
            else:
                loop.put("contra", chip_counter(m, length * spb, rng), beat, 1.0, .45)

    for bar in range(BARS):
        base = bar * 4
        # acompañamiento
        if level["comp"] in ("arpegio", "datos"):
            step = .25 if level["comp"] == "datos" else .5
            for k in range(int(4 / step)):
                ch = chord_at(chords, bar, k * step)
                notes = voicing(ch, 60)
                notes = notes + [notes[0] + 12]
                if level["comp"] == "datos":
                    if rng.random() < 0.28:
                        continue
                    m = notes[int(rng.integers(len(notes)))] + shift + 12 * int(rng.integers(2))
                    loop.put("acordes", chip_pluck(m, spb * .2, rng), base + k * step, .8, rng.uniform(-.7, .7))
                else:
                    order = notes + notes[-2:0:-1]
                    m = order[k % len(order)] + shift
                    x = piano(m + 12, spb * .45, rng, .8) if orch else chip_pluck(m + 12, spb * .45, rng)
                    loop.put("acordes", x, base + k * step, .8 if k % 2 == 0 else .55, .5 * np.sin(k), human)
        else:
            for at, length, accent in comp_events(level["comp"], bar):
                ch = chord_at(chords, bar, at)
                notes = [m + shift for m in voicing(ch)]
                if orch:
                    if level["bass"] == "yumba" and at in (0, 2):
                        notes = [notes[0] - 12, notes[0] - 11] + notes
                    for k, m in enumerate(notes):
                        loop.put("acordes", piano(m, length * spb, rng, .6 + .3 * accent), base + at + k * .008,
                                 accent * (.5 if level["id"] == "1" else .62), .22, human)
                    if level["id"] in ("1", "2", "7") and at in (0, 2):
                        loop.put("acordes", piano(notes[0] + 12, length * spb, rng), base + at, accent * .3, .4, human)
                else:
                    loop.put("acordes", chip_chord(notes, length * spb + .02, rng), base + at, accent, -.38)
        # bajo
        for at, length, note, force, slide in bass_events(level["bass"], bar, chords):
            m = note + shift
            if m > 52:
                m -= 12
            if m < 33:
                m += 12
            x = (contrabass if orch else chip_bass)(m, length * spb, rng, slide)
            loop.put("bajo", x, base + at, force, 0.0, human * .7)
            if orch and slide:
                loop.put("acordes", piano(m, length * spb, rng, .75), base + at, force * .5, .1)
        # percusión
        for at, kind, force in perc_events(level["perc"], bar, rng):
            x = orch_drum(kind, rng) if orch else chip_drum(kind, rng)
            loop.put("percusion", x, base + at, force, {"chicharra": .55, "plato": -.5, "golpe": -.35}.get(kind, 0.0), human * .4)
        # colchón
        if level["pad"]:
            parts = len(chords[bar].split("|"))
            for p in range(parts):
                ch = chord_at(chords, bar, p * 2)
                for k, m in enumerate(voicing(ch, 55)):
                    x = (strings_pad if orch else chip_pad)(m + shift, 4 / parts * spb, rng)
                    loop.put("colchon", x, base + p * 2, level["pad"], (k - 1) * .6)
        if level["bells"] and bar % 2 == 0:
            ch = chord_at(chords, bar, 0)
            for k, m in enumerate(voicing(ch, 69)):
                loop.put("campanas", (bell if orch else chip_bell)(m + shift, 1.0, rng), base + k * .12, 1.0, (k - 1) * .7)
        # latigazo de violín antes de volver al comienzo de cada parte
        if orch and bar % 8 == 7 and level["id"] in ("4", "7"):
            n = S.samples(spb * .7)
            f = S.hz(64 + shift) * 2 ** (np.linspace(0, 1.4, n) ** 2)
            x = S.filt(S.saw(f, n), "band", (500, 5200)) * np.linspace(0, 1, n) ** 2
            x[-200:] *= np.linspace(1, 0, 200)
            loop.put("violin", x, base + 3.25, .7, .5)
    return loop


GAINS = {
    "A": {"melodia": .30, "contra": .11, "acordes": .17, "bajo": .33, "percusion": .36, "colchon": .07, "campanas": .13},
    "B": {"melodia": .32, "violin": .29, "contra": .13, "acordes": .29, "bajo": .46, "percusion": .34, "colchon": .085, "campanas": .14},
}
SEND = {"melodia": 1.0, "violin": 1.2, "contra": 1.2, "acordes": .8, "bajo": .25, "percusion": .7, "colchon": 1.0, "campanas": 1.5}


def master(song, level):
    loop = arrange(song, level)
    n = loop.n
    dry = np.zeros((2, n))
    send = np.zeros((2, n))
    for name, data in loop.bus.items():
        x = data * GAINS[song["id"]][name]
        if level["echo"] and name in ("melodia", "violin", "campanas"):
            d = int(round(loop.spb * .75 * S.SR))
            e1 = periodic(lambda v: S.filt(v, "low", 2800), x)
            x = x + level["echo"] * np.roll(e1[::-1], d, axis=1) + level["echo"] ** 2 * np.roll(e1, 2 * d, axis=1)
        dry += x
        send += x * SEND[name]
    big = level["wet"] > .2
    mix = dry + level["wet"] * 1.6 * circular_reverb(send, (song["id"], level["id"]), .45 if big else .16, 5200 if song["id"] == "B" else 7000)
    mix = periodic(lambda v: S.filt(v, "high", 34), mix)
    if level["lp"]:
        mix = periodic(lambda v: S.filt(v, "low", level["lp"], 2), mix)
    if level["wobble"]:
        cycles = 7
        idx = np.arange(n)
        pos = idx + level["wobble"] * S.SR * np.sin(2 * np.pi * cycles * idx / n)
        mix = np.stack([np.interp(pos, idx, mix[ch], period=n) for ch in range(2)])
    rms = np.sqrt(np.mean(mix ** 2))
    mix *= 10 ** (-17.5 / 20) / rms
    if level["bits"]:
        rough = S.crush(mix, level["bits"], 11025 if level["id"] == "8" else 16000)
        mix = mix * .45 + rough * .55
    if level["id"] == "8":  # saltos de cinta: repite pedacitos del propio tema
        rng = S.rng_for("saltos", song["id"])
        slice_len = int(round(loop.spb * .25 * S.SR))
        for bar in (1, 3, 6, 9, 11, 13, 15):
            start = int(round((bar * 4 + float(rng.integers(1, 4))) * loop.spb * S.SR))
            piece = mix[:, start:start + slice_len].copy()
            fade = np.minimum(1, np.minimum(np.arange(piece.shape[1]), piece.shape[1] - np.arange(piece.shape[1])) / 90)
            for k in range(1, 4):
                a = start + k * slice_len
                if a + piece.shape[1] <= n:
                    mix[:, a:a + piece.shape[1]] = piece * fade
    # acabado de consola: la orquesta pierde un poco de resolución para sentarse junto al pixel art
    if song["id"] == "B":
        grain = S.crush(mix, 11, 22050)
        mix = mix * .72 + periodic(lambda v: S.filt(v, "low", 10500, 4), grain) * .28
        mix = periodic(lambda v: S.peak(S.filt(v, "low", 13500, 2), 4200, 3.0, 0.6), mix)
    else:
        mix = periodic(lambda v: S.filt(v, "low", 12500, 2), mix)
    knee = 0.62
    over = np.abs(mix) > knee
    mix[over] = np.sign(mix[over]) * (knee + (0.89 - knee) * np.tanh((np.abs(mix[over]) - knee) / (0.89 - knee)))
    return mix, loop.n


def render(song_id, level_id):
    level = next(l for l in LEVELS if l["id"] == level_id)
    mix, n = master(SONGS[song_id], level)
    # Relleno periódico a ambos lados: el reproductor repite exactamente n muestras sin costura,
    # aunque el MP3 agregue silencio al principio del archivo.
    pad = S.samples(0.4)
    padded = np.concatenate([mix[:, -pad:], mix, mix[:, :pad * 2]], axis=1)
    folder = OUT / "wav"
    folder.mkdir(parents=True, exist_ok=True)
    S.write_wav(folder / f"{song_id}{level_id}.wav", padded)
    np.save(folder / f"{song_id}{level_id}.npy", mix.astype(np.float32))
    return n / S.SR


def main():
    wanted = sys.argv[1:] or ["B" + l["id"] for l in LEVELS]  # B es el elegido (29/11/2026)
    meta_path = OUT / "musica.json"
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    meta = json.loads(meta_path.read_text("utf-8")) if meta_path.exists() else {}
    for key in wanted:
        seconds = render(key[0], key[1:])
        meta.setdefault("loops", {})[key] = round(seconds, 6)
        print(key, f"{seconds:.2f} s", flush=True)
    meta["lead_in"] = 0.4
    meta["songs"] = {k: {"name": v["name"], "key": v["key"]} for k, v in SONGS.items()}
    meta["levels"] = [{k: l[k] for k in ("id", "name", "place", "mood", "bpm", "what")} for l in LEVELS]
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=1), "utf-8")


if __name__ == "__main__":
    main()
