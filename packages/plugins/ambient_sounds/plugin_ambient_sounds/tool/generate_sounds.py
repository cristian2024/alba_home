"""Genera los ocho sonidos para dormir (Opus en Ogg, mono, 48 kHz).

Son propios, sintetizados aquí: no hay grabaciones de terceros ni licencias
que cumplir. Cada uno es un bucle de 30 s sin corte: el ruido se filtra en
frecuencia (circular) y las envolventes y los sucesos (gotas, chasquidos,
truenos, cantos) se repiten con el mismo periodo, así que el final enlaza
con el principio.

Necesita numpy y ffmpeg con libopus.

    python3 tool/generate_sounds.py
"""

import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 48000
SECONDS = 30
N = RATE * SECONDS
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
FREQS = np.fft.rfftfreq(N, 1 / RATE)


def rng(seed):
    return np.random.default_rng(seed)


def shaped(noise, gain):
    """Filtra [noise] en frecuencia con la ganancia [gain] (por frecuencia)."""
    return np.fft.irfft(np.fft.rfft(noise) * gain, n=N)


def band(low=None, high=None, order=2):
    """Ganancia de un filtro paso banda suave (Butterworth en magnitud)."""
    f = np.maximum(FREQS, 1e-3)
    gain = np.ones_like(f)
    if high is not None:
        gain /= np.sqrt(1 + (f / high) ** (2 * order))
    if low is not None:
        gain /= np.sqrt(1 + (low / f) ** (2 * order))
    return gain


def tilt(slope):
    """Pendiente espectral: -1 rosa, -2 marrón."""
    f = np.maximum(FREQS, 20.0)
    return (f / 1000.0) ** (slope / 2)


def colored(seed, slope, low=None, high=None):
    noise = rng(seed).standard_normal(N)
    return normalize(shaped(noise, tilt(slope) * band(low, high)))


def envelope(seed, cutoff_hz, depth, base=1.0):
    """Envolvente aleatoria lenta y periódica, entre base-depth y base."""
    smooth = shaped(rng(seed).standard_normal(N), band(high=cutoff_hz, order=4))
    smooth = (smooth - smooth.min()) / (smooth.max() - smooth.min())
    return base - depth + depth * smooth


def periodic(period_s, phase=0.0):
    """Onda de 0 a 1 con un periodo que divide los 30 s."""
    t = np.arange(N) / RATE
    return 0.5 - 0.5 * np.cos(2 * np.pi * (t / period_s + phase))


def scatter(seed, count, make, spread=1.0):
    """Coloca [count] sucesos de [make] en momentos al azar, con vuelta."""
    out = np.zeros(N)
    random = rng(seed)
    for _ in range(count):
        event = make(random) * random.uniform(1 - spread * 0.5, 1)
        start = random.integers(N)
        idx = (start + np.arange(len(event))) % N
        np.add.at(out, idx, event)
    return out


def normalize(signal):
    return signal / (np.sqrt(np.mean(signal**2)) or 1.0)


def finish(signal, rms_db=-21.0, peak=0.8):
    signal = normalize(signal) * 10 ** (rms_db / 20)
    top = np.max(np.abs(signal))
    if top > peak:
        signal = np.tanh(signal / top * 1.5) / np.tanh(1.5) * peak
    return signal


# Sucesos cortos.

def raindrop(random):
    """Una gota: un golpe corto y la burbuja que sube de tono."""
    length = int(RATE * random.uniform(0.012, 0.035))
    t = np.arange(length) / RATE
    f0 = random.uniform(1800, 5200)
    phase = 2 * np.pi * f0 * (t + 4 * t**2)
    bubble = np.sin(phase) * np.exp(-t / (length / RATE / 5))
    tick = random.standard_normal(length) * np.exp(-t / 0.0008)
    return (bubble + tick * 0.4) * random.uniform(0.15, 1.0) ** 1.5


def heavy_drop(random):
    """Una gota gruesa que cae de un alero: más grave y más larga."""
    length = int(RATE * random.uniform(0.04, 0.08))
    t = np.arange(length) / RATE
    f0 = random.uniform(700, 1400)
    return np.sin(2 * np.pi * f0 * (t + 6 * t**2)) * np.exp(-t / (length / RATE / 4))


def crackle(random):
    length = int(RATE * random.uniform(0.002, 0.02))
    t = np.arange(length) / RATE
    burst = random.standard_normal(length) * np.exp(-t / (length / RATE / 5))
    return burst * random.uniform(0.3, 1.0) ** 2


