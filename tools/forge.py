"""Generate seamless material maps and original audio without external assets.
Run with Python + NumPy, e.g. Blender's bundled Python. Work from the project root.
"""
import numpy as np
from pathlib import Path
import zlib, struct, wave, sys
rng = np.random.default_rng(814)
f32 = np.float32
def png(name, rgb):
    def chunk(tag, data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    h,w,_ = rgb.shape
    data = b''.join(b'\x00'+row.tobytes() for row in np.clip(rgb*255,0,255).astype(np.uint8))
    Path('art/'+name+'.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(data,5))+chunk(b'IEND',b''))
def fade(t): return t*t*(3-2*t)
def field(n,x,y):
    # Periodic interpolated random field.
    m=rng.standard_normal((n,n),dtype=f32)
    xx=x*n; yy=y*n
    i,j=np.floor(xx).astype(np.int32),np.floor(yy).astype(np.int32)
    a,b=fade(xx-i),fade(yy-j)
    return (((1-a)*m[j%n,i%n]+a*m[j%n,(i+1)%n])*(1-b)+b*((1-a)*m[(j+1)%n,i%n]+a*m[(j+1)%n,(i+1)%n])).astype(f32)
def octave(n,x,y,k=5,d=.51):
    return sum(field(n*2**i,x,y)*d**i for i in range(k))
def stone():
    size=1536
    y,x=np.mgrid[0:size,0:size].astype(f32)/size
    a=x+y+.064*octave(4,x,y,7,.49)
    b=y+.042*octave(6,x,y,7,.49)
    strata=octave(5,a,b,7,.58)
    swirl=octave(12,a,b,6,.66)
    dust=octave(128,x,y,4,.72)
    fine=rng.normal(size=x.shape).astype(f32)
    # Calcite threads separating richer veins and gold mineral flecks.
    v=abs(strata+.18*octave(18,x,y))
    l=abs(octave(7,b,a,7,.59)-1.12)
    quartz=.28*np.exp(-v*5)+.57*np.exp(-v*71)+.31*np.exp(-l*88)+.06*np.exp(-l*7)
    veins=quartz*np.clip(.61+.22*swirl+.12*dust,0,1.3)
    ore=np.exp(-abs(swirl+strata-1.6)*11)*np.maximum(0,dust+.2)*.24
    body=.245+.035*swirl+.021*dust+.013*fine+.032*strata+.023*octave(6,x,y)
    png('verde',np.stack([body*.69+veins*.89+ore,body*1.12+veins*.87+ore*.68,body*.98+veins*.75+ore*.3],axis=-1))
    # Packed differently scaled noise for fracture, variation of polish, grain.
    grit=octave(24,x,y,6,.75)
    png('mineral',np.stack([.50+.129*grit,.5+.125*dust+.075*fine,.43+.085*strata+.065*swirl+.16*veins],axis=-1))
    # Feathered, irregular smoke, single impact and radial fracture sprites.
    y,x=np.mgrid[-1:1:512j,-1:1:512j].astype(f32)
    r=np.hypot(x,y); th=np.arctan2(y,x)
    q=octave(3,x,y,6,.63); rough=octave(11,x,y,5,.64)
    fog=np.clip(1-r+.12*q+.05*rough,0,1)*np.clip((1-r)*4,0,1)
    scar=r*(1+.12*q+.04*rough)
    cracks=np.zeros_like(r)
    for k in range(13):
        t=k*2*np.pi/13+rng.random()*.42
        line=np.sin(th-t)*r+.019*q+.008*rough
        start=np.cos(th-t)>0
        cracks+=np.exp(-abs(line)*rng.uniform(90,270))*start*np.clip(6*(rng.uniform(.4,.96)-r),0,1)
    png('fallout',np.stack([fog,np.clip((.46-scar)*9,0,1)+cracks,np.clip((.31-scar)*28,0,1)],axis=-1))
if 'sound' not in sys.argv: stone()

S=44100
def timeline(d): return np.arange(int(S*d))/S
def noise(t,f=18000,low=0):
    bins=np.fft.rfftfreq(len(t),1/S)
    x=np.fft.rfft(rng.standard_normal(len(t)))
    a=np.fft.irfft(x*np.exp(-(bins/f)**2)*(1-np.exp(-(bins/(low+.05))**2)),n=len(t))
    return a/a.std()
def env(t,atk,dec):
    return (1-np.exp(-np.maximum(t,0)/atk))*np.exp(-np.maximum(t,0)/dec)
def chirp(t,f,bend,dec):
    return np.sin(2*np.pi*(f*t+dec*bend*(1-np.exp(-t/dec))))
def save(name,x,gain=.94):
    x=np.tanh(x); x/=max(.01,abs(x).max())
    x[-512:]*=np.linspace(1,0,512)
    with wave.open('art/sound/'+name+'.wav','w') as f:
        f.setparams((1,2,S,len(x),'NONE','NONE'))
        f.writeframes((x*gain*32760).astype('<i2').tobytes())
def make_audio():
    for k,(base,punch,air) in enumerate([(83,.078,.032),(56,.13,.087),(114,.051,.022),(46,.19,.099),(73,.088,.054),(51,.14,.07)]):
        t=timeline(1.38)
        body=1.34*chirp(t,base,200,.012)*env(t,.001,punch)+.82*noise(t,285,70)*env(t,.002,punch*.8)
        snap=noise(t,12500,800)*env(t,.00016,.006)*2.1+noise(t,3350,390)*env(t,.00045,air)*.79
        blast=np.tanh(snap+body)
        for delay,amp in [(.031,.28),(.055,.16),(.079,.12),(.123,.08),(.175,.06)]:
            blast+=amp*np.roll(snap,int(delay*S))
        blast+=.21*noise(t,870,60)*env(t,.04,.245)+.12*noise(t,4900,300)*env(t,.025,.166)
        blast+=.23*chirp(t,base*5.2,1100,.022)*env(t,.0002,.028)
        save('pulse'+str(k),blast)
    for k,f in enumerate([1930,3100,415,7440,1230,6200]):
        t=timeline(.67)
        burst=.55*noise(t,7100)*env(t,.0005,.022)+chirp(t,85,200,.009)*env(t,.002,.048)
        for i in range(21):
            d=rng.uniform(0,.31)**1.45
            u=t-d
            burst+=rng.uniform(.09,.35)*(noise(t,11700,500)+np.sin(t*f*6.28*rng.uniform(.5,1.3)))*env(u,.0002,rng.uniform(.004,.032))
        save(['shard','plink','step','glass','switch','hit'][k],burst,.55)
    t=timeline(2.4)
    save('collapse',noise(t,144,26)*env(t,.04,.52)*.95+noise(t,2400,160)*env(t,.08,.37)*(.19+.15*np.sin(t*84)*np.sin(t*55))+.3*noise(t,6800)*env(t,.001,.12))
    t=timeline(1.7)
    for rev in (0,1):
        save(['sink','rise'][rev],(chirp(t,41,300,.13)*.32+noise(t,1100,100)*.3+chirp(t,89,760,.09)*.15)[::1-2*rev]*env(t,.036,.52),.72)
    save('chime',(np.sin(t*2*np.pi*659)*env(t,.004,.39)+np.sin(t*2*np.pi*988)*env(t-.19,.005,.35))*.32,.4)
    # A quiet, rhythmically breathing harmonic bed, period 16s.
    t=timeline(16)
    air=noise(t,310,47)*.048+noise(t,4200,350)*.004
    for i,f in enumerate([36.75,55,73.375,110.125,147,220.25,293.625,330,440,587.25,881]):
        air+=.11/(1+i*.75)*np.sin(2*np.pi*t*f)*(.6+.4*np.sin(np.pi*t/8*(i%3+1)+i))
    save('air',air,.28)
    bass=np.zeros_like(t)
    for k in range(32):
        u=t-k*.5
        bass+=chirp(u.clip(0),47,151,.029)*env(u,.001,.087)*.69
        bass+=noise(t,1700,175)*env(u-.25,.002,.068)*(.35 if k%4==3 else .11)
        bass+=np.tanh(3*np.sin(2*np.pi*[36.75,36.75,43.65,32.7][k//8]*u))*env(u-.18,.026,.173)*.34
        for off in (.125,.375):
            bass+=noise(t,10000,5000)*env(u-off,.001,.025)*.078
    save('drive',bass,.46)
make_audio()
t=timeline(2.)
for i in [0,1]:
    pitch=42+39*i+np.sin(t*21)*6+np.sin(t*7)*22+noise(t,19)*3
    growl=noise(t,731)*.18
    phi=np.cumsum(pitch)*2*np.pi/S
    for harmonic in range(1,38):
        freq=harmonic*pitch
        growl+=np.sin(harmonic*phi+rng.random())*(.13*np.exp(-((freq-560+140*np.sin(10*t))/130)**2)+.052*np.exp(-((freq-1310)/200)**2)+.27/harmonic)
    save(['growl','cry'][i],(growl+.105*noise(t,5210,1100))*env(t,.085,.86)*(.8+.24*np.sin(14*t)),.77)
