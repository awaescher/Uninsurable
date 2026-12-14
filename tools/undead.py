"""Two original character sculpts for tools/rig.py. All landmarks in millimetres."""

def _mm(p):
    return tuple(.001*v for v in p)

def _cord(path, c, wt, n=6):
    tube([(_mm((x,y,z)), d*.001) for x,y,z,d in path],c,wt,n)

def _bell(x,w):
    return exp(-(x/w)**2)

def _profile(rows, z):
    i=next((k for k in range(1,len(rows)) if rows[k][0]>=z),len(rows)-1)
    a,b=rows[i-1:i+1]
    u=clamp((z-a[0])/(b[0]-a[0]))
    return tuple(x+(y-x)*u for x,y in zip(a[1:],b[1:]))

def _grain(x,y,z):
    # Correlated fields in bind space. Also used for uneven cloth fading.
    return .44*sin(.049*x+.016*y+.06*z)+.27*sin(.16*x-.13*y+.088*z)+.21*cos(.21*z+.32*y-.17*x)+.08*sin(.9*x-.48*z)

class _Undead:
    def __init__(self,index):
        self.pale=index==2
        self.seed=1986+index*314
        self.skin=paint('9b8c76' if self.pale else '614e4b',4)
        self.wax=paint('b9a485' if self.pale else '938470',4)
        self.ash=paint('484443' if self.pale else '473635',4)
        self.under=paint('492b2b' if self.pale else '382325',4)
        self.moist=paint('702e29' if self.pale else '5d2828',6)
        self.hem=paint('666560' if self.pale else '615046',1)
        self.cloth=paint('748084' if self.pale else '64564a',1)
        self.jeans=paint('2c3137' if self.pale else '453f37',1)
        self.sole=paint('201c1b',2)
        self.stained=paint('3f1c1c',1)
        self.hair=paint('392f27' if self.pale else '221c1d',9)

    def skin_tone(self,x,y,z):
        n=_grain(x,y,z)
        return shade(mix(self.skin,self.under,clamp(-n*1.6-.41)),.9+n*.4)

    def skull(self):
        pale=self.pale
        rng=random.Random(self.seed)
        rr=rng.uniform
        g=_bell
        grim=paint('2b1119',6)
        chalk=paint('c8aa77')
        pit=paint('110a0b')
        # Chin, jaw, masseter, cheekbone, brow and vault. Offset the lower
        # mandible, but leave the cranium centred on the shared head joint.
        first=len(vs)
        def pos(x,y,z):
            skew=(8 if pale else -5)*g(z-17,41)
            if pale:
                return _mm((x+skew,-104+y,1547+z))
            # Feral's asymmetrical, forward-projecting mandible, flattened
            # forehead and low receding vault give a broader silhouette.
            taper=g(z-50,48)
            width=1.04+.16*taper
            return _mm((x*width+skew,-104+y-11*taper+7*g(z-188,28),
                        1547+z-16*g(z-260,57)+x*.08*taper))
        def fibre(path,col,n=5):
            tube([(pos(x,y,z),d*.001) for x,y,z,d in path],col,'Head',n)
        def bulge(x,y,z,d,col,n=12,rot=(0,0,0)):
            ell(pos(x,y,z),_mm(d),col,'Head',rot,n)
        profile=[(0,7,-53,8),(3,21,-48,23),(9,31,-43,32),
                 (16,41,-37,41),(25,48,-31,47),(37,55,-23,54),
                 (53,58,-16,62),(68,61,-10,70),(82,64,-4,77),
                 (99,67,0,81),(107,71,3,83),(120,72,5,85),
                 (134,71,5,85),(151,74,6,89),(168,77,7,92),
                 (188,77,8,90),(205,73,9,83),(222,66,8,71),
                 (234,57,9,61),(244,43,9,47),(251,28,8,31),
                 (254,14,9,16),(255,2,9,3)]
        def mouth(x):
            a=abs(x)
            left=clamp((x if pale else -x)/31)
            taper=clamp(1-(a/40)**2)**.63
            radius=(25 if pale else 14)*taper
            curve=55-(8 if pale else 1)*(a/41)**2+(5 if pale else 14)*left
            upper=curve+radius+(1.35*sin(.24*x)+left*6)*taper
            lower=curve-radius+(1.18*cos(.27*x)-left*5)*taper
            return upper,lower
        def plane(x,z):
            a=abs(x)
            top,low=mouth(x)
            d=min(z-low,top-z)
            lip=clamp((40-a)/8)
            # Malar arch, sunken temples and sockets, a tense glabella.
            b=10*g(a-30,18)*g(z-135,13)
            b+=4*g(a-54,9)*g(z-141,15)
            b-=(9 if pale else 18)*g(a-27,24)*g(z-148-.22*a,10)
            b-=6*g(a-5,6)*g(z-153,11)
            b+=4*g(x+sin(z*.4),2)*g(z-155,11)
            b-=13*g(a-42,18)*g(z-111-.14*a,13)
            b+=11*g(a-45,13)*g(z-81,16)
            b-=6*g(a-52,14)*g(z-44,10)
            # Cartilage is eroded on one side of the nose.
            b-=(18 if pale else 9)*g(a,10)*g(z-134,31)+(24 if pale else 8)*g(x+2,11)*g(z-107,11)
            b-=(12 if pale else 6)*g(a-14,6)*g(z-102,7)
            b+=(9 if pale else 15)*g(a-8,4 if pale else 6)*g(z-99,4 if pale else 8)
            b+=5*g(a-24+.31*(z-88),3)*g(z-87,16)
            b-=6*g(a,27)*g(z-85,12)+8*g(a,22)*g(z-16,9)
            b+=3*g(x,17)*g(z-26,3)
            b+=lip*(clamp((d+3)/8)*29-4.4*g(d+2,3))
            if not pale:
                b+=12*g(x-42-5*sin(z*.21),6)*g(z-88,25)
                b-=7*g(a-48,17)*g(z-114,9)
                b-=7*g(x-48-5*sin(z*.21),7)*g(z-86,32)
                b-=3*g(x+41,9)*g(z-55,18)
            return b
        def surface(angle,z,profile_at_z):
            w,o,rad=profile_at_z
            co=cos(angle)
            x=w*sin(angle)
            f=clamp(co*2.7)
            y=o-rad*math.copysign(abs(co)**.8,co)
            if f>0: y+=f*plane(x,z)
            n=_grain(x,y,z)
            v=(1.74+1.5*g(z-100,24))*n
            return x+sin(angle)*v, y-co*v
        def front(x,z):
            shape=_profile(profile,z)
            a=math.asin(max(-1,min(1,x/shape[0])))
            return surface(a,z,shape)[1]
        def tone(x,y,z):
            c=self.skin_tone(x,y,z)
            a=abs(x)
            if y<-23:
                socket=g(a-31,20)*g(z-133,17)
                hollow=g(a-46,14)*g(z-82,21)
                shadow=g(a-9,6)*g(z-98,4)
                tear=g(x-(31 if pale else -34)+4*sin(.17*z),7)*g(z-105,18)
                c=mix(c,self.under,clamp(socket*1.51+hollow*.83+tear*.95+shadow*.87))
                c=shade(c,1-.66*socket-.72*shadow)
                c=mix(c,pit,clamp(g(a-9,5 if pale else 8)*g(z-98,2.7 if pale else 9)*1.8))
                if not pale:
                    fissure=g(x-42-5*sin(z*.21),9)*g(z-88,27)
                    c=mix(c,grim,clamp(fissure*1.56))
                    c=shade(c,1-.67*g(a-30,31)*g(z-130,29))
                    scorch=g(x+35,25)*g(z-173,59)
                    c=mix(c,grim,clamp(scorch+.4*_grain(x,y,z)))
                    c=shade(c,1-.58*fissure)
                top,low=mouth(x)
                inside=min(z-low,top-z)
                loss=clamp((46-a)/12)
                c=mix(c,self.moist,loss*clamp((inside+14+9*_grain(x,y,z))/10))
                c=mix(c,pit,loss*clamp((inside+3.5)/7))
                c=shade(c,1+.25*g(z-148-.26*a,7)+.33*g(z-113,8)*g(a-41,18))
            if z>76 and pale:
                hairline=153+max(0,-y)*.41-min(65,max(0,y))+.26*x+4*sin(x*.31)
                c=mix(c,self.hair,clamp((z-hairline+_grain(x,y,z)*13)/13)*clamp((z-76)/24))
            return c
        rows=[]
        # Concentrate triangles on the front plane of the face.
        for j in range(80):
            z=j*2.5 if j<=68 else 170+85*sin((j-68)*pi/22)
            size=_profile(profile,z)
            row=[]
            for k in range(88):
                u=(k-44)*tau/88
                a=u-.53*sin(u)
                x,y=surface(a,z,size)
                # Project the face. Continue the U coordinate around the back
                # of the head so the facial texture can fade at the temples.
                u=x if abs(a)<pi/2 else math.copysign(size[0]+82*(abs(a)-pi/2),a)
                row.append(point(pos(x,y,z),(*tone(x,y,z)[:3],11),'Head',(u*.001,1.547+z*.001)))
            rows.append(row)
        link(rows)

        # The mouth has an actual recessed interior. The two dental arcs
        # follow the exposed gumline separately rather than one flat sheet.
        bulge(0,-56,42,(24,10,9),grim)
        upper_start=len(vs)
        for upper in [True,False]:
            if not upper: lower_start=len(vs)
            for side in (-1,1):
                gum=[]
                for i in range(14):
                    x=i*side*2.5
                    top,low=mouth(x)
                    z=top if upper else low
                    gum.append((x,front(x,z)-.1,z,(3.4+1.1*sin(i*1.86))*clamp(3.1-i*.23)))
                fibre(gum,self.moist if upper else grim,8)
                for j,a in enumerate((4,12,19,25,30,34)):
                    if (side,j,upper) in ([(1,2,True),(-1,4,False)] if pale else [(-1,1,False),(1,4,True),(-1,3,True)]): continue
                    x=side*a
                    top,low=mouth(x)
                    root=top if upper else low
                    tip=(1 if not upper else -1)*rr(8,13)*((1.12 if pale else 1.36) if j==2 else .96)*(1.-.16*max(0,j-3))
                    y=front(x,root)+.8
                    tooth=shade(chalk,rr(.45,.86))
                    levels=[]
                    offset=rr(-1.6,1.6)
                    for t,scale in [(-.22,.58),(.28,1.),(.78,.93),(1.,.44 if j==2 else .79),(1.05,.34)]:
                        row=[]
                        for k in range(10):
                            a=tau*k/10
                            w=(4.3-.29*j)*scale
                            dx=w*sin(a)
                            row.append(point(pos(x+dx+offset*t,y-w*.78*cos(a)+dx*side*j*.11,
                                                 root+t*tip+dx*.13*side),
                                             shade(tooth,.37+.61*t),'Head'))
                        levels.append(row)
                    link(levels[::-1] if upper else levels)
        lower_end=len(vs)
        for side in (-1,1):
            # Pulled strands on the torn cheek. The intact side has fewer.
            for j in range(5 if (side==1)==pale else 2):
                x=side*(27+rr(0,11)); top,low=mouth(x)
                dx=rr(-5.,3.)
                fibre([(x+dx,front(x+dx,low-5)+5,low-5,1.1),
                       (x,front(x,low-3)-.2,low-3,2.2),
                       (x+dx,-75+rr(-2,3),low+6,rr(.42,1.37)),
                       (x+side,-72,top-3,.98),(x+3,front(x+3,top+3),top+3,2.8),
                       (x+3,front(x+3,top+6)+4,top+6,1.0)],shade(self.moist,rr(.57,1.4)),5)
            # Sclera and individually coloured iris within sculpted eyelids.
            closed=side==-1 and pale
            dull=paint('9c9b8b',6)
            sclera=paint('a99a78',6) if not closed else dull
            iris=paint('d49e55' if not pale else 'ccccab',5)
            def eye(q,v):
                x=side*(31+q*15)
                lid=(1-q*q)*(-5.4+12.6*v)*(.65 if closed else (1.12 if pale else .81))
                z=135+q*(1.6 if pale else 4.1)+lid+1.1*(1-q*q)
                y=front(x,z)-1.8-(1-q*q)*sin(v*pi)*6
                return x,y,z
            rows=[]
            for i in range(17):
                row=[]
                for j in range(33):
                    q=(j-16)/16
                    x,y,z=eye(q,i/16)
                    d=math.hypot(abs(x)-31+(.9 if not closed else 2),z-137)
                    c=mix(sclera,shade(grim,.4),clamp((d-6)/6))
                    c=shade(c,.62+.41*sin(pi*i/16))
                    if d<5.8:
                        c=shade(iris,clamp((6.1-d)/1.8)*rr(.76,1.04))
                        c=mix(c,dull if closed else pit,clamp((2.61-d)*1.6))
                    row.append(point(pos(x,y,z),c,'Head'))
                rows.append(row if side>0 else row[::-1])
            link(rows,False,False)
            for i in (0,1):
                lid=[]
                for j in range(21):
                    x,y,z=eye((j-10)/10,i)
                    lid.append((x,y-.35,z,(1.03 if i==0 else 1.53)*(.54+.62*sin(j*pi/20))))
                fibre(lid,self.under,7)
            x,y,z=eye(-.18,.66)
            bulge(x,y-.72,z,(.76,.75,.9),paint('fff9ef',5),8)
            for j in range(2):
                track=[]
                for i in range(14):
                    x=side*(13+2.75*i)
                    z=132.-(6+j*4.3)*sin(pi*i/13)+.28*(i-7)+sin(i*1.48+j)*.58
                    track.append((x,front(x,z)+.15,z,.11+(.67-.27*j)*sin(pi*i/13)))
                fibre(track,shade(self.under,.92))
            # Corrugator, brow tufts and radiating temple furrows.
            for j in range(20 if pale else 0):
                x=side*rr(10,45)
                z=147+.25*abs(x)+rr(-2,2)
                fibre([(x,front(x,z)-.7,z,.68),(x+side*5,front(x+side*5,z+2)-1.3,z+2,.65),
                       (x+side*8,front(x+side*8,z+3)-1,z+3,.13)],shade(self.hair,rr(.8,2.)),4)
            for j in range(3):
                path=[]
                for i in range(8):
                    x=side*(45+2.89*i)
                    z=134+(j-1.6)*(1.3+1.07*i)+sin(i*1.8+j)+rr(-.5,.5)
                    path.append((x,front(x,z)+.06,z,.13+.38*sin(pi*i/7)))
                fibre(path,self.ash)
            # Stretched ear with a torn upper rim and recessed concha.
            bulge(side*74,0,125,(10,14,27),self.skin,14,(-.17,.23*side,.25*side))
            bulge(side*79,-6,127,(5,6,16),self.under)
            ear=[]
            for i in range(19 if (side>0)==pale else 15):
                a=i*.29-1.6
                ear.append((side*(80+4.4*sin(a)),-4+11*cos(a),126+26*sin(a),3.+.54*cos(a)))
            fibre(ear,shade(self.skin,.92),6)
            fibre([(80*side,-11,110,1),(82*side,-9,127,2),(84*side,-13,137,.7)],self.wax)
        # Receding hair in uneven layers or dark, stretched scalp veins.
        for j in range(236 if pale else 11):
            a=rr(-pi,pi)
            z=rr(185,250) if pale else rr(188,241)
            if pale and cos(a)>.5 and z<204: z+=31
            path=[]
            for i in range(6):
                u=i/5
                h=z-(31 if pale else 42)*u
                angle=a+.24*u+.012*sin(9*u+j)
                x,y=surface(angle,h,_profile(profile,h))
                push=(-1.1+u*4.1) if pale else -.26
                path.append((x+push*sin(angle),y-push*cos(angle),h+push*.42,
                             (1.16 if pale else .82)*(1-u**2.5)+.095))
            fibre(path,shade(self.hair if pale else self.under,rr(.74,1.7)),4)
        # Angled mottling follows the expression lines at the sunken
        # cheek and brow. Fine branching fissures lie in the same skin.
        for j in range(13):
            side=1 if (j%3 or pale) else -1
            x0=side*rr(24,56)
            z0=rr(65,102) if j%2 else rr(149,173)
            line=[]
            for i in range(9):
                u=i/8
                x=x0+(5*sin(u*8+j)+u*7)*side+rr(-1.28,1.28)
                z=z0+u*(24 if j%2 else 31)
                line.append((x,front(x,z)+.13,z,.16+.55*sin(pi*u)))
            fibre(line,shade(self.under,rr(.43,.91)),4)
            x,y,z,d=line[4]
            fibre([(x,y,z,d),(x-3,front(x-3,z+2),z+2,.48),
                   (x-4,front(x-4,z+6),z+6,.27),
                   (x-8,front(x-8,z+8),z+8,.05)],self.ash,4)
        # Tapered slips of parched tissue extend towards a damaged temple.
        for j in range(8):
            x0=-35 if pale else 43
            x=x0+rr(-7,7)
            z=rr(68,92)
            d=rr(.96,3.8)
            bulge(x,front(x,z)+.81,z,(d,d*.63,d*1.14),
                  self.under if j%2 else self.moist,8)


        # A soft hinge around the ear canal. Each tooth and its root travel
        # as one unit. Interpolate through the cheek to leave the nose fixed.
        for i in range(first,len(vs)):
            x,y,z=(a*1000 for a in vs[i])
            if upper_start<=i<lower_end:
                w=1. if i>=lower_start else 0.
            else:
                high,low=mouth(x if pale else (x+5.)*.84)
                w=clamp((high+1547-z)/max(10.,high-low))
                w=w*w*(3.-2.*w)*clamp((-y-97.)/72.)
            if w>0: colors[i]=(*colors[i],w)

    def torso(self):
        pale=self.pale
        rng=random.Random(self.seed+3)
        rr=rng.uniform
        g=_bell
        # The lower ribs rise around the flanks. Back planes follow the
        # scapulae; the corded neck leans far forward of the chest.
        body=[(820,145,116,7),(960,146,109,6),(1044,129,94,0),
              (1100,128,98,1),(1164,151,108,5),(1230,178,125,9),
              (1280,193,131,12),(1350,209,139,14),(1412,226,122,10),
              (1450,216,105,6),(1474,176,90,-5),(1495,121,84,-20),
              (1530,81,73,-50),(1570,66,54,-69),(1594,54,49,-73),
              (1614,46,45,-77),(1631,39,39,-82),(1650,31,31,-87)]
        def profile(a,z):
            w,d,cy=_profile(body,z)
            front=cos(a)
            x=w*sin(a)
            b=abs(x)
            groove=g(x,10)
            broad=g(z-1388,142)
            ribs=g(z-1221-.36*b,114)*g(b-116,71)*g(z-1200,125)
            line=sin(.192*z-1.6*abs(a)+1.2*sin(2*a)-b*.051)
            ridge=clamp((.36+line)*.8)*ribs
            pectoral=g(b-94,82)*g(z-1359,56)
            tendon=g(b-34-.31*(z-1502),13)*g(z-1542,86)
            clavicle=g(z-1423-.17*b,12)*g(b-79,79)
            flank=ribs*(6*line-3)
            if not pale:
                flank+=broad*16+23*g(a-.87,1.)*g(z-1420,75)
            if front>0:
                relief=18*pectoral+flank+11*clavicle+14*tendon
                relief+=11*g(x,17)*g(z-1532,24)
                relief+=g(z-1134,93)*g(x,60)*(3+5*sin(z*.184))
                relief-=11*groove*g(z-1258,176)
                relief+=g(b-76,84)*g(z-1339,102)*(6*sin(z*.055+.9*cos(a*3)))
                relief-=12*g(z-1318+.085*b,12)*g(b-70,92)
                relief-=8*g(x,8)*g(z-1420,65)
                if not pale:
                    relief-=13*g(x-71+17*sin(z*.05),17)*g(z-1351,116)
            else:
                relief=24*g(b-114,65)*g(z-1355,81)
                relief+=broad*(10 if pale else 25)+flank*.35
                relief+=groove*(8*cos(.173*z)-3)
            n=_grain(x,cy-front*d,z)
            relief+=n*4
            x+=sin(a)*relief
            y=cy-front*(d+relief)
            color=self.skin_tone(x,y,z)
            patch=g(z-1220,117)*g(x-(103 if pale else -86),83)*max(front,0.)
            if not pale and front>0:
                patch+=1.3*g(x-71+17*sin(z*.05),29)*g(z-1351,113)
                patch+=.51*g(z-1318+.085*b,22)*g(b-70,92)
            color=mix(color,self.moist,clamp((patch+n*.25)*1.6))
            color=shade(color,1-.42*clamp(patch))
            color=mix(color,self.wax,ridge*.72)
            color=shade(color,.74+.35*ridge+.36*tendon+.24*clavicle-.31*groove)
            if front<0:
                color=mix(color,self.under,g(b-22,14)*.72)
            return (x,y,z),color
        rows=[]
        for i in range(72):
            row=[]
            z=821+i*829/71
            for k in range(58):
                a=tau*(k/58-.5)
                p,c=profile(a,z)
                row.append(point(_mm(p),c,trunk,(a*.155,z*.001)))
            rows.append(row)
        link(rows)
        for side in (-1,1):
            # Contracted sternocleidomastoid with shorter offset fibres.
            for j in range(4):
                line=[]
                for i in range(8):
                    t=i/7
                    a=side*(.06+j*.093+t*(.92+.094*j))
                    x,y,z=profile(a,1420+157*t+5*j)[0]
                    line.append((x,y+(2 if t>.5 else 0),z,.25+(3.8 if j==0 else 2.2)*sin(pi*t)))
                _cord(line,self.moist if j==2 else shade(self.skin,.72+.09*j),trunk)
            # Uneven streaks on the exposed flank. Each line is tapered at both ends.
            if not pale or side<0:
                for j in range(5):
                    line=[]
                    for i in range(14):
                        t=i/13
                        a=side*(.15+1.24*t)
                        x,y,z=profile(a,1296.-j*34-31*t-14*t*t+10*sin(t*4.8))[0]
                        line.append((x,y,z,.54+(5-j*.48)*sin(pi*t)))
                    _cord(line,shade(self.skin,.61+j*.07) if j%2 else self.under,trunk)
        # A discontinuous raised rash and branching vessels are concentrated
        # around one damaged side, leaving the other half readable at range.
        if not pale:
            for j in range(19):
                a0=rr(-.47,.56)
                z0=rr(1220,1406)
                line=[]
                for i in range(9):
                    u=i/8
                    a=a0+u*.36+.052*sin(11*u+j)
                    z=z0+u*84+rr(-4,4)
                    x,y,z=profile(a,z)[0]
                    line.append((x,y+.32,z,.37+1.8*sin(u*pi)))
                _cord(line,shade(self.moist,rr(.52,1.02)),trunk,5)
            for j in range(32):
                z=rr(1261,1439)
                a=.32-.12*sin(z*.05)+rr(-.15,.16)
                x,y,z=profile(a,z)[0]
                d=rr(2.,11.)
                ell(_mm((x,y+1,z)),_mm((d,d*.65,d*1.18)),shade(self.under if j%3 else self.moist,rr(.52,1.4)),
                    trunk,n=8,noisy=.08)
        # Discrete processes on the bony back. Lower bumps stop above the
        # torso seam so no continuous path remains between detached pieces.
        for j in range(13):
            x,y,z=profile(pi,1100+j*32)[0]
            ell(_mm((x,y,z)),_mm((13+8*j/12,13,16)),shade(self.skin,.65),trunk,n=8,noisy=.08)

        # A torn work shirt with loose lapels on Hollow, the remains of a
        # dark undershirt on Feral. The bottom hem has independent strips.
        left,right=(-1,1)
        for side in (left,right):
            if not pale and side<0: continue
            rows=[]
            steps=35 if pale else 19
            for i in range(28):
                v=i/27
                row=[]
                for j in range(steps+1):
                    u=j/steps
                    tear=19*sin(9*j)+12*cos(15*j)+rr(-14,14)
                    if pale:
                        edge=(.48 if side>0 else .19)+.18*sin(pi*v)+.074*sin(7*v)-.29*g(v-.7,.21)
                        edge+=.18*sin(j*4.5+17*v)*max(0,1-u*9)
                        z0=927+125*g(u-.36,.09)+52*sin(9*u)+tear
                        z1=1491-20*g(u-.44,.17)+14*cos(u*6)
                        belt=self.hem if j==0 else self.cloth
                    else:
                        edge=1.02+.21*sin(9*v)+.11*sin(j*4.3+12*v)
                        z0=992+204*g(u-.56,.16)+60*sin(15*u)+1.44*tear
                        z1=1438-38*g(u-.73,.21)+47*sin(u*6)+tear*.5
                        belt=self.jeans
                    a=side*(edge*(1-u)+pi*u)
                    z=z0*(1-v)+v*z1
                    (x,y,z),_=profile(a,z)
                    n=_grain(x,y,z)
                    crease=sin(17*a+7*v)+.71*cos(.094*z+7*a)+.35*sin(.162*z+6*a)
                    lofted=16+5*crease+3*n+27*(1-v)**3
                    x+=sin(a)*lofted
                    y-=cos(a)*lofted
                    stain=clamp(.27-.47*n+.49*g(v-.8,.17)*g(u-.23,.22)+.38*g(u,.11))
                    color=mix(belt,self.stained,stain)
                    color=shade(color,.79+.21*crease+.26*n)
                    row.append(point(_mm((x,y,z)),color,trunk,(a*.17,z*.001)))
                rows.append(row)
            for i,(l,h) in enumerate(zip(rows[:-1],rows[1:])):
                for j in range(steps):
                    # Tapered rips cut real openings across the folds.
                    if (i<3 and j%5==1) or (8<i<16 and 8<=j<=11 and (i+2*j)%5<3): continue
                    if 12<i<19 and j in [17,18] and side==1: continue
                    face=(l[j],l[j+1],h[j+1],h[j])
                    faces.append(face if side>0 else face[::-1])
            for i in range(2,steps,3):
                x,y,z=vs[rows[1][i]]
                x*=1000; y*=1000; z*=1000
                _cord([(x,y,z,1.3),(x+side*7,y-9,z-35,.92),(x+side*9,y-12,z-rr(67,115),.12)],self.hem,trunk,4)
            if pale:
                # A rolled collar, displaced knot, and brass uniform studs.
                studs=rows
                skew=side*14
                lapel=[(side*48,-122,1509-skew),(side*104,-114,1473-skew),
                       (side*76,-177,1395-skew),(side*23,-167,1449-skew)]
                rows=[]
                for i in range(6):
                    u=i/5
                    row=[]
                    for j in range(7):
                        v=j/6
                        x,y,z=[(p*(1-u)+q*u)*(1-v)+(r*(1-u)+s*u)*v
                               for p,q,s,r in zip(*lapel)]
                        y-=5*sin(v*pi)+3*cos(5.2*u+3.1*v)
                        c=mix(self.cloth,self.stained,clamp(.24+.27*_grain(x,y,z)))
                        row.append(point(_mm((x,y,z)),shade(c,1.21-.48*u),trunk))
                    rows.append(row if side<0 else row[::-1])
                link(rows,False,False)
                _cord([(*p,2.1) for p in lapel],self.hem,trunk)
                if side<0:
                    for j in [7,11,15,19,23]:
                        x,y,z=vs[studs[j][1]]
                        ell((x,y-.005,z),(.0061,.003,.0061),shade(gold,.57),trunk,n=8)
        if pale:
            tie=paint('522627',1)
            rows=[]
            for x,y,z,w in [(-104,-142,1068,1),(-95,-153,1100,23),(-84,-152,1198,24),
                            (-58,-153,1270,22),(-11,-193,1350,18),(9,-185,1411,15),(14,-176,1453,13)]:
                row=[]
                for j in range(7):
                    k=j/3-1
                    h=z+8*k
                    dy=4*k*k+2.6*sin(k*5+h*.05)
                    c=mix(tie,self.stained,clamp(.2+.53*_grain(x,y,h)))
                    row.append(point(_mm((x+w*k,y+dy,h)),shade(c,.74-.23*k),trunk))
                rows.append(row)
            link(rows,False,False)
            loft([_mm(p) for p in [(7,-177,1426,11,8),(10,-178,1436,14,13),
                                    (13,-178,1452,20,16),(15,-174,1461,18,14)]],
                 tie,'Chest',14,.034,.63)
        # Girdle and scuffed belt, over the top of the trouser legs.
        loft([(0.,.004,z*.001,w*.001,d*.001) for z,w,d in
              [(816,156,101),(836,166,116),(887,179,128),(965,165,125)]],
             self.jeans,'Pelvis',34,.052)
        loft([(0.,.004,z*.001,w*.001,d*.001) for z,w,d in
              [(921,174,134),(929,178,137),(966,171,132),(971,169,129)]],
             self.sole,'Pelvis',38,.016)
        _cord([(-31,-136,932,4),(-32,-133,961,4),(31,-133,958,4),(33,-138,928,4),(-31,-136,932,4)],
              iron,'Pelvis',6)
        for side in (-1,1):
            for a in (.37,1.2,2.34):
                _cord([(side*175*sin(a),-139*cos(a),911,8),(side*180*sin(a),-139*cos(a),974,7)],
                      self.jeans,'Pelvis')


    def limbs(self,s,side,split):
        rng=random.Random(self.seed+13*s)
        rr=rng.uniform
        g=_bell
        pale=self.pale
        def owner(joint):
            return joint+side
        def arm(z):
            if z>1.08: return blend(owner('Elbow'),owner('UpperArm'),(z-1.11)/.138)
            return blend(owner('Wrist'),owner('Elbow'),(z-.758)/.13)
        def leg(z):
            if z>.35: return blend(owner('Knee'),owner('Thigh'),(z-.402)/.173)
            return blend(owner('Foot'),owner('Knee'),(z-.069)/.116)
        arm_shape=[(759,475,41,38),(798,474,46,43),(850,463,48,53),(926,443,55,61),
                   (1024,414,65,68),(1080,399,67,72),(1142,378,54,59),(1184,364,54,54),
                   (1223,345,57,62),(1273,317,68,76),(1342,283,75,82),(1405,241,91,97),
                   (1445,231,85,83),(1486,222,59,46),(1498,219,28,21),(1500,217,5,4)]
        leg_shape=[(114,137,68,65),(166,137,69,69),(194,136,77,73),(218,135,72,76),
                   (257,134,69,71),(329,133,76,80),(388,132,74,79),(454,127,68,73),
                   (490,125,78,82),(534,123,79,79),(604,117,87,97),(689,110,94,105),
                   (779,105,102,112),(842,98,111,125),(907,93,97,117)]
        def profile(a,z,is_arm):
            x,w,d=_profile(arm_shape if is_arm else leg_shape,z)
            if is_arm:
                alpha=a*s-.69*(z-1218)/243
                tense=sin(5*alpha)*g(z-1318,73)+cos(7*alpha)*g(z-1034,126)
                vein=sin(16*a+.02*z)*g(z-925,145)
                swelling=8*tense+2*vein+g(z-1375,158)*(0 if pale else 14)
                y=-13-12*g(z-1314,89)+9*g(z-1187,44)
                n=_grain(x,w*sin(a),z)
                swelling+=3*n
                color=self.skin_tone(x,w*cos(a),z)
                scars=g(z-1062-26*sin(a*4),41)*g(a+s*.3,1.3)
                color=mix(color,self.moist,clamp(n*.28+scars))
                color=shade(color,.81+.32*tense+.17*vein+.17*n)
            else:
                crease=sin(z*.125+3*a)*g(z-237,81)+sin(4.6*sin(a)+z*.155)*g(z-475,67)
                seam=g(abs(a)-pi*.5,.1)
                fade=_grain(x,w*sin(a),z)
                swelling=7*crease+4*sin(11*a+.013*z)+2.5*fade+1.6*seam
                y=-17*g(z-490,98)+5*g(z-306,86)
                color=mix(self.jeans,self.stained,clamp(.65*g(z-546,170)*fade+.14))
                color=shade(color,.94+.21*crease+.42*seam+.39*fade)
            return (s*x+(w+swelling)*sin(a), y-(d+swelling)*cos(a), z),color
        # Both topologies sample the same rings. Swapping to the sealed
        # variant changes only the weights across the cut and adds the caps.
        for is_arm,shape,wfun,hinge,joint,upper in [
                (True,arm_shape,arm,1184,'Elbow','UpperArm'),
                (False,leg_shape,leg,492,'Knee','Thigh')]:
            cut=split in ('Multi',owner(joint))
            levels=sorted({*range(shape[0][0],shape[-1][0],19),
                           *[p[0] for p in shape],hinge})
            def bands(rows_z,above):
                rows=[]
                for z in rows_z:
                    wt=wfun(z*.001)
                    if cut and abs(z-hinge)<115: wt=owner(upper if above else joint)
                    row=[]
                    for i in range(24):
                        a=tau*(i/24-.5)
                        p,c=profile(a,z,is_arm)
                        row.append(point(_mm(p),c,wt,(a*.092,z*.001)))
                    rows.append(row)
                link(rows)
            if not cut:
                bands(levels,False)
            else:
                bands([z for z in levels if z<=hinge],False)
                bands([z for z in levels if z>=hinge],True)
                x,w,d=_profile(shape,hinge)
                for sign,bone_key in [(1,joint),(-1,upper)]:
                    cap=[_mm((s*x,-12,hinge+sign*distance,w*f,d*f))
                         for distance,f in [(0,1.03),(4,.94),(12,.69),(15,.23)]]
                    loft(cap if sign>0 else cap[::-1],self.under,owner(bone_key),20,.061)
            if is_arm:
                for j in range(6):
                    a0=rr(-2.2,2.1)
                    track=[]
                    for k in range(9):
                        a=a0+.31*sin(.47*k)+.045*sin(j*6+k*2)
                        p=profile(a,812+41*k,True)[0]
                        track.append((*p,.6+2.17*sin(pi*k/8)))
                    _cord(track,self.moist if j%3==0 else self.ash,owner('Elbow'),5)
            else:
                # Rear seam, side seam and loose flap pockets on the thigh.
                rows=[]
                for i in range(6):
                    row=[]
                    for j in range(9):
                        a=s*(.72+j*.137)
                        (x,y,z),c=profile(a,648+i*26,False)
                        scale=13+clamp((i-3)/2)*5
                        row.append(point(_mm((x+scale*sin(a),y-scale*cos(a),z)),shade(c,1.25 if i==4 else .95),owner('Thigh')))
                    rows.append(row if s>0 else row[::-1])
                link(rows,False,False)
                for edge in (0,-1):
                    tube([(vs[row[edge]],.0019) for row in rows],self.hem,owner('Thigh'),4)
                for a in (s*pi/2,s*2.7):
                    for z0,z1,b in ((141,486,'Knee'),(501,840,'Thigh')):
                        path=[]
                        for i in range(16):
                            p=profile(a,z0+(z1-z0)*i/15,False)[0]
                            path.append((*p,1.97))
                        _cord(path,shade(self.jeans,1.44),owner(b),4)

        # The shirt sleeve is anchored entirely above the elbow.
        if pale or s>0:
            rows=[]
            for i in range(11):
                row=[]
                v=i/10
                for j in range(28):
                    a=tau*(j/28-.5)
                    bottom=(1267 if s>0 else 1349) if pale else 1375
                    z0=bottom+19*sin(6*a)+12*sin(11*a)+rr(-17,11)
                    z=z0*(1-v)+1508*v
                    (x,y,z),_=profile(a,z,True)
                    spread=13+5*sin(a*8+4*v)+17*(1-v)**3
                    n=_grain(x,y,z)
                    col=mix(self.cloth if pale else self.jeans,self.stained,
                            clamp(.37-.81*n+.51*(1-v)**2))
                    row.append(point(_mm((x+spread*sin(a),y-spread*cos(a),z)),
                                     shade(col,.64+.34*n),owner('UpperArm'),(a*.107,z*.001)))
                rows.append(row)
            link(rows,True,False)
            faces.append(tuple(rows[-1]))
            for i in range(0,27,3):
                x,y,z=vs[rows[0][i]]
                tube([((x,y,z),.002),((x+s*.008,y-.007,z-.016),.0023),
                      ((x+s*.023,y-.016,z-rr(.032,.067)),.00025)],self.hem,owner('UpperArm'),4)
        self.boot(s,owner('Foot'))
        self.hand(s,owner('Wrist'))

    def boot(self,s,b):
        # A low, worn boot with a block heel and an arched throat.
        for rows,c in [([(11,70,139),(18,77,150),(35,77,150),(39,75,148)],self.sole),
                       ([(35,75,148),(58,74,141),(77,71,134),(92,68,119),
                         (111,64,92),(138,63,76),(170,64,71)],shade(leather,1.5))]:
            rings=[]
            for z,w,d in rows:
                rings.append(_mm((s*137.,91-d,z,w,d)))
            loft(rings,c,b,24,.024,.72)
        for i in range(5):
            y=-121+11*i
            z=100+i*9
            _cord([(s*137-38,y+12,z-9,3),(s*137,y,z,3),(s*137+34,y+16,z,3)],
                  self.hem,b,5)

    def hand(self,s,b):
        # Splayed thumb, four tapering fingers with articulated-looking
        # knuckles, extensor tendons, and hooked discoloured nail plates.
        rng=random.Random(self.seed+7*s)
        rr=rng.uniform
        rings=[(781,41,37),(765,46,36),(728,54,34),(701,55,31),(681,51,28),(662,37,18),(655,26,13)]
        rows=[]
        for z,w,d in rings[::-1]:
            row=[]
            for j in range(24):
                a=tau*j/24
                x=s*477+w*sin(a)
                y=-28-d*cos(a)+2.58*sin(a*8)
                c=mix(self.skin_tone(x,y,z),self.under,.35)
                row.append(point(_mm((x,y,z)),shade(c,.82+sin(a*8)*.21),b))
            rows.append(row)
        link(rows)
        for j in range(5):
            x=(j-1.5)*25
            length=[142,156,147,118,101][j]*(.94 if self.pale else 1.07)
            if j<4:
                path=[(s*(477+x),-38,692,15),(s*(477+x*1.14),-38,670,14),
                      (s*(477+x*1.52),-54,681-length*.41,10),
                      (s*(477+x*1.61),-61,681-length*.49,12),
                      (s*(475+x*1.68),-86,681-length*.73,9),
                      (s*(472+x*1.74),-92,681-length*.78,10),
                      (s*(470+x*1.61),-111,681-length*.89,7)]
                _cord([(s*(473+x*.4),-59,754,1),(s*(477+x*.76),-59,711,3.8),
                       (s*(477+x),-53,672,1.4)],self.ash,b)
            else:
                path=[(s*445,-41,746,23),(s*425,-56,709,17),
                      (s*402,-75,686,15),(s*392,-89,672,11),
                      (s*389,-103,657,9)]
            curl=rr(.84,1.33)*(.91 if s<0 else 1.22)
            path=[(x,-38+(y+38)*curl,z+11*(curl-1),d) for x,y,z,d in path]
            _cord(path,shade(self.skin,rr(.52,.72)),b,9)
            x,y,z,_=path[-1]
            _cord([(x,y+6,z+5,7.3),(x-s*2,y-9,z-7,5.1),
                   (x-s*9,y-rr(23,39),z-13,.8)],shade(bone,rr(.21,.56)),b,6)
            for k in (-2,1):
                x,y,z,d=path[k]
                ell(_mm((x,y,z)),_mm((d*1.05,d*1.04,d*.93)),self.ash,b,n=8,noisy=.03)

def revenant(role):
    global _undead_character
    _undead_character=_Undead(role)
    _undead_character.skull()
    _undead_character.torso()

def undead_limbs(s,side,split):
    _undead_character.limbs(s,side,split)
