"""Genera el sonido del temporizador de cocina (WAV mono, 22 050 Hz, 16 bits).

Es un sonido propio, sintetizado aquí: no hay archivos de terceros ni
licencias que cumplir. Dura unos segundos y está pensado para sonar en bucle
hasta que alguien lo para: dos golpes de campanilla de cocina y una pausa.

    python3 tool/generate_sounds.py
"""

import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(freq, start, length, decay, partials=((1, 1.0),)):
    """Una nota con armónicos y caída exponencial, como lista de muestras."""
    n = int(length * RATE)
    samples = []
    for i in range(n):
        t = i / RATE
        envelope = math.exp(-t / decay) * min(1.0, t / 0.005)
        value = sum(amp * math.sin(2 * math.pi * freq * mult * t) for mult, amp in partials)
        samples.append(value * envelope)
    return start, samples


def render(notes, total):
    buffer = [0.0] * int(total * RATE)
    for start, samples in notes:
        offset = int(start * RATE)
        for i, value in enumerate(samples):
            if offset + i < len(buffer):
                buffer[offset + i] += value
    peak = max(abs(v) for v in buffer) or 1.0
    return [v / peak * 0.85 for v in buffer]


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in samples))


def kitchen():
    # Campanilla de temporizador: dos golpes agudos y brillantes, y silencio.
    partials = ((1, 1.0), (2.0, 0.35), (3.01, 0.15), (4.2, 0.06))
    notes = [tone(1318.5, 0.0, 0.6, 0.18, partials), tone(1318.5, 0.3, 0.6, 0.18, partials)]
    return render(notes, 1.6)


if __name__ == "__main__":
    write("kitchen", kitchen())
    for path in sorted(OUT.glob("*.wav")):
        print(path.name, path.stat().st_size // 1024, "KB")