def click(random):
    """Un chasquido seco de la leña: muy corto."""
    length = int(RATE * random.uniform(0.0005, 0.004))
    t = np.arange(length) / RATE
    return random.standard_normal(length) * np.exp(-t / (length / RATE / 4)) * random.uniform(0.2, 1.0) ** 2


def crackle_cluster(random):
    """La leña crepita a rachas: unos pocos chasquidos separados."""
    span = random.uniform(0.04, 0.25)
    length = int(RATE * (span + 0.01))
    out = np.zeros(length)
    for _ in range(random.integers(2, 7)):
        snap = click(random)
        start = random.integers(0, length - len(snap))
        out[start:start + len(snap)] += snap
    return out * random.uniform(0.3, 1.0)


def wood_pop(random):
    """Un estallido de la leña: chasquido fuerte con un golpe grave."""
    length = int(RATE * 0.12)
    t = np.arange(length) / RATE
    thump = np.sin(2 * np.pi * random.uniform(160, 320) * t) * np.exp(-t / 0.02)
    snap = random.standard_normal(length) * np.exp(-t / 0.004)
    return snap + thump * 0.8


def thunder(random):
    length = int(RATE * random.uniform(4, 7))
    t = np.arange(length) / RATE
    noise = random.standard_normal(length)
    spectrum = np.fft.rfft(noise)
    f = np.fft.rfftfreq(length, 1 / RATE)
    spectrum *= 1 / np.sqrt(1 + (np.maximum(f, 1) / random.uniform(90, 160)) ** 6)
    rumble = np.fft.irfft(spectrum, n=length)
    attack = np.minimum(1, t / random.uniform(0.3, 0.8))
    rolls = 0.6 + 0.4 * np.sin(2 * np.pi * random.uniform(0.6, 1.4) * t) ** 2
    return normalize(rumble) * attack * np.exp(-t / random.uniform(1.2, 2.2)) * rolls * 0.9


def drop(random):
    length = int(RATE * random.uniform(0.004, 0.012))
    t = np.arange(length) / RATE
    tone = np.sin(2 * np.pi * random.uniform(1500, 4500) * t)
    return tone * np.exp(-t / (length / RATE / 4)) * random.uniform(0.2, 1.0)


def breaker(random):
    """Una ola: sube grave, rompe con espuma brillante y se retira siseando."""
    rise, fizz = random.uniform(1.8, 2.8), random.uniform(3.5, 5.0)
    length = int(RATE * (rise + fizz))
    t = np.arange(length) / RATE
    noise = random.standard_normal(length)
    spectrum = np.fft.rfft(noise)
    f = np.maximum(np.fft.rfftfreq(length, 1 / RATE), 1)
    body = np.fft.irfft(spectrum / np.sqrt(1 + (f / 900) ** 4) / np.sqrt(1 + (120 / f) ** 4), n=length)
    foam = np.fft.irfft(spectrum / np.sqrt(1 + (1500 / f) ** 4) / np.sqrt(1 + (f / 5000) ** 4), n=length)
    build = np.clip(t / rise, 0, 1) ** 2.5
    after = np.clip(t - rise, 0, None)
    crash = np.where(t < rise, build, np.exp(-after / 0.7))
    retreat = np.where(t < rise, 0, (1 - np.exp(-after / 0.15)) * np.exp(-after / (fizz / 2.5)))
    # Se apaga del todo antes de terminar, sin corte.
    fade = np.clip((length / RATE - t) / 1.5, 0, 1)
    wave = normalize(body) * crash + normalize(foam) * (crash * 0.3 + retreat * 0.4)
    return wave * fade * random.uniform(0.7, 1.0)


def cricket(pitch, chirps, pulses, seed):
    """Un grillo que canta a ritmo fijo: [chirps] cantos en 30 s, de
    [pulses] pulsos cada uno; a veces se salta uno."""
    random = rng(seed)
    out = np.zeros(N)
    gap = 1 / 30
    pulse_len = int(RATE * gap * 0.6)
    tp = np.arange(pulse_len) / RATE
    pulse = np.sin(2 * np.pi * pitch * tp) * np.sin(np.pi * tp / (gap * 0.6))
    offset = random.uniform(0, N / chirps)
    for c in range(chirps):
        if random.uniform() < 0.12:
            continue
        start = int(offset + c * N / chirps + random.normal(0, RATE * 0.01))
        for p in range(pulses):
            idx = (start + int(p * gap * RATE) + np.arange(pulse_len)) % N
            out[idx] += pulse * random.uniform(0.8, 1.0)
    return out


