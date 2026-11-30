"""Sonidos del juego, todos sintetizados por código. Base elegida el 29/11/2026: «Cuero y hueso».

Elegidos: tirar T3 (arrastre), golpe en la mesa M1 (paño grueso), vuelta del vaso, anotar y los demás sonidos.
También la mezcla S1 (forrado). a_mix, a_throw y a_land quedan solo como referencia de volumen.
Los tiempos de la tirada salen de scripts/cup_throw.gd (cuadros de 55 ms).
Uso: py -3.13 tools/audio/bocetos/sonidos.py
"""
import json
from pathlib import Path

import numpy as np

import synth as S

OUT = Path(__file__).resolve().parents[3] / "test-results" / "bocetos-audio"

# cup_throw.gd
FRAME = 0.055
SHAKE, LIFTING, POURING = 10, 9, 22
DELAYS = [0, 2, 3, 5, 6]
SHAKE_X = [0, -6, 6, -8, 8, -6, 6, -4, 4, 0]
LIFT_AT = SHAKE * FRAME
POUR_AT = (SHAKE + LIFTING) * FRAME
LANDINGS = [(SHAKE + LIFTING + d + 9) * FRAME for d in DELAYS]  # primer toque (el rebote cierra 3 cuadros después)
CUP_AT = 50 * FRAME


def buf(seconds):
    return np.zeros(S.samples(seconds))


# ------------------------------------------------------------------ A · cuero y hueso

def hit(surface, force, rng, pitch=1.0):
    n = S.samples(0.22)
    body = [(2950, .0042, 1.0), (4420, .0030, .72), (6650, .0019, .45), (9100, .0011, .24)]
    die = S.modal(n, [(f * pitch, d, a) for f, d, a in body], rng, 0.07, 0.0002)
    die += S.noise_burst(n, rng, 0.0007, high=2500) * 0.9
    if surface == "pano":
        die = S.filt(die, "low", 5600)
        wood = S.modal(n, [(158, .040, 1.0), (283, .026, .62), (505, .012, .38)], rng, 0.05, 0.0012)
        felt = S.noise_burst(n, rng, 0.008, low=1700, high=120)
        x = die * 1.15 + wood * 0.34 + felt * 0.55
    elif surface == "cuero":
        die = S.filt(die, "low", 3000)
        leather = S.modal(n, [(395, .017, .8), (720, .011, .6), (1180, .0065, .35)], rng, 0.09, 0.0008)
        x = die * 0.8 + leather * 0.45 + S.noise_burst(n, rng, 0.006, low=1100, high=150) * 0.45
    else:  # dado contra dado
        other = S.modal(n, [(f * pitch * 1.13, d, a) for f, d, a in body], rng, 0.07, 0.0002)
        x = die * 0.75 + other * 0.6
    cut = 1500 + 9000 * min(1.0, force)  # un golpe suave es también más opaco
    return S.filt(x, "low", min(cut, 12000), 1) * force


def rustle(seconds, rng, low, high, rate):
    n = S.samples(seconds)
    t = S.times(n)
    x = S.filt(rng.uniform(-1, 1, n), "band", (low, high))
    am = np.abs(np.sin(np.pi * rate * t)) ** 2
    return x * (0.25 + 0.75 * am) * np.minimum(1, t / 0.02) * np.minimum(1, (t[-1] - t) / 0.05)


def a_mix(v):
    rng = S.rng_for("A", "mezcla", v)
    x = buf(0.68)
    for frame in range(1, SHAKE):
        force = abs(SHAKE_X[frame] - SHAKE_X[frame - 1]) / 16
        at = frame * FRAME
        for _ in range(int(rng.integers(2, 5))):
            surface = "cuero" if rng.random() < 0.42 else "dado"
            S.mix_into(x, hit(surface, 0.25 + force * rng.uniform(.5, 1.0), rng, rng.uniform(.86, 1.14)),
                       at + rng.uniform(-.014, .018), 0.8)
    S.mix_into(x, rustle(0.55, rng, 250, 1900, 1 / (2 * FRAME)), 0.0, 0.17)
    x = S.peak(x, 560, 5, 1.2)  # la caja de aire del vaso
    return S.room(x, "A-vaso", wet=0.10, decay=0.05, seconds=0.2, low=3000)


