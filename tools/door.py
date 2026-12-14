"""Generate two impulse responses of a flexing sheet for the elevator."""
import array, math, random, wave
def render(index):
    rng=random.Random(44108+index)
    rate=32000
    tau=2*math.pi
    data=[0.0]*int(1.46*rate)
    for lag,gain in [(0,1),(.043,.42),(.093,.27),(.153,.18),(.247,.09)]:
        offset=int(lag*rate)
        base=1.0-index*.11
        for freq,amp,decay in [(79,.94,.27),(117,.69,.184),(186,.58,.21),(250,.31,.117),(321,.224,.28),(775,.14,.12),(1217,.081,.31),(1859,.076,.24)]:
            f0=freq*base*rng.uniform(.967,1.04)
            for i in range(len(data)-offset):
                t=i/rate
                phase=f0*(t+.012*(1-math.exp(-t*48))-.006*math.sin(23*t)*math.exp(-t*12))
                data[i+offset]+=math.sin(tau*phase)*math.exp(-t/decay)*amp*gain
        for i in range(int(.2*rate)):
            t=i/rate
            data[i+offset]+=rng.uniform(-1,1)*gain*(.85*math.exp(-t*234)+.15*math.exp(-t*20))
    out=[math.tanh(n*.78) for n in data]
    samples=array.array('h',(int(n*29800*min(1,(len(out)-i)/1500)) for i,n in enumerate(out)))
    with wave.open('art/sound/flex%d.wav'%index,'wb') as f:
        f.setparams((1,2,rate,0,'NONE','not compressed'))
        f.writeframes(samples.tobytes())
for i in range(2): render(i)
