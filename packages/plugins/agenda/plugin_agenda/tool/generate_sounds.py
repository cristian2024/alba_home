"""Genera el sonido de los avisos de la agenda (WAV mono, 22 050 Hz, 16 bits).

Es un sonido propio, sintetizado aquí: no hay archivos de terceros ni
licencias que cumplir. Es más suave que la alarma y que la cocina: tres notas
graves que suben despacio y una pausa larga, para sonar en bucle como mucho un
minuto.

    python3 tool/generate_sounds.py
"""

import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(freq, start, length, decay):
    """Una nota redonda: ataque lento, pocos armónicos y caída exponencial."""
    samples = []
    for i in range(int(length * RATE)):
        t = i / RATE
        envelope = math.exp(-t / decay) * min(1.0, t / 0.03)
        value = math.sin(2 * math.pi * freq * t) + 0.18 * math.sin(4 * math.pi * freq * t)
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
    return [v / peak * 0.6 for v in buffer]


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in samples))


if __name__ == "__main__":
    write("agenda", render([tone(523.25, 0.0, 1.8, 0.5), tone(659.25, 0.28, 1.8, 0.5), tone(783.99, 0.56, 2.2, 0.7)], 5.0))
    for path in sorted(OUT.glob("*.wav")):
        print(path.name, path.stat().st_size // 1024, "KB")