def a_throw(v):
    rng = S.rng_for("A", "tiro", v)
    x = buf(1.0)
    lift = LIFTING * FRAME
    n = S.samples(lift)
    t = S.times(n)
    # los dados resbalan hacia la boca mientras el vaso se inclina
    slide = S.filt(rng.uniform(-1, 1, n), "band", (300, 2400)) * np.sin(np.pi * np.clip(t / lift, 0, 1)) ** 2
    S.mix_into(x, slide, 0.0, 0.20)
    for k in range(7):
        S.mix_into(x, hit("cuero" if k % 3 else "dado", .18 + .06 * k, rng, rng.uniform(.9, 1.1)),
                   0.10 + k * 0.052 + rng.uniform(-.01, .01), 0.7)
    for k, d in enumerate(DELAYS):  # cada dado golpea el borde al salir
        at = lift + d * FRAME
        S.mix_into(x, hit("cuero", .75, rng, .92 + .05 * k), at, 0.7)
        S.mix_into(x, hit("dado", .45, rng, rng.uniform(.9, 1.15)), at + 0.018, 0.5)
    n = S.samples(0.4)
    t = S.times(n)
    whoosh = S.filt(rng.uniform(-1, 1, n), "band", (500, 3200)) * (t / 0.05) * np.exp(1 - t / 0.05)
    S.mix_into(x, whoosh, lift, 0.14)
    return S.room(x, "A-tiro", wet=0.08, decay=0.06, seconds=0.25)


def a_land(v):
    rng = S.rng_for("A", "mesa", v)
    x = buf(0.42)
    pitch = [1.0, .93, 1.08, .97, 1.04][v]
    S.mix_into(x, hit("pano", 1.0, rng, pitch), 0.0)
    S.mix_into(x, hit("pano", .45, rng, pitch * 1.05), 1.7 * FRAME + rng.uniform(-.008, .008))
    S.mix_into(x, hit("pano", .2, rng, pitch * 1.1), 3 * FRAME)
    S.mix_into(x, hit("pano", .08, rng, pitch * 1.14), 3 * FRAME + .032)
    return S.room(x, "A-mesa", wet=0.07, decay=0.07, seconds=0.3)


def a_cup(v):
    rng = S.rng_for("A", "vaso", v)
    x = buf(0.5)
    for at, force in ((0.0, 1.0), (3 * FRAME, 0.35)):
        n = S.samples(0.3)
        thud = S.modal(n, [(104, .065, 1.0), (196, .042, .75), (340, .022, .45), (640, .008, .2)], rng, .04, .002)
        thud += S.noise_burst(n, rng, 0.014, low=900, high=80) * 0.7
        S.mix_into(x, thud, at, force)
    S.mix_into(x, hit("cuero", .3, rng), 0.012, .4)
    return S.room(x, "A-vaso2", wet=0.08, decay=0.07, seconds=0.3)


def pen(seconds, rng, bright=1.0, sweep=0.0):
    """Un trazo de lapicera sobre papel."""
    n = S.samples(seconds)
    t = S.times(n)
    x = S.filt(rng.uniform(-1, 1, n), "band", (1700, 5200 + 2600 * bright))
    grain = np.interp(t, np.linspace(0, seconds, int(seconds * 130) + 2),
                      rng.uniform(.15, 1.0, int(seconds * 130) + 2))
    env = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 0.6
    tone = 0.0
    if sweep:
        f = 2100 + sweep * t / seconds
        tone = S.sine(f, n) * 0.12
    return (x + tone) * grain * env


def marimba(m, rng, seconds=0.9):
    n = S.samples(seconds)
    f = S.hz(m)
    return (S.modal(n, [(f, .26, 1.0), (f * 3.93, .06, .35), (f * 9.2, .018, .12)], rng, 0.0, .001)
            + S.noise_burst(n, rng, .002, low=3000) * .25)


def a_score(big):
    rng = S.rng_for("A", "anotar", big)
    x = buf(2.1 if big else 1.45)
    strokes = [(0, .085), (.10, .065), (.18, .10), (.30, .075), (.39, .09)]
    if big:
        strokes += [(.50, .07), (.58, .09)]
    for at, length in strokes:
        S.mix_into(x, pen(length, rng, rng.uniform(.5, 1.0)), at, 1.35)
        S.mix_into(x, S.noise_burst(S.samples(.03), rng, .003, low=2500, high=200), at, .35)
    at = strokes[-1][0] + .15
    if big:
        S.mix_into(x, pen(.30, rng, 1.0, 900), at, 1.4)  # el círculo alrededor del total
        at += .34
    S.mix_into(x, pen(.15, rng, .8, 1400), at, 1.7)  # subrayado
    if big:
        S.mix_into(x, pen(.13, rng, .9, 1800), at + .17, 1.7)
        at += .17
    at += .19
    S.mix_into(x, S.modal(S.samples(.2), [(180, .035, 1.0), (390, .018, .6)], rng, .03, .001), at, .8)
    notes = [(74, 0), (78, .075), (81, .15), (86, .225)] if big else [(74, 0), (81, .085)]
    for m, d in notes:
        S.mix_into(x, marimba(m, rng), at + d, .42)
    if big:
        S.mix_into(x, marimba(50, rng), at + .225, .5)
        for k in range(14):  # monedas que repiquetean
            f = rng.uniform(3200, 7200)
            S.mix_into(x, S.modal(S.samples(.2), [(f, .05, 1.0), (f * 1.52, .025, .5)], rng), at + .3 + k * .038, .13)
    return S.room(x, "A-anotar", wet=0.12, decay=0.12, seconds=0.6)