def resonance(seed, center, width):
    """Ruido en una banda estrecha: suena como un silbido con tono."""
    gain = np.exp(-0.5 * ((FREQS - center) / width) ** 2)
    return normalize(shaped(rng(seed).standard_normal(N), gain))


# Los ocho sonidos, en el orden de 04.1. Cada uno se distingue por algo que
# el altavoz del teléfono sí reproduce (pocos graves): un ritmo o un tono
# propio, no solo el color del ruido.

def rain():
    # Gotas sueltas que se oyen una a una sobre un siseo suave.
    hiss = colored(11, -0.6, low=900, high=9000) * envelope(13, 0.08, 0.2)
    patter = scatter(12, 5000, raindrop)
    eaves = scatter(14, 70, heavy_drop)
    return hiss * 0.3 + normalize(patter) + normalize(eaves) * 0.35


def waves():
    # Cuatro olas distintas, casi en silencio entre una y otra.
    sea = colored(21, -1.0, low=200, high=3000) * 0.06
    surf = np.zeros(N)
    random = rng(22)
    for i in range(4):
        event = breaker(random)
        start = int((i * 7.5 + random.uniform(-0.8, 0.8)) * RATE) % N
        idx = (start + np.arange(len(event))) % N
        np.add.at(surf, idx, event)
    return sea + normalize(surf)


def fan():
    # Constante, sin cambios de volumen: aire medio, batido de aspas y el
    # zumbido del motor.
    air = colored(31, -1.0, low=250, high=3500) + resonance(32, 650, 180) * 0.5
    t = np.arange(N) / RATE
    blades = 1 + 0.35 * np.sin(2 * np.pi * 18 * t)
    whine = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((240, 1.0), (480, 0.6), (720, 0.35), (1200, 0.15)))
    return normalize(air) * blades + normalize(whine) * 0.22


def brown_noise():
    # El más oscuro: sin agudos, un rumor sordo y continuo.
    return colored(41, -2.0, low=30, high=1000)


def wind():
    # Rachas que silban con tono y calmas casi en silencio.
    gust = envelope(52, 0.07, 0.95) ** 1.6
    body = colored(51, -1.5, low=150, high=1500) * gust
    howls = sum(resonance(53 + i, c, w) * envelope(60 + i, 0.1, 0.9) ** 2 * a
                for i, (c, w, a) in enumerate(((380, 25, 1.0), (560, 30, 0.8), (820, 40, 0.6))))
    whistle = resonance(57, 1400, 60) * gust**3 * 0.5
    return body + howls * gust * 0.9 + whistle


def fireplace():
    # Chasquidos a rachas y algún estallido sobre un fuego bajo.
    flicker = envelope(62, 0.5, 0.5)
    roar = colored(61, -2.0, low=40, high=600) * flicker * 0.3
    flames = colored(67, -1.2, low=250, high=1600) * flicker * 0.22
    clusters = scatter(63, 260, crackle_cluster) + scatter(68, 500, click) * 0.4
    pops = scatter(64, 14, wood_pop)
    sap = colored(65, 0.0, low=3000, high=8000) * envelope(66, 0.15, 0.9) ** 3 * 0.04
    return roar + flames + normalize(shaped(clusters, band(700, 6000))) * 0.9 + normalize(pops) * 0.5 + sap


def storm():
    hiss = colored(71, -1.0, low=250, high=6000) * envelope(72, 0.1, 0.3)
    patter = scatter(73, 14000, drop)
    rumbles = scatter(74, 3, thunder, spread=0.6)
    return hiss + normalize(patter) * 0.3 + normalize(rumbles) * 0.9


def crickets():
    # Tres grillos que cantan a ritmo fijo, cada uno en su tono.
    night = colored(81, -1.0, low=300, high=4000) * 0.04
    singers = (cricket(4400, 30, 3, 82) + cricket(4900, 36, 4, 83) * 0.6 + cricket(3800, 24, 3, 84) * 0.45)
    return night + normalize(singers)


SOUNDS = {
    "rain": rain,
    "waves": waves,
    "fan": fan,
    "brown_noise": brown_noise,
    "wind": wind,
    "fireplace": fireplace,
    "storm": storm,
    "crickets": crickets,
}


def write(name, signal):
    OUT.mkdir(parents=True, exist_ok=True)
    pcm = (finish(signal) * 32767).astype("<i2")
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / f"{name}.wav"
        with wave.open(str(source), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(source), "-c:a", "libopus", "-b:a", "64k",
             "-map_metadata", "-1", str(OUT / f"{name}.ogg")],
            check=True,
        )


if __name__ == "__main__":
    for sound_name, build in SOUNDS.items():
        write(sound_name, build())
        print(sound_name)
