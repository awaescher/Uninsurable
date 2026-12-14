"""Original procedural sound design for Lunacy Lobby. Standard library only."""
import wave, math as m, random, array
from pathlib import Path
random.seed(147)
rate=48000
sin,exp,tau=m.sin,m.exp,m.tau
def strike(name, duration):
    left=[]; low=mid=high=0.
    for i in range(round(duration*rate)):
        t=i/rate
        n=random.uniform(-1,1)
        low+=.032*(n-low);mid+=.19*(n-mid);high+=.66*(n-high)
        hiss=high-mid
        if name in ('storm','adler','repulse'):
            f={'storm':46,'adler':61,'repulse':39}[name]
            k=1.36 if name=='storm' else 1.
            x=sin(tau*(f*t+3.4*(1-exp(-72*t))))*.73*exp(-16*t/k)
            x+=sin(tau*(f*1.78*t+1.6*(1-exp(-130*t))))*.29*exp(-19*t)
            x+=hiss*2.7*exp(-133*t)+(mid-low)*2.1*exp(-29*t/k)+low*4.2*exp(-10*t/k)
            if name=='storm':x+=.65*mid*exp(-50*abs(t-.071))+low*1.6*exp(-12*t)
            if name=='adler':x+=.3*sin(tau*617*t)*exp(-59*t)+.72*hiss*exp(-78*abs(t-.052))
            if name=='repulse':x+=.43*sin(tau*(51*t+16*(1-exp(-12*t))))*exp(-5*t)+mid*exp(-4*t)
            x=m.tanh(x*1.85)
        elif name=='ring_out':
            # Non-harmonic resonances, two short impacts and a wobbling decay.
            x=(mid*1.5+hiss*.37)*exp(-93*t)+.53*hiss*exp(-193*abs(t-.026))
            q=t-.038
            if q>0:
                x+=hiss*.69*exp(-90*q)
                for f,a,d in [(2073,.31,5.9),(2086,.14,6.8),(3378,.22,9),(5111,.109,14),(937,.18,21),(7136,.07,17)]:
                    x+=sin(tau*(f*q+.048*sin(q*74)))*a*exp(-q*d)
            x+=mid*.32*exp(-119*abs(t-.312))
        elif name=='suspend':
            x=(sin(tau*(38*t+18*(1-exp(-7*t))))*.45+low*1.75)*exp(-3.2*t)
            x+=sin(tau*(318*t-51*t*t))*.102*sin(m.pi*t/duration)**2
        else:
            x=(.34*sin(tau*(626*t+2.6*(1-exp(-74*t))))+.3*sin(tau*1640*t)+hiss)*exp(-34*t)
            x+=.47*sin(tau*145*t)*exp(-28*t)
        left.append(x*min(1.,t*1900.)*min(1.,(duration-t)*25))
    out=[array.array('f',left) for _ in range(2)]
    for side,track in enumerate(out):
        for lag,gain in [(.034+side*.013,.30),(.079-side*.014,.22),(.157+side*.022,.15),(.284-side*.024,.09)]:
            j=int(rate*lag)
            for i in range(j,len(track)):track[i]+=track[i-j]*gain
    peak=max(max(map(abs,c)) for c in out)
    data=array.array('h',(int(31000*x/peak) for frame in zip(*out) for x in frame))
    with wave.open(str(Path("art/sound")/(name+".wav")),'wb') as f:
        f.setparams((2,2,rate,0,'NONE',''))
        f.writeframes(data.tobytes())
for key,duration in [('adler',1.25),('storm',1.43),('ring_out',1.25),('suspend',1.3),('catch',.4),('repulse',1.9)]:
    strike(key,duration)
