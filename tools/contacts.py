"""Render original mono material sounds. Run from the project root using NumPy."""
from pathlib import Path
import wave
import numpy as np

SR=48000
rng=np.random.default_rng(1873)
out=Path('art/sound')
out.mkdir(parents=True, exist_ok=True)

def render(name, material, duration):
    t=np.arange(round(SR*duration))/SR
    mix=np.zeros_like(t)
    def noise(low, high):
        hz=np.fft.rfftfreq(len(t),1/SR)
        curve=np.exp(-(hz/high)**2)*(1-np.exp(-(hz/low)**4))
        source=np.fft.rfft(rng.normal(size=len(t)))
        field=np.fft.irfft(source*curve,n=len(t))
        return field/np.std(field)
    def hit(src, start, gain, decay, attack=.0004):
        u=(t-start).clip(min=0.)
        mix[:]+=gain*src*(1-np.exp(-u/attack))*np.exp(-u/decay)
    def mode(start, hz, gain, decay, drift=0):
        u=(t-start).clip(min=0.)
        wave=np.sin(np.pi*2*(hz*u+drift*.012*(1-np.exp(-u/.012))))
        hit(wave,start,gain,decay,.00018)
    crack=noise(1750,14500)
    rock=noise(194,3100)
    thud=noise(60,274)
    air=noise(1430,7900)
    def grains(count, level, length, base):
        for i in range(count):
            start=.006+rng.uniform(0.,1.)**1.95*length
            f=base*rng.uniform(.61,1.71)
            amp=level*rng.uniform(.25,1.)*(1-start/(length+.08))**.45
            hit(air,start,amp,.008*rng.uniform(.4,2.1))
            mode(start,f,amp,.014*rng.uniform(.7,1.7))
            mode(start,f*1.72,amp*.61,.013)
    if material in ('stone','cement','steel','marble'):
        k=rng.uniform(.91,1.10)
        hit(crack,0,1.42,.005,.00009)
        hit(rock,.002,.83,.034)
        hit(thud,.003,.82,.055,.0016)
        mode(.002,98*k,1.04,.066,152)
        if material=='steel':
            for freq,amp,dec in [(284,.55,.16),(491,.51,.23),(1209,.64,.19),(2016,.31,.14),(3733,.19,.09)]:
                mode(.001,freq*k,amp,dec)
            hit(air,.014,.61,.039)
        elif material=='cement':
            hit(thud,.009,1.03,.099)
            hit(rock,.007,.57,.093)
            grains(15,.29,.34,940)
        else:
            mode(.001,465*k,.65,.063)
            mode(.003,1170*k,.46,.033)
            if material=='marble':
                mode(.002,1890*k,.47,.066)
                mode(.005,2490*k,.32,.073)
            grains(23,.41,.38,2580 if material=='marble' else 1930)
        # Sparse early reflections. The runtime bus supplies the late hall tail.
        dry=mix.copy()
        for d,level in [(.028,.24),(.054,.16),(.093,.095)]:
            samples=int(SR*d)
            mix[samples:]+=dry[:-samples]*level
    elif material in ('release','snap'):
        scale=.44 if material=='snap' else 1.
        for delay,vol in [(0,.8),(.014,.56),(.061,.34),(.094,.32)]:
            hit(crack,delay*scale,vol,.006)
            hit(rock,delay*scale,vol,.028)
            mode(delay*scale,358/scale,.41,.041)
        hit(thud,.004,.52,.064)
        grains(27,.31,.39*scale,2290)
        if material=='release': hit(rock,.031,.23,.165,.031)
    elif material=='impact_low':
        hit(thud,.001,1.28,.071)
        hit(rock,.001,.79,.023)
        hit(crack,0,.54,.0031)
        mode(.002,59.,1.1,.089,93.)
        mode(.013,107.,.56,.058,33.)
        hit(air,.021,.12,.038)
    elif material=='chord':
        for d,f in [(0,1678.),(.064,2181.),(.139,3312.),(.215,2760.)]:
            mode(d,f,.8,.23)
            mode(d,f*1.76,.22,.21)
            hit(air,d,.34,.009)
        mode(.022,631.,.31,.27)
    elif material=='sizzle':
        hit(air,.018,1.19,.47,.024)
        hit(rock,.021,.61,.29,.033)
        for i in range(57):
            d=rng.random()**1.8*1.21
            hit(crack,d,1.38*(1.-d*.67),.003,.0001)
            mode(d,rng.uniform(490,3200),.38,.014)
    elif material=='tinkle':
        for i in range(54):
            d=rng.random()**1.5*1.18
            pitch=rng.uniform(1400.,5620.)
            mode(d,pitch,.61*(1.-d*.7),.063)
            mode(d,pitch*1.56,.31*(1.-d*.7),.031)
            hit(air,d,.38,.009)
        hit(rock,0,.52,.085)
    elif material=='nova':
        hit(thud,.001,2.14,.28)
        mode(.003,48,1.08,.32,182)
        hit(air,.002,.91,.27)
        hit(rock,.006,1.214,.38)
        grains(58,.45,1.32,1180)
    elif material=='short':
        for d,v in [(0,1.),(.118,.64),(.29,.48)]:
            hit(crack,d,v,.026,.00009)
            hit(air,d,v*.7,.041)
            hit(rock,d,v*.93,.019)
            mode(d,131.,v,.048,365)
            for i in range(7):
                hit(crack,d+rng.random()*.069,.78*v,.0018,.00012)
        grains(31,.29,.71,4320)
    elif material=='clatter':
        for d,v in [(0,1.),(.038,.57),(.103,.34),(.159,.22)]:
            hit(rock,d,v,.013)
            mode(d,1310,v,.021)
            mode(d,2893,.55*v,.018)
    elif material in ('bisect','crash'):
        # Body, sharp seam failure followed by staggered debris contacts.
        hit(thud,0,1.17,.126)
        hit(rock,.004,1.12,.075)
        hit(crack,.008,1.54,.014)
        mode(.004,76,1.36,.16,99)
        mode(.001,247,.7,.089)
        large=material=='crash'
        for i in range(10 if large else 4):
            d=rng.uniform(.015,.39)**1.39
            v=rng.uniform(.5,1.03)
            mode(d,rng.uniform(283,710),v,.046)
            hit(air,d,v*.82,.023,.0003)
            hit(rock,d,v,.034)
        grains(64 if large else 29,.42,.98,2080)
        hit(rock,.085,.24,.21,.062)
    mix=np.tanh(.94*mix)
    mix*=.93/max(.001,max(abs(mix)))
    mix[-2048:]*=np.linspace(1.,0.,2048)
    # Consume the old random sequence for chord and impact_low. The new
    # recording-based Nova is rendered separately by reports.py.
    if name == 'nova': return
    with wave.open(str(out/(name+'.wav')),'wb') as f:
        f.setparams((1,2,SR,len(t),'NONE','NONE'))
        f.writeframes((mix*32767.).astype('<i2').tobytes())

for mat in ['stone','cement','steel','marble']:
    for variant in range(3): render(mat+str(variant),mat,1.)
for mat in ['release','snap','clatter','bisect','crash']: render(mat,mat,1.48 if mat in ['bisect','crash'] else .91)

render('short','short',1.04)
for f in ['tinkle','sizzle','nova','chord']: render(f,f,1.78)
render('impact_low','impact_low',.48)
