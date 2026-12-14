"""Render Lunacy Lobby's 48 kHz close and spatial effects from the CC0 archive.

python3 tools/reports.py /path/to/foley060
Needs numpy, scipy. Source IDs refer to <id>P.wav. See CREDITS.md.
"""
from functools import lru_cache
from pathlib import Path
import sys
import warnings

import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 48000
OUT = Path(__file__).resolve().parents[1] / 'art' / 'sound'
# Attack takes, backing take, speed, low centre, sustain, brightness, length.
# The same family is used in both hands. Never select by inventory index.
BANK = {
    'argos': ('A_42 D_32 H_21 C_28', 'E_25', .93, 79, .10, 1.17, 1.12),
    'wespe': ('C_28 G_31 V_27 T_27', 'D_32', 1.06, 95, .058, 1.25, .55),
    'aureus': ('F_47 L_23 R_35 A_42', 'N_30', .84, 71, .125, 1.36, 1.33),
    'adler': ('B_24 M_21 U_14 D_32', 'W_29', .78, 64, .152, 1.03, 1.63),
    'komet': ('I_22 E_25 G_31 L_23', 'B_24', .91, 83, .079, 1.20, .84),
    'donner': ('O_17 N_26 K_22 O_21', 'M_26', .68, 51, .206, .97, 1.80),
    'storm': ('N_30 K_22 O_21 N_26', 'L_17', .79, 59, .168, .98, 1.92),
    'kurier': ('U_14 X_39 M_21 I_22', 'B_24', .73, 56, .182, 1.32, 1.74),
    'titan': ('W_29 B_24 R_35 E_25', 'N_26', .74, 60, .112, 1.14, 1.07),
    'zyklon': ('P_30 H_21 C_28 G_31', 'O_17', .86, 74, .049, .91, .39),
    'report': ('D_24 B_16 I_17 W_24 E_18 L_17', 'K_22', .93, 89, .089, .88, .84),
    'nova': ('M_26', 'W_29', .54, 46, .295, .76, 2.45),
}
SPACE = ['D_24', 'B_16', 'I_17', 'W_24', 'E_18']


def band(x, lo, hi):
    return signal.sosfilt(signal.butter(2, (lo, hi), 'bandpass', fs=RATE, output='sos'), x, axis=0)


def unit(x, seconds):
    return x / max(1e-8, np.mean(x[:round(seconds*RATE)]**2)**.5)


def later(x, ms):
    n = round(.001*ms*RATE)
    y = np.zeros_like(x)
    y[n:] = x[:-n]
    return y


