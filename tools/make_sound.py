"""Render the estate's original ambience and interface sounds with the standard library."""
from array import array
from math import cos, exp, pi, sin
from pathlib import Path
from random import Random
import wave


RATE = 22050
OUTPUT = Path(__file__).resolve().parents[1] / "game" / "art" / "audio"


def write(name, duration, sample):
    output = array("h")
    for index in range(round(duration * RATE)):
        t = index / RATE
        fade = min(1.0, t * 60, (duration - t) * 60)
        output.append(round(30000 * max(-1.0, min(1.0, sample(t) * fade))))
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(output.tobytes())


def tone(hz, t):
    return sin(2 * pi * hz * t)


def rooms(inside):
    rng = Random(7 if inside else 11)
    low = 0.0
    slow = 0.0
    def render(t):
        nonlocal low, slow
        white = rng.uniform(-1, 1)
        low = low * 0.89 + white * 0.11
        slow = slow * 0.993 + white * 0.007
        if inside:
            return 0.13 * low + 0.028 * tone(98, t) + 0.012 * tone(147, t) + 0.09 * slow
        wash = 0.78 + 0.17 * cos(t * pi / 6)
        rain = (0.24 * low + 0.065 * white + 0.52 * slow) * wash
        rail = (0.035 * tone(73.42, t) + 0.016 * tone(110, t)) * (0.5 - 0.5 * cos(t * pi / 6))
        return rain + rail
    return render


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    write("street", 12, rooms(False))
    write("room", 8, rooms(True))
    write("scan", 0.34, lambda t: 0.25 * tone(740 if t < 0.13 else 988, t)
          * exp(-12 * (t if t < 0.13 else t-0.13)))
    write("pin", 0.22, lambda t: (0.22 * tone(1046, t) + 0.09 * tone(1396, t)) * exp(-23*t))
    noise = Random(18)
    write("gate", 1.36, lambda t: (0.2 * noise.uniform(-1, 1) + 0.28 * tone(88 + 8*t, t))
          * (0.18 + 0.82 * abs(tone(7, t))) * exp(-2*t) + 0.19 * tone(58, t) * exp(-13*abs(t-1.14)))
