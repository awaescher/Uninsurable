"""Build the CC0 game mix (sources and attributions in CREDITS.md).
Use python3 tools/foley.py /path/to/extracted/packs [ffmpeg]. Requires NumPy and SciPy.
"""
from pathlib import Path
import math
import subprocess
import sys
import wave
import numpy as np

source = Path(sys.argv[1])
ffmpeg = next((arg for arg in sys.argv[2:] if not arg.startswith('--')), 'ffmpeg')
out = Path(__file__).resolve().parents[1] / 'art' / 'sound'
rate = 48000

def decode(path, channels=1):
    raw = subprocess.check_output([ffmpeg,'-loglevel','error','-i',str(path),
                                   '-ac',str(channels),'-ar',str(rate),'-f','f32le','-'])
    return np.frombuffer(raw,'<f4').reshape(-1,channels).astype(float)

def frames(t):
    return int(round(t*rate))

def eq(y, band):
    f = np.fft.rfftfreq(len(y),1/rate)
    boost = np.interp(f,*zip(*band))
    return np.fft.irfft(np.fft.rfft(y,axis=0)*boost[:,None],n=len(y),axis=0)

def fit(x,duration):
    n = frames(duration)
    res = np.zeros((n,x.shape[1]))
    res[:min(n,len(x))] = x[:n]
    return res

def trim(x,threshold=.09,pre=.003):
    mag = abs(x).max(1)
    return x[max(0,np.argmax(mag>threshold*mag.max())-frames(pre)):]

def stretch(x,pitch):
    t = np.arange(0,len(x)-1,pitch)
    return np.column_stack([np.interp(t,np.arange(len(y)),y) for y in x.T])

def gain(y):
    return y/max(abs(y).max(),1.e-6)

def delay(y,ms):
    n = frames(ms*.001)
    z = np.zeros_like(y)
    z[n:] = y[:-n]
    return z

