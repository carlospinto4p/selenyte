"""Makes every sound of Selenyte and its demo, as WAV files.

uv run --no-project python scripts/make_sounds.py, then import them with
godot --headless --path . --import
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent


def tone(start, end, seconds, decay, overtones=((1.0, 1.0),)):
    """A note that slides from one pitch to another, in Hz, and fades."""
    samples, phase = [], 0.0
    count = int(seconds * RATE)
    for index in range(count):
        part = index / count
        phase += math.tau * (start + (end - start) * part) / RATE
        level = math.exp(-decay * index / RATE)
        samples.append(
            level * sum(size * math.sin(phase * ratio) for ratio, size in overtones)
        )
    return samples


def noise(seconds, decay, smooth):
    """A dull hiss that fades. The nearer `smooth` is to 1, the duller."""
    source = random.Random(1)
    samples, value = [], 0.0
    for index in range(int(seconds * RATE)):
        value = smooth * value + (1.0 - smooth) * source.uniform(-1.0, 1.0)
        samples.append(value * math.exp(-decay * index / RATE))
    return samples


def mix(*parts):
    """Adds sounds together. Each part is (when it starts, how loud, samples)."""
    result = [0.0] * max(int(at * RATE) + len(samples) for at, _, samples in parts)
    for at, level, samples in parts:
        top = max(map(abs, samples))
        for index, sample in enumerate(samples, int(at * RATE)):
            result[index] += level * sample / top
    return result


def save(path, peak, samples):
    """Writes a sound whose loudest point is `peak`, with no click at its ends."""
    scale = peak / max(map(abs, samples))
    edge = int(0.003 * RATE)
    last = len(samples) - 1
    data = b"".join(
        struct.pack(
            "<h", int(32767 * scale * sample * min(1.0, i / edge, (last - i) / edge))
        )
        for i, sample in enumerate(samples)
    )
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)


def notes(pitches, gap, seconds, decay):
    return mix(
        *(
            (i * gap, 1.0, tone(p, p, seconds, decay, BELL))
            for i, p in enumerate(pitches)
        )
    )


BELL = ((1.0, 1.0), (2.0, 0.35), (3.01, 0.15))

SHARED = "addons/selenyte/sounds/"
save(
    SHARED + "step.wav",
    0.35,
    mix((0, 1.0, noise(0.09, 55, 0.93)), (0, 0.5, tone(110, 70, 0.09, 50))),
)
save(SHARED + "jump.wav", 0.3, tone(260, 560, 0.16, 14, ((1.0, 1.0), (2.0, 0.2))))
save(
    SHARED + "land.wav",
    0.55,
    mix((0, 1.0, tone(130, 50, 0.2, 20)), (0, 0.6, noise(0.12, 35, 0.93))),
)
save(
    SHARED + "swing.wav",
    0.3,
    [
        sample * math.sin(math.pi * index / (0.14 * RATE))
        for index, sample in enumerate(noise(0.14, 4, 0.8))
    ],
)
save(
    SHARED + "roll.wav",
    0.35,
    mix((0, 0.6, noise(0.3, 9, 0.93)), (0.18, 1.0, noise(0.25, 16, 0.96))),
)
save(
    SHARED + "hit.wav",
    0.6,
    mix((0, 1.0, tone(190, 70, 0.14, 26)), (0, 0.8, noise(0.08, 50, 0.75))),
)
save(
    SHARED + "down.wav",
    0.6,
    mix(
        (0, 1.0, tone(190, 60, 0.18, 20)),
        (0, 0.7, noise(0.1, 40, 0.75)),
        (0.55, 0.8, tone(90, 40, 0.25, 16)),
    ),
)
save(
    SHARED + "switch.wav",
    0.5,
    mix((0, 1.0, tone(420, 300, 0.05, 50)), (0.07, 1.0, tone(640, 600, 0.12, 25))),
)
save(
    SHARED + "door.wav",
    0.45,
    mix((0, 0.8, noise(0.9, 2.5, 0.97)), (0, 0.5, tone(70, 95, 0.9, 2.5))),
)
save(SHARED + "checkpoint.wav", 0.4, notes((659, 988), 0.1, 0.7, 5))
save(SHARED + "pickup.wav", 0.4, notes((587, 880, 1175), 0.06, 0.5, 8))
save(SHARED + "heal.wav", 0.4, notes((440, 554, 659), 0.09, 0.8, 5))
save(
    SHARED + "slam.wav",
    0.7,
    mix(
        (0, 1.0, tone(120, 35, 0.4, 10)),
        (0, 0.6, noise(0.25, 16, 0.85)),
        (0, 0.25, tone(1900, 1850, 0.5, 9, BELL)),
    ),
)
save(
    SHARED + "cast.wav",
    0.4,
    mix((0, 1.0, noise(0.4, 8, 0.9)), (0, 0.4, tone(180, 420, 0.3, 9))),
)
save(
    SHARED + "blast.wav",
    0.6,
    mix((0, 1.0, noise(0.5, 9, 0.95)), (0, 0.8, tone(140, 40, 0.4, 11))),
)
save(SHARED + "level_up.wav", 0.45, notes((523, 659, 784, 1047), 0.08, 0.9, 4))
save(SHARED + "click.wav", 0.3, tone(900, 700, 0.05, 70))

DEMO = "demo/sounds/"
save(DEMO + "crystal.wav", 0.4, notes((988, 1319), 0.07, 0.5, 8))
save(DEMO + "exit.wav", 0.45, notes((392, 494, 587, 784), 0.09, 0.9, 4))
save(DEMO + "win.wav", 0.5, notes((523, 659, 784, 1047, 1319), 0.12, 1.0, 3.5))
save(DEMO + "lose.wav", 0.45, notes((392, 330, 262), 0.2, 0.8, 4.5))
save(DEMO + "fall.wav", 0.35, tone(620, 140, 0.45, 4, ((1.0, 1.0), (2.0, 0.2))))
save(DEMO + "tick.wav", 0.3, tone(1050, 1050, 0.05, 60))
