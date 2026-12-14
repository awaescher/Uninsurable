"""Rebuild edited one-shots from the unpacked sources listed in CREDITS.md.
Usage: python3 tools/voices.py captures/voicebank [ffmpeg]"""
import sys, subprocess, array, math, wave
from pathlib import Path
src = Path(sys.argv[1])
ff = sys.argv[2] if len(sys.argv)>2 else "ffmpeg"
out = Path("art/voices")
out.mkdir(exist_ok=True)
rate = 32000

def convert(name, path, start=0, stop=0, creature=False):
    filters = "highpass=f=70,equalizer=f=2350:t=q:w=1:g=2.7,acompressor=threshold=0.105:ratio=3.0:attack=6:release=80"
    if creature:
        filters="highpass=f=66,lowpass=f=9800,acompressor=threshold=.11:ratio=4:attack=9:release=87"
    data = subprocess.check_output([ff,"-loglevel","error","-i",str(src/path),"-af",filters,"-ac","1","-ar",str(rate),"-f","s16le","-"])
    raw=array.array('h',data)[int(start*rate):int(stop*rate) if stop else None]
    peak=max(abs(i) for i in raw)
    lo=next(i for i,s in enumerate(raw) if abs(s)>peak*.025)
    hi=next(i for i,s in enumerate(reversed(raw)) if abs(s)>peak*.014)
    raw=raw[max(0,lo-960):len(raw)-max(0,hi-2200)]
    rms=math.sqrt(sum(i*i for i in raw)/len(raw))
    gain=min(29400/peak,5200/rms)
    data=array.array("h",(int(s*gain*min(1,i/96,(len(raw)-i)/640)) for i,s in enumerate(raw)))
    with wave.open(str(out/(name+'.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE','not compressed'))
        f.writeframes(data.tobytes())
    print(name,round(len(data)/rate,2),round(rms*gain))
for key in ['watch_my_back','cover_me','get_down','go_go_go','reloading','look_out','target_engaged','suppressing_fire','medic','call_for_backup','fire_in_the_hole']:
    convert('m_'+key,'Male/war_'+key+'.ogg')
convert('m_hold','Male/hold.ogg')
for i,(a,b) in enumerate([(.53,1.53),(1.6,3.04),(3.86,5.32),(5.62,6.99),(7.5,8.6)]):
    convert('reply'+str(i),'aknowledgement.ogg',a,b)
for i,(a,b) in enumerate([(.06,1.26),(1.59,2.38),(3.13,4.11)]):
    convert('m_hurt'+str(8+i),'wounded.ogg',a,b)
for i,name in enumerate(['pain1','pain2','pain3','pain4','pain5','pain6','die1','die2']):
    convert('m_hurt'+str(i),'player/'+name+'.wav')
for i in range(1,25):
    convert('z'+str(i),'zombies/zombie-'+str(i)+'.wav',creature=True)

# Distinct performed screams. Only the CC0 takes in the male anthology.
for i in range(5):
    convert("m_panic"+str(i),"aargh"+str(3+i)+".ogg")
# Process recorded cries in parallel with a pitched-down layer of the infected.
for i,cry in enumerate(["m_panic1","m_panic3","m_panic0","m_panic2","m_panic4","m_hurt8"]):
    mix=("[0:a]asetrate=24400,aresample=32000,highpass=f=96,lowpass=f=7000,tremolo=f=31:d=.31[a];"
         "[1:a]asetrate=26000,aresample=32000,adelay=49:all=1[b];"
         "[a][b]amix=inputs=2:duration=longest:weights='1.0 0.84',acompressor=threshold=0.1:ratio=4:attack=4:release=60,volume=1.65,alimiter=limit=0.85:level=0")
    subprocess.run([ff,"-loglevel","error","-y","-i",str(out/(cry+".wav")),"-i",str(out/("z"+str(16+i)+".wav")),"-filter_complex",mix,"-ac","1","-ar",str(rate),str(out/("z_panic"+str(i)+".wav"))],check=True)

# Low impact, mid-frequency break and a delayed cascade of smaller pieces.
layers=[('collapse',.63,0,.98),('impact_low',.75,16,1.),('crash',.78,106,.76),
        ('cement0',.72,340,.53),('clatter',.68,510,.42),('bisect',.61,675,.56),
        ('crash',.69,887,.35),('shard',.68,1165,.3),('tinkle',.72,1490,.23)]
args=[ff,'-loglevel','error','-y']
fx=[]
for i,(key,pitch,delay,level) in enumerate(layers):
    args+=['-i',str(out.parent/'sound'/(key+'.wav'))]
    fx.append(f'[{i}:a]aresample=32000,asetrate={int(pitch*32000)},aresample=32000,volume={level},adelay={delay}:all=1[l{i}]')
fx.append(''.join(f'[l{i}]' for i in range(len(layers)))+f'amix=inputs={len(layers)}:normalize=0,acompressor=threshold=0.16:ratio=4:attack=4:release=100,volume=1.6,alimiter=limit=0.92:level=0')
subprocess.run(args+['-filter_complex',';'.join(fx),'-ac','1','-ar',str(rate),str(out.parent/'sound'/'shaft.wav')],check=True)
