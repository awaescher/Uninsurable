"""Offline original ambience and 120 bpm club loop, no samples."""
from math import sin, tau, exp, tanh, pi
from random import Random
from array import array
from pathlib import Path
import wave
rate = 32000
folder = Path(__file__).resolve().parents[1]/"art/sound"
rng = Random(621893)

def save(name, samples, peak):
    scale = peak * 32760/max(map(abs, samples))
    pcm = array("h", (round(scale*v) for v in samples))
    with wave.open(str(folder/(name+".wav")), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE",""))
        file.writeframes(pcm.tobytes())

def noise(seconds, storm=False):
    a=b=c=d=e=0
    data=[]
    for i in range(seconds*rate):
        t=i/rate
        n=rng.uniform(-1,1)
        a+=.19*(n-a)
        b+=.003*(a-b)
        c+=.012*(a-c)
        d+=.04*(c-d)
        e+=.006*(d-e)
        if storm:
            roll=(.1+abs(sin(t*4.4+.68*sin(t*16))))*exp(-.74*t)
            value=roll*(e*17+(c-d)*4+sin(t*310+3*sin(t*22))*.17)
            for s in [.017,.071,.203,.27,.68,1.3,1.49]:
                if t>s: value+=exp(-12*(t-s))*(2.5*d+.53*a)
            value*=min(1,t*120,seconds-t)
        else:
            value=(.79+.1*sin(t*pi/2)+.18*sin(t*pi/4))*(a*.37+c+b*2.7+.054*n)
        data.append(value)
    if not storm:
        for i in range(2700):
            start=rng.randrange(len(data))
            r=rng.uniform(880,4740)
            gain=.13*rng.random()**3
            for k in range(400):
                t=k/rate
                data[(start+k)%len(data)]+=gain*sin(r*t*tau*(1+t*12))*exp(-320*t)
    return data

def dance():
    track=[0.]*(16*rate)
    for step in range(128):
        root=[41,37,44,39,41,37,32,39][step//16]
        hz=440*2**((root-69)/12)
        arp=[0,7,12,15,19,12,7,3][(step*3+step//16)%8]
        for j in range(rate//2):
            t=j/rate
            w=t*tau*hz
            amp=0.
            if step%4==0:
                amp+=1.17*sin(295*t+14.7*(1-exp(-72*t)))*exp(-9*t)
                amp+=.19*rng.uniform(-1,1)*exp(-455*t)
            if step%16 in [4,12,15]:
                amp+=rng.uniform(-1,1)*exp(-23*t)*(.32 if step%16!=15 else .09)
                amp+=sin(1180*t)*exp(-38*t)*.21
            if step%4==2 or step>=64:
                amp+=.116*(rng.random()-.5)*exp(-t*(23 if step%4==2 else 97))
            if step%8 in [2,3,6,7,5]:
                amp+=.61*tanh(1.23*sin(w)+.28*sin(2*w)+.135*sin(3*w))*exp(-14*t)
            if step%4 in [1,3]:
                p=w*2*2**(arp/12)
                amp+=.17*(sin(p+.87*exp(-21*t)*sin(p*3))+.31*sin(p*1.012))*exp(-9*t)
            if step%8==2:
                amp+=.064*sum(sin(w*ratio) for ratio in [2,2.008,2.378,3,3.994,6])*exp(-6*t)
            track[(step*rate//8+j)%len(track)]+=amp*min(1.,t*1420,(.5-t)*32)
    return [tanh(v+.18*track[i-12000]+.085*track[i-24000]) for i,v in enumerate(track)]

if __name__=="__main__":
    save("thunder",noise(6,True),.96)
    save("rainhouse",noise(8),.59)
    save("pulse",dance(),.91)