def coin_hit(rng, f):
    return S.modal(S.samples(.35), [(f, .09, 1.0), (f * 1.47, .06, .7), (f * 2.09, .035, .45), (f * 2.9, .02, .25)], rng, .01, .0003)


def a_extra(kind):
    rng = S.rng_for("A", kind)
    x = buf(1.1)
    if kind == "agrupar":
        n = S.samples(.14)
        t = S.times(n)
        S.mix_into(x, S.filt(rng.uniform(-1, 1, n), "band", (300, 1800)) * np.sin(np.pi * t / t[-1]) ** 2, 0, .25)
        S.mix_into(x, hit("dado", .7, rng), .12)
        S.mix_into(x, hit("pano", .35, rng), .135)
    elif kind == "comprar":
        for k, (at, f) in enumerate([(0, 2400), (.07, 3150), (.15, 2750), (.21, 3600)]):
            S.mix_into(x, coin_hit(rng, f), at, .7 - k * .08)
            S.mix_into(x, hit("pano", .3, rng), at, .5)
    elif kind == "reparar":
        for k in range(3):
            S.mix_into(x, pen(.13, rng, .3), k * .15, .5)
        for k, m in enumerate([86, 93]):
            S.mix_into(x, S.modal(S.samples(.6), [(S.hz(m), .16, 1.0), (S.hz(m) * 2.76, .07, .3)], rng), .5 + k * .06, .55)
    elif kind == "romper":
        S.mix_into(x, S.noise_burst(S.samples(.1), rng, .006, high=900), 0, 1.0)
        S.mix_into(x, hit("dado", 1.0, rng, .75), 0)
        for k in range(16):
            f = rng.uniform(2300, 9000)
            S.mix_into(x, S.modal(S.samples(.2), [(f, rng.uniform(.006, .04), 1.0)], rng), rng.uniform(.012, .34) , .45 * (1 - k / 20))
    elif kind == "nivel":
        for at in (0, .22):
            S.mix_into(x, S.modal(S.samples(.3), [(130, .07, 1.0), (262, .04, .6), (610, .012, .3)], rng, .02, .001), at, .9)
        for m, d in [(50, .48), (62, .48), (69, .50)]:
            n = S.samples(.65)
            S.mix_into(x, S.modal(n, [(S.hz(m), .28, 1.0), (S.hz(m) * 2.41, .14, .35), (S.hz(m) * 3.9, .06, .18)], rng, 0, .002), d, .5)
    else:  # vendedor
        for k, f in enumerate([300, 255, 335, 280, 230]):
            n = S.samples(.09)
            S.mix_into(x, S.modal(n, [(f, .022, 1.0), (f * 2.7, .009, .45)], rng, .04, .003), k * .12, .8)
    return S.room(x, "A-" + kind, wet=0.09, decay=0.08, seconds=0.35)


# ------------------------------------------------------------------ segunda vuelta: con paño debajo
# El paño alarga el contacto: casi no hay chasquido agudo, la madera de abajo llega apagada y se oye el roce de la tela.

def felt_tap(rng, force=1.0, pitch=1.0, die_cut=1800, die=.55, wood=.5, cloth=.75, fibre=.12, ring=.032):
    n = S.samples(0.24)
    t = S.times(n)
    body = [(980, .0065, 1.0), (1610, .0048, .75), (2650, .0030, .45), (4100, .0016, .2)]
    ivory = S.modal(n, [(f * pitch, d, a) for f, d, a in body], rng, .06, .0016)
    ivory += S.noise_burst(n, rng, .0025, low=die_cut, high=500) * .6
    ivory = S.filt(ivory, "low", die_cut * (.6 + .4 * min(1, force)), 3)
    table = S.modal(n, [(122 * pitch, ring, 1.0), (208 * pitch, ring * .75, .8), (345 * pitch, ring * .45, .5),
                        (560 * pitch, ring * .25, .22)], rng, .05, .004)
    pad = S.noise_burst(n, rng, .011, low=950, high=140) * np.minimum(1, t / .0025)
    grain = np.interp(t, np.linspace(0, t[-1], 60), rng.uniform(.2, 1.0, 60))
    hair = S.filt(rng.uniform(-1, 1, n), "band", (1400, 4200)) * grain * (1 - np.exp(-t / .004)) * np.exp(-t / .028)
    return (ivory * die + table * wood + pad * cloth * 1.4 + hair * fibre) * force


