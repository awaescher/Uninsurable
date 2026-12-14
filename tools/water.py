"""Rebuild Lunacy Lobby's three pool sounds from noise and bubble resonances."""
import math
from pathlib import Path
import random
import struct
import wave

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "art/sound"


def water(name, seconds, size, seed):
    rng = random.Random(seed)
    mix = [0.] * int(seconds * RATE)
    # Displaced water, whitewater, and short splashes breaking the surface.
    for layer in range(9 + int(22 * size)):
        start = 0 if layer < 2 else int(RATE * rng.random()**1.8 * seconds * .59)
        rise = RATE * (.006 if layer < 2 else rng.uniform(.002, .022))
        life = RATE * seconds * (.17 if layer < 2 else rng.uniform(.013, .073))
        cutoff = (155 / size if layer == 0 else 1460 / size if layer == 1
                  else rng.uniform(350, 4700))
        c = 1 - math.exp(-math.tau * cutoff / RATE)
        amp = (2.7 * math.sqrt(size) if layer == 0 else .7 if layer == 1 else rng.uniform(.058, .28))
        lo = dc = 0.
        for n in range(min(len(mix)-start, int(8 * life))):
            lo += c * (rng.uniform(-1, 1) - lo)
            dc += c * .17 * (lo - dc)
            mix[start+n] += amp * (lo-dc) * min(1., n/rise) * math.exp(-n/life)
    for _ in range(int(290 * seconds)):
        start = int(RATE * seconds * rng.random()**1.35 * .87)
        f = math.exp(rng.uniform(math.log(340), math.log(5650))) / size**.42
        amp = rng.uniform(.006, .061) * (1.-start/len(mix))**.45
        life = RATE * rng.uniform(.002, .016)
        for n in range(min(len(mix)-start, int(8*life))):
            t = n / life
            mix[start+n] += amp * math.sin(math.tau*f*n/RATE*(1.+.081*t)) * t * math.exp(-t)
    peak = max(map(abs, mix))
    with wave.open(str(OUT / (name+".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        stream.writeframes(b"".join(struct.pack("<h", int(30600*math.tanh(1.63*v/peak)
                          * min(1., (len(mix)-i)/1500.))) for i, v in enumerate(mix)))


if __name__ == "__main__":
    water("wade", .46, .54, 300)
    water("splash", .81, .94, 301)
    water("surge", 1.87, 2.44, 302)
