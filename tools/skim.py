"""Short spatial cue for Lunacy Lobby. Original synthesis, no recordings."""
from math import sin, tau, exp, tanh
from pathlib import Path
from random import Random
from struct import pack
import wave

def render():
    hz = 48000
    rng = Random(6618)
    phase = rough = air = 0.0
    data = []
    for i in range(round(hz * .38)):
        t = i / hz
        noise = rng.uniform(-1, 1)
        rough += (noise - rough) * .28
        air += (rough - air) * .16
        phase += tau * (860 + 1780 * exp(-t * 15) + 52 * sin(t * 47) + 100 * rough) / hz
        whisk = (.36 * sin(phase) + .09 * sin(1.91 * phase) + .55 * (rough - air))
        whisk *= (1 - exp(-t * 54)) * exp(-t * 15)
        ring = sum(sin(tau * t * f) for f in (2821, 3807, 5940))
        grit = exp(-t * 122) * (noise - rough + .16 * ring)
        value = tanh((whisk + grit) * 2.2) * min(1., i / 37., (.38 - t) * 50)
        data.append(round(value * 28200))
    with wave.open(str(Path(__file__).resolve().parents[1] / 'art/sound/skim.wav'), 'wb') as sound:
        sound.setparams((1, 2, hz, len(data), 'NONE', ''))
        sound.writeframes(pack('<%dh' % len(data), *data))

if __name__ == '__main__':
    render()