def brush(seconds, rng, low=350, high=2600, attack=.35):
    """Roce de un dado que se arrastra sobre la tela."""
    n = S.samples(seconds)
    t = S.times(n)
    x = S.filt(rng.uniform(-1, 1, n), "band", (low, high))
    points = int(seconds * 70) + 2
    grain = np.interp(t, np.linspace(0, seconds, points), rng.uniform(.1, 1.0, points))
    rise = np.minimum(1, t / (seconds * attack))
    fall = np.clip((seconds - t) / (seconds * (1 - attack)), 0, 1) ** 1.4
    return x * grain * rise * fall


def slide_in_cup(x, rng, start, gain, high=1500):
    lift = LIFTING * FRAME
    n = S.samples(lift - start)
    t = S.times(n)
    noise = S.filt(rng.uniform(-1, 1, n), "band", (220, high)) * np.sin(np.pi * t / t[-1]) ** 2
    S.mix_into(x, noise, start, gain)


def dry(x, key):
    return S.room(x, key, wet=0.035, decay=0.045, seconds=0.18, low=2600)


def landing(key, v, taps, tone, swish=0.0):
    rng = S.rng_for(key, "mesa", v)
    x = buf(0.46)
    pitch = [1.0, .92, 1.09, .96, 1.05][v]
    for k, (at, force) in enumerate(taps):
        jitter = rng.uniform(-.006, .006) if k else 0.0
        S.mix_into(x, felt_tap(rng, force, pitch * (1 + .03 * k), **tone), at + jitter)
    if swish:
        S.mix_into(x, brush(.25, rng, attack=.2), .018, swish)
    return dry(x, key)


BOUNCE = [(0, 1.0), (1.7 * FRAME, .38), (3 * FRAME, .15)]


def m1(v):
    return landing("M1", v, BOUNCE, dict(die_cut=1150, die=.95, wood=.2, cloth=1.0, fibre=.16, ring=.024))


def t3(v):
    """Arrastre: manda el roce largo sobre la tela, con tumbos que se van apagando."""
    rng = S.rng_for("T3", v)
    x = buf(1.55)
    lift = LIFTING * FRAME
    slide_in_cup(x, rng, 0.0, .15, 1200)
    for k, d in enumerate(DELAYS):
        S.mix_into(x, felt_tap(rng, .4, .95 + .05 * k, die_cut=1500, wood=.3), lift + d * FRAME, .75)
    S.mix_into(x, brush(.92, rng, 380, 2800, .4), lift + .06, .40)
    for k in range(15):
        at = lift + .12 + k * .05 + rng.uniform(-.02, .02)
        S.mix_into(x, felt_tap(rng, max(.08, .34 - .018 * k), rng.uniform(.9, 1.25), die_cut=1600, wood=.25), at, .7)
    return dry(x, "T3")


# ------------------------------------------------------------------ tercera vuelta: la mezcla, en el mismo mundo
# El vaso es de cuero y por dentro está forrado de paño: los golpes son tan apagados como los de T3 y M1.

def cup_tap(rng, force=1.0, pitch=1.0, cut=1600, die=1.0, leather=.4, lining=.8, fibre=.14):
    """Un dado que pega contra el forro del vaso."""
    n = S.samples(0.2)
    t = S.times(n)
    body = [(980, .0065, 1.0), (1610, .0048, .75), (2650, .0030, .45), (4100, .0016, .2)]
    ivory = S.modal(n, [(f * pitch, d, a) for f, d, a in body], rng, .08, .0012)
    ivory += S.noise_burst(n, rng, .0025, low=cut, high=500) * .6
    ivory = S.filt(ivory, "low", cut * (.6 + .4 * min(1, force)), 3)
    hide = S.modal(n, [(230 * pitch, .020, 1.0), (395 * pitch, .014, .75), (720 * pitch, .008, .4)], rng, .08, .002)
    pad = S.noise_burst(n, rng, .010, low=1000, high=160) * np.minimum(1, t / .002)
    grain = np.interp(t, np.linspace(0, t[-1], 50), rng.uniform(.2, 1.0, 50))
    hair = S.filt(rng.uniform(-1, 1, n), "band", (1400, 4200)) * grain * (1 - np.exp(-t / .004)) * np.exp(-t / .024)
    return (ivory * die + hide * leather + pad * lining * 1.4 + hair * fibre) * force