def render(folder):
    @lru_cache(None)
    def read(key):
        path = next((folder/'Prepared SFX Library').glob('*/'+key+'P.wav'))
        with warnings.catch_warnings():
            warnings.simplefilter('ignore', wavfile.WavFileWarning)
            sr, x = wavfile.read(path)
        # Keep the first transient and its own room. Discard subsequent events.
        start = np.argmax(abs(x.astype(float)).max(axis=1) > abs(x.astype(float)).max()*.14)
        return sr, x[start-192:start+sr].astype(float)/2**31

    def take(key, speed, t):
        sr, a = read(key)
        positions = sr*speed*t[:, 0]
        return np.column_stack([np.interp(positions, np.arange(len(ch)), ch, right=0) for ch in a.T])

    for number, (family, settings) in enumerate(BANK.items()):
        names, backing, speed, centre, sustain, snap, length = settings
        for i, key in enumerate(names.split()):
            rng = np.random.default_rng(6600+number*10+i)
            t = np.arange(round(length*RATE))[:, None]/RATE
            pitch = speed * rng.uniform(.965, 1.035)
            a = take(key, pitch, t)
            b = take(backing, pitch*.74, t)
            # Tight stereo front with some uncompressed leading edge.
            direct = .71*a.mean(axis=1, keepdims=True)+.29*a
            bite = unit(band(direct, 1100, 14400), .019)
            chest = unit(band(direct, 190, 2100), .039)
            weight = unit(band(b.mean(axis=1, keepdims=True), 73, 720), .064)
            dry = (1.37*snap*bite + .59*chest)*np.exp(-t/.059)
            dry += later(weight, rng.uniform(4.5, 9.5))*.78*np.exp(-t/sustain)
            # A broad, non-periodic low end with a short initial push and
            # second harmonic. Keep low frequencies centred even on headphones.
            hz = centre*rng.uniform(.96, 1.04)
            noise = unit(band(rng.normal(size=t.shape), .63*hz, 2.3*hz), .22)
            phase = 2*np.pi*(hz*.82*t+.82*(1-np.exp(-82*t)))
            low = noise*.81 + np.sin(phase)*1.18 + .4*np.sin(phase*2)
            rumble = np.tanh(low*.97) * (1-np.exp(-t*630)) * np.exp(-t/sustain)
            # Real diffuse field underneath the direct sound. Width and
            # irregular return times prevent a periodic echo in rapid bursts.
            far = take(SPACE[(i+number)%len(SPACE)], pitch*.89, t)
            room = unit(band(far, 82, 7900), .105)
            body = unit(band(b, 132, 3900), .067)
            slap = np.tanh(.87*dry)
            air = np.zeros_like(a)
            for ms, level in [(10, .33), (17, .30), (26, .27), (42, .18), (59, .15), (87, .11), (131, .09)]:
                delay = ms*rng.uniform(.79, 1.18)*(.62+2.6*sustain)
                air += later(slap, delay)*[level, level*.19]
                air += later(slap[:, ::-1], delay+rng.uniform(3.,11.))*[level*.21, level]
            early = band(air, 117, 9300) + .21*later(np.tanh(body), 15.)
            diffuse = .42*later(np.tanh(room*.82), 13.)*np.exp(-t/(length*.39))
            # Convolve the recorded bark with a decaying, decorrelated
            # response. Longer, softer reflections are added per map in Godot.
            impulse = rng.normal(size=a.shape)*np.exp(-6.3*t/length)
            impulse[:round(.04*RATE)] = 0
            impulse /= np.linalg.norm(impulse, axis=0)
            tail = signal.fftconvolve(band(slap, 95, 4900), impulse, axes=0)[:len(a)]
            wet = early + diffuse + tail*.81
            if family in ('titan', 'zyklon', 'wespe'):
                wet = early*.68 + diffuse*.63 + tail*.48
            if family in ('donner', 'storm'):
                wet += .31*later(np.tanh(band(body, 95, 850)), 38. if family=='donner' else 76.)
            if family in ('kurier', 'aureus'):
                wet += .33*later(band(slap, 620, 6800), 91. if family=='kurier' else 46.)
            if family == 'nova':
                wet += later(band(wet, 52, 1500), 85.)*.72
                rumble += .58*later(rumble, 101.)
            # Preserve upper-mid texture over the deep layer on small speakers.
            tear = unit(band(b, 850, 9700), .062)
            grit = .26*snap*np.tanh(tear*1.6)*np.exp(-t/(.055+sustain))
            y = .78*np.tanh(dry*1.07) + 1.39*rumble + wet*min(.95, sustain*4+.30) + grit
            y = np.tanh(y*1.46) + .19*np.tanh(bite*.91)*np.exp(-t*72)
            y = signal.sosfilt(signal.butter(2, 27, 'highpass',fs=RATE,output='sos'), y, axis=0)
            y *= np.clip((length-t)/.095, 0, 1)**2 * np.clip(t/.00045, 0, 1)
            if family == 'report':
                y = y.mean(axis=1)
            name = family if family=='nova' else family+str(i)
            wavfile.write(OUT/(name+'.wav'), RATE, np.round(y*(30400/abs(y).max())).astype('<i2'))


if __name__ == '__main__':
    render(Path(sys.argv[1]))