def save(name,y,peak=.83):
    y = gain(y.copy())*peak
    fade = min(len(y)//5,frames(.093))
    y[-fade:]*=np.linspace(1.,0.,fade)[:,None]**2
    y[:24]*=np.linspace(0.,1.,24)[:,None]
    with wave.open(str(out/(name+'.wav')),'wb') as w:
        w.setparams((y.shape[1],2,rate,0,'NONE','NONE'))
        w.writeframes((y*32766).astype('<i2').tobytes())

def handling():
    # A short metal catch followed by a weighted seat. Use a separate cue
    # so menu buttons and switches retain their original, lighter feedback.
    raw=decode(source/'ShotgunSounds/Rack.mp3')
    for i in range(3):
        length=.355
        a=trim(raw[frames(.57):],.048,.001)
        catch=fit(stretch(a,.86+i*.059),length)
        ring=trim(decode(source/('bfh1_metal_hit_%02d.ogg'%(1+i))),.20,.001)
        ring=fit(stretch(ring,.72+i*.038),length)
        t=np.arange(len(catch))[:,None]/rate
        clank=eq(ring,[(0,0),(90,1.8),(280,1.51),(950,.84),(5200,.42),(13000,0)])
        body=eq(catch,[(0,0),(150,1.67),(520,1.32),(6200,.84),(15000,0)])
        y=gain(body)*np.exp(-t*11.)+.53*delay(gain(clank)*np.exp(-t*21.),56.+i*8.)
        save('handle'+str(i),np.tanh(2.4*y),.79)

if '--handling-only' in sys.argv:
    handling()
    sys.exit(0)

def debris_bank():
    """Mono close foley. Reflections and distance come from the game bus."""
    rng = np.random.default_rng(6200)

    def cut(family, index, pitch, length, threshold=.16):
        path=source/('bfh1_%s_%02d.ogg' % (family,index))
        x=trim(decode(path),threshold,.001)
        y=fit(stretch(x,pitch),length)
        return gain(eq(y,[(0,0),(48,.27),(110,1.21),(300,1.06),(950,.80),
                          (3000,1.03),(7600,.8),(11800,.43),(16400,.08),(24000,0)]))

    def thump(hz, seconds):
        t=np.arange(frames(seconds))[:,None]/rate
        low=eq(rng.normal(size=t.shape),[(0,0),(40,.13),(80,1),(190,.79),(370,.33),(850,0)])
        body=np.sin(math.tau*(hz*t+1.6*(1.-np.exp(-68*t))))
        return (.36*body+1.5*gain(low))*np.exp(-t*14.)*(1.-np.exp(-t*720.))

    for i in range(4):
        # A tiny leading tap and a pair of quieter skips on stone.
        a=cut('rock_falling',i+1,1.31+i*.047,.32)
        b=cut('rock_falling',i+6,1.17,.32)
        t=np.arange(len(a))[:,None]/rate
        skip=delay(b,46+14*i)*.48+delay(a,117+17*i)*.29
        save('pebble'+str(i),np.tanh(1.48*(a+skip)*np.exp(-t*8)),.78)
        # Long cascades are reserved for a group of fragments.
        a=cut('rock_falling',i+5,.84+i*.036,.79)
        b=cut('rock_breaking',1+i%3,1.01-i*.04,.79)
        c=cut('rock_falling',i+1,1.11,.79)
        save('scree'+str(i),np.tanh(1.28*(a+.58*delay(b,11)+.53*delay(c,86+i*24))),.82)
        a=cut('glass_falling',i+1,.91+i*.045,.62)
        b=cut('glass_hit',1+i%2,1.22-i*.065,.62)
        save('tinkle'+str(i),np.tanh(a*1.21+.46*b+.24*delay(a,71+i*13)),.78)
        a=cut('metal_falling',i+1,1.17-i*.061,.58)
        b=cut('metal_hit',i+1,1.02+i*.05,.58)
        save('clang'+str(i),np.tanh(.78*a+.87*b+.31*delay(b,68+21*i)),.76)
        # Crack, room-filling low register and a delayed cascade.
        a=cut('rock_breaking',1+i%3,.64+.034*i,1.16)
        b=cut('rock_hit',1,.84-.044*i,1.16)
        c=cut('rock_falling',i+6,.86+.04*i,1.16)
        pulse=thump(61+6*i,1.16)
        heavy=.91*a+.77*b+1.49*delay(pulse,6)+.61*delay(c,81+i*14)
        save('land'+str(i),np.tanh(1.7*heavy+.28*delay(heavy,64)),.91)
        # A separate, dry surface crack. Avoid replaying an entire rock
        # slide under every contact in a rapid sequence.
        t=np.arange(frames(.55))[:,None]/rate
        bite=cut('rock_breaking',1+i%3,1.19-.068*i,.55)
        grit=cut('rock_falling',i+2,1.36,.55)
        slap=cut('rock_hit',1,.93+.066*i,.55)
        y=(bite*1.39+slap*.94)*np.exp(-t*9)+delay(grit,39)*.48+thump(107-7*i,.55)
        save('strike'+str(i),np.tanh(1.8*y+.31*delay(y,53+4*i)),.87)

if '--reports-only' not in sys.argv:
    debris_bank()
if '--debris-only' in sys.argv:
    sys.exit(0)

import reports
reports.render(source)

if '--reports-only' in sys.argv:
    sys.exit(0)

def organic(file,duration,pitch=1.):
    y=trim(decode(source/file),.042,.002)
    y=fit(stretch(y,pitch),duration)
    y=eq(y,[(0,0),(42,.34),(100,1.35),(400,1.12),(2500,.91),(6500,.74),(16000,.24),(24000,0)])
    return gain(y)

def fracture(family,i,length,pitch=1.):
    return organic('bfh1_%s_%02d.ogg'%(family,i),length,pitch)

for i in range(6):
    foot='LR'[i%2]+str(1+i//2)
    heel=organic('Fantozzi-footsteps/flac/Fantozzi-Stone%s.flac'%foot,.51,.925)
    grit=organic('footsteps/gravel/%d.ogg'%i,.51,.93)
    rock=fracture('rock_falling',i+1,.51,1.1)
    save('tile'+str(i),np.tanh(1.34*heel+.19*delay(heel,39)+.086*delay(heel,68)),.74)
    save('slab'+str(i),np.tanh(heel*.9+.36*delay(rock,13)+.18*delay(heel,68)),.8)
    save('grit'+str(i),np.tanh(.51*heel+.98*delay(grit,8)+.39*delay(rock,77)),.79)

for i in range(3):
    fracture1=fracture('glass_breaking',1+2*i,1.28,.97)
    fracture2=fracture('glass_breaking',2+2*i,1.28,1.07)
    rain=fracture('glass_falling',1+i,1.28,.86)
    save('shatter'+str(i),np.tanh(fracture1+delay(fracture2,23)*.75+delay(rain,145)*.55),.81)
    save('chinks'+str(i),rain,.62)
    save('loose'+str(i),fracture('rock_breaking',i+1,.72,.92),.75)

rack=trim(decode(source/'ShotgunSounds/Rack.mp3')[frames(.57):],.048)
rack=eq(fit(stretch(rack,1.16),.43),[(0,0),(110,1.38),(630,1.31),(3100,.81),(6500,.46),(12000,.22),(24000,0)])
save('slide',np.tanh(gain(rack)*1.21),.61)

handling()
