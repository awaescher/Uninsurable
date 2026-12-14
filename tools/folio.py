"""Offline office Foley. Run with Python 3 to rebuild the three mono stems."""
from math import sin, tau, exp, tanh, pi
from random import Random
from pathlib import Path
import struct
import wave

SR = 48000
TARGET = Path(__file__).resolve().parents[1] / 'art/sound'


def make(key, count, duration, seed):
    rng = Random(seed)
    data = [0.0] * int(duration * SR)
    for k in range(count):
        start = int(SR * (k / count) ** 1.48 * duration * .69)
        amp = rng.uniform(.26, .92) * (1.-k/count) ** .68
        if key == 'veneer':
            pitch = rng.uniform(330, 3100) if k else 137
            decay = .064 if not k else rng.uniform(.004, .021)
        elif key == 'felt':
            pitch = rng.uniform(440, 1450)
            decay = rng.uniform(.002, .014)
        else:
            pitch = rng.uniform(950, 5570)
            decay = rng.uniform(.003, .017)
        env = 0.
        low = 0.
        for j in range(min(len(data) - start, int(decay * 6 * SR))):
            t = j / SR
            x = rng.uniform(-1, 1)
            low += .24*(x-low)
            env += .62*(x-env)
            band = env - low
            tone = sin(tau*pitch*t + .31*sin(72*t))
            grain = .53*band + .042*tone
            if key == 'veneer':
                grain = (.29*env + .28*tone if k else .82*tone) + .17*sin(2.84*tau*pitch*t)
            elif key == 'felt':
                grain = .91*low + .25*band + .054*tone
            data[start+j] += amp * grain * exp(-t / decay) * min(1.,t/.00014)
    peak = max(map(abs, data))
    out = b''.join(struct.pack('<h', int(tanh(x*1.95/peak)*30600)) for x in data)
    with wave.open(str(TARGET / (key+'.wav')), 'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', 'not compressed'))
        f.writeframes(out)


if __name__ == '__main__':
    make('folio', 137, .55, 121)
    make('felt', 123, .34, 122)
    make('veneer', 23, .42, 123)
