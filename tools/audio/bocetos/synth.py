"""Base de síntesis de los bocetos de audio: todo se genera por código, sin muestras ni grabaciones.

Requiere Python 3.13 con numpy y scipy (los mismos de tools/art).
"""
import wave

import numpy as np
from scipy import signal

SR = 44100


def rng_for(*key):
    """Azar propio y reproducible: la misma clave da siempre el mismo sonido."""
    text = "|".join(str(k) for k in key)
    seed = 2166136261
    for ch in text.encode("utf-8"):
        seed = ((seed ^ ch) * 16777619) & 0xFFFFFFFF
    return np.random.default_rng(seed)


def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    """'C#5' -> 73."""
    pitch = NOTES[name[0]]
    rest = name[1:]
    while rest and rest[0] in "#b":
        pitch += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return pitch + 12 * (int(rest) + 1)


def samples(seconds):
    return max(1, int(round(seconds * SR)))


def times(n):
    return np.arange(n) / SR


def envelope(n, attack, decay, sustain, release):
    """ADSR sobre n muestras; la liberación ocupa el final."""
    a = min(samples(attack), n)
    r = min(samples(release), n)
    t = times(n)
    env = np.full(n, float(sustain))
    env[:a] = np.linspace(0, 1, a, endpoint=False)
    after = t[a:] - a / SR
    env[a:] = sustain + (1 - sustain) * np.exp(-after / max(decay, 1e-4))
    env[n - r:] *= np.linspace(1, 0, r) ** 1.5
    return env


def phase_of(freq, n, start=0.0):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    inc = f / SR
    return (start + np.cumsum(inc) - inc) % 1.0, inc


def _blep(t, dt):
    out = np.zeros_like(t)
    low = t < dt
    x = t[low] / dt[low]
    out[low] = x + x - x * x - 1.0
    high = t > 1.0 - dt
    x = (t[high] - 1.0) / dt[high]
    out[high] = x * x + x + x + 1.0
    return out


def saw(freq, n, start=0.0):
    ph, inc = phase_of(freq, n, start)
    return 2.0 * ph - 1.0 - _blep(ph, inc)


def pulse(freq, n, duty=0.5, start=0.0):
    ph, inc = phase_of(freq, n, start)
    out = np.where(ph < duty, 1.0, -1.0)
    out += _blep(ph, inc) - _blep((ph - duty) % 1.0, inc)
    return out - (2 * duty - 1)


def sine(freq, n, start=0.0):
    ph, _ = phase_of(freq, n, start)
    return np.sin(2 * np.pi * ph)


def triangle_steps(freq, n, steps=16):
    """Triángulo escalonado, como el canal de bajo de las consolas de 8 bits."""
    ph, _ = phase_of(freq, n)
    tri = 1.0 - 4.0 * np.abs(ph - 0.5)
    half = (steps - 1) / 2.0
    return np.round(tri * half) / half


def held_noise(n, rate, rng):
    """Ruido retenido a `rate` Hz: el ruido granulado de 8 bits."""
    count = int(n * rate / SR) + 2
    values = rng.uniform(-1, 1, count)
    return values[(np.arange(n) * rate / SR).astype(int)]


def filt(x, kind, freq, order=2):
    nyq = SR / 2
    if kind == "band":
        wn = [max(20, freq[0]) / nyq, min(freq[1], nyq - 100) / nyq]
    else:
        wn = min(max(20, freq), nyq - 100) / nyq
    name = {"low": "lowpass", "high": "highpass", "band": "bandpass"}[kind]
    sos = signal.butter(order, wn, name, output="sos")
    return signal.sosfilt(sos, x, axis=-1)


def peak(x, freq, gain_db, q=1.0):
    a = 10 ** (gain_db / 40)
    w = 2 * np.pi * freq / SR
    alpha = np.sin(w) / (2 * q)
    b = [1 + alpha * a, -2 * np.cos(w), 1 - alpha * a]
    den = [1 + alpha / a, -2 * np.cos(w), 1 - alpha / a]
    return signal.lfilter(b, den, x, axis=-1)


def modal(n, modes, rng, spread=0.0, attack=0.0004):
    """Golpe físico: suma de resonancias que se apagan. modes = [(Hz, segundos, amplitud)]."""
    t = times(n)
    out = np.zeros(n)
    for freq, decay, amp in modes:
        f = freq * (1 + rng.uniform(-spread, spread))
        if f >= SR / 2 - 500:
            continue
        out += amp * np.sin(2 * np.pi * f * t + rng.uniform(0, 2 * np.pi)) * np.exp(-t / decay)
    a = samples(attack)
    out[:a] *= np.linspace(0, 1, a)
    return out


def noise_burst(n, rng, decay, low=None, high=None):
    x = rng.uniform(-1, 1, n) * np.exp(-times(n) / decay)
    if low:
        x = filt(x, "low", low)
    if high:
        x = filt(x, "high", high)
    return x


def mix_into(target, x, at, gain=1.0):
    """Suma `x` en el instante `at` (segundos), recortando lo que no entra."""
    i = int(round(at * SR))
    if i >= len(target):
        return
    j = min(len(target), i + len(x))
    target[i:j] += x[: j - i] * gain


def impulse(seconds, decay, rng, low=5000, high=200, predelay=0.012):
    n = samples(seconds)
    ir = rng.uniform(-1, 1, n) * np.exp(-times(n) / decay)
    ir = filt(filt(ir, "low", low), "high", high)
    ir[: samples(predelay)] = 0
    return ir / np.sqrt(np.sum(ir ** 2))


def room(x, rng_key, wet=0.12, decay=0.12, seconds=0.5, low=4500):
    """Sala corta para los efectos (mono)."""
    ir = impulse(seconds, decay, rng_for("sala", rng_key), low=low)
    tail = signal.fftconvolve(x, ir)[: len(x)]
    return x + tail * wet


def crush(x, bits=12, rate=None):
    """Baja resolución: menos bits y, opcionalmente, menos muestras por segundo (retenidas)."""
    if rate:
        idx = (np.floor(np.arange(x.shape[-1]) * rate / SR) * SR / rate).astype(int)
        x = x[..., idx]
    q = 2 ** (bits - 1)
    return np.round(x * q) / q


def finish(x, peak_db=-1.5, fade=0.004):
    """Normaliza un efecto a un pico fijo y suaviza el final."""
    x = np.array(x, dtype=float)
    x = x - np.mean(x)
    top = np.max(np.abs(x))
    if top > 0:
        x *= 10 ** (peak_db / 20) / top
    k = min(samples(fade), len(x))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def trim(x, floor_db=-60, tail=0.03):
    loud = np.nonzero(np.abs(x) > 10 ** (floor_db / 20) * max(np.max(np.abs(x)), 1e-9))[0]
    if len(loud) == 0:
        return x
    return x[: min(len(x), loud[-1] + samples(tail))]


def write_wav(path, x):
    """x mono (n,) o estéreo (2, n) en -1..1."""
    data = np.atleast_2d(x)
    pcm = (np.clip(data.T, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(data.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def read_wav(path):
    with wave.open(str(path), "rb") as w:
        raw = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32767
        return raw.reshape(-1, w.getnchannels()).T