def reversals():
    """(cuadro, instante, fuerza) de cada cambio de dirección del vaso."""
    return [(f, f * FRAME, abs(SHAKE_X[f] - SHAKE_X[f - 1]) / 16) for f in range(1, SHAKE)]


def cup_air(x, key):
    return dry(S.peak(x, 480, 4, 1.1), key)


def s1(v):
    """Forrado: el ritmo de antes, con cada golpe apagado por el forro."""
    rng = S.rng_for("S1", v)
    x = buf(0.7)
    for _, at, force in reversals():
        for _ in range(int(rng.integers(2, 5))):
            S.mix_into(x, cup_tap(rng, .25 + force * rng.uniform(.5, 1.0), rng.uniform(.86, 1.14)),
                       at + rng.uniform(-.014, .018), .8)
    S.mix_into(x, rustle(0.55, rng, 300, 1900, 1 / (2 * FRAME)), 0.0, .14)
    return cup_air(x, "S1")



# Volumen de lo elegido (dBFS del tramo de 50 ms más fuerte).
LOUDNESS = {"mix": -17, "throw": -17, "land": -13, "cup": -15, "score": -14, "big": -12.5,
            "agrupar": -17, "comprar": -16, "reparar": -17, "romper": -14, "nivel": -15, "vendedor": -19}


def level(x, kind):
    x = S.trim(x - np.mean(x))
    win = S.samples(0.05)
    power = np.convolve(x ** 2, np.ones(win) / win, "same")
    x = x * 10 ** (LOUDNESS[kind] / 20) / np.sqrt(np.max(power))
    knee, top = 0.6, 0.89
    over = np.abs(x) > knee
    x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
    k = min(S.samples(0.006), len(x))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def heard(x):
    """Volumen aproximado como lo oye una persona: pesa menos los graves y algo más los agudos."""
    y = S.filt(x, "high", 180)
    y = y + 0.5 * S.filt(y, "high", 1600, 1)
    win = S.samples(0.05)
    return np.sqrt(np.max(np.convolve(y ** 2, np.ones(win) / win, "same")))


def match(x, target):
    """Iguala un boceto nuevo al volumen percibido del anterior sin pasarse del pico."""
    x = S.trim(x - np.mean(x))
    knee, top = 0.6, 0.89
    gain = target / heard(x)
    for _ in range(4):  # los picos se redondean para que el golpe no quede más bajo que el anterior
        y = x * gain
        over = np.abs(y) > knee
        y[over] = np.sign(y[over]) * (knee + (top - knee) * np.tanh((np.abs(y[over]) - knee) / (top - knee)))
        gain *= min(target / heard(y), 1.25)
    x = y
    k = min(S.samples(0.006), len(x))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def main():
    folder = OUT / "sfx"
    folder.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()

    def save(name, x):
        S.write_wav(folder / f"{name}.wav", x)
        return f"sfx/{name}.wav"

    def reference(fn, count, kind):
        """Volumen del boceto de la primera vuelta, al que se igualan los que lo reemplazan."""
        return float(np.median([heard(level(fn(v), kind)) for v in range(count)]))

    land_target = reference(a_land, 5, "land")
    chosen = {
        "throw": [save(f"T3_{v}", match(t3(v), reference(a_throw, 3, "throw"))) for v in range(3)],
        "land": [save(f"M1_{v}", match(m1(v), land_target)) for v in range(5)],
        "cup": [save(f"A_cup{v}", level(a_cup(v), "cup")) for v in range(2)],
        "score": [save("A_score", level(a_score(False), "score"))],
        "big": [save("A_big", level(a_score(True), "big"))],
    }
    for kind in ("agrupar", "comprar", "reparar", "romper", "nivel", "vendedor"):
        chosen[kind] = [save(f"A_{kind}", level(a_extra(kind), kind))]

    mix_target = reference(a_mix, 3, "mix")
    chosen = {"mix": [save(f"S1_{v}", match(s1(v), mix_target)) for v in range(3)], **chosen}
    meta = {"timeline": {"frame": FRAME, "mix": 0.0, "throw": LIFT_AT, "land": LANDINGS, "cup": CUP_AT,
                         "pour": POUR_AT, "end": 55 * FRAME, "delays": DELAYS},
            "elegidos": chosen}
    (OUT / "sonidos.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1), "utf-8")
    print("listo:", sum(len(v) for v in chosen.values()), "archivos")


if __name__ == "__main__":
    main()
