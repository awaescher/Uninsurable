"""Six original heads for the Head attachment. Run through rig.py.

The portrait texture is diffuse pigment. The skull, eyes, eyelids, ears,
profile and hair are geometry. Landmarks are in the 1536 by 1024 atlas
coordinate system. The visitor owns the top right cell at full source detail.
All modelling below is in millimetres, relative to the chin.
"""

# centre, pupil separation / 2, eye height, nose base, mouth, chin, hairline
LANDMARKS = [(260,67,218,316,370,480,69),(769,68,218,313,367,480,46),
             (1284.5,66.5,224.5,329,371,482,78),(256,70,718,811,873,994,559),
             (768,72,719,815,874,997,514),(1296,68,722,828,883,979,576)]
# cheek scale, mandible scale, nasal bridge, alar width, mouth width, haircut
DRAFTS = [(1.,1.02,1.08,1.03,1.,9.),(1.02,1.,1.07,1.,1.06,3.8),
          (1.015,1.005,.92,1.,1.088,11.),(1.02,1.095,.84,1.24,1.13,5.),
          (1.,1.065,.97,1.08,1.12,0.),(1.01,1.,.79,.98,.93,10.)]
# height, width to side, mid-plane, front depth, back depth
SECTIONS = [
    (-11,35,13,39,40),(-8,45,11,54,53),(-5,49,9,71,57),
    (-2,51,5,80,61),(0,52,2,81,61),(3,54,1,86,62),(10,56,0,88,64),
    (20,59,0,87,68),(32,62,0,82,72),(46,64,0,81,76),
    (65,65,-1,77,80),(81,67,0,76,84),(96,70,1,77,85),
    (116,70,3,80,89),(133,71,4,85,91),(149,73,6,87,91),
    (166,73,8,86,88),(184,68,10,81,81),(204,53,11,65,68),
    (217,36,13,44,47),(223,18,14,24,26),(225,1,14,1,1)]
SKINS = ['bc8264','c99074','b87b59','79442d','ad7052','be825c']
HAIR = ['2a201c','604431','2e201c','1e181a','383133','18151a']


def ramp(a,b,t):
    v=clamp((t-a)/(b-a))
    return v*v*(3.-2.*v)


def linear(data,z):
    for (a,lo),(b,hi) in zip(data,data[1:]):
        if z<b: return lo+(hi-lo)*clamp((z-a)/(b-a))
    return data[-1][1]


def section(z):
    k=next((i for i in range(1,len(SECTIONS)) if z<=SECTIONS[i][0]),len(SECTIONS)-1)
    a,b=SECTIONS[k-1:k+1]
    h=b[0]-a[0]
    prev=SECTIONS[max(0,k-2)]
    nex=SECTIONS[min(k+1,len(SECTIONS)-1)]
    f=clamp((z-a[0])/h)
    return tuple(a[i]+(b[i]-a[i])*f*f*(3-2*f)
        +h*f*(1-f)*((1-f)*(b[i]-prev[i])/(b[0]-prev[0])
        -f*(nex[i]-a[i])/(nex[0]-a[0])) for i in range(1,5))


def bell(x,w):
    return exp(-(x/w)**2)


def sculpt(index):
    cx,spacing,eye,nose,lip,chin,hairline=LANDMARKS[index]
    cheek,jaw,bridge,ala,mouth,lift=DRAFTS[index]
    skin=shade(paint(SKINS[index]),.73)
    hair=paint(HAIR[index],9)
    # The origin must stay on the same joint in every costume and pose.
    def place(x,y,z):
        return x*.001,(y+9.)*.001,(z-10.)*.001
    def pigment(x,z):
        # Registration by features keeps the commissures, brow and eyes
        # on the relief even for different head shapes and hairlines.
        pupil=eye+(.8*x/32 if index in (1,3) else 0)
        t=linear([(0,chin),(48,lip),(75,nose),(116,pupil),(174,hairline+28),
                  (209,hairline-28),(225,hairline-45)],z)
        scale=linear([(0,2.1),(48,2.16/mouth**.45),(73,2.18/ala**.5),
                      (116,spacing/31.5),(169,2.11)],z)
        px=scale*x
        if abs(x)>42:
            px=math.copysign(scale*42+(abs(x)-42)*(1.78 if index!=5 else 1.66),x)
        if index==2:
            # Follow the subtle off-centre smile and lift at the right corner.
            px+=2.6*bell(z-48,28)
            t-=1.9*(x/26)*bell(z-48,14)
            t-=.58*(x/32)*bell(z-116,13)
        start=512 if index>2 else 0
        return (cx+px)/1536,1-max(start+4,min(start+507,t))/1024
    def brow(x):
        if index==2:
            return 129.5+.075*(x-13)-.005*(x-34)**2
        return 126.+.265*(x-13)-.009*(x-31)**2
    def lip_curve(x):
        if index==2:
            return .45*bell(abs(x)-6,5)+3.6*(x/26)**2+.95*x/26
        return .65*bell(abs(x)-6,5)-2*(x/26)**2
    def relief(x,z):
        a=abs(x)
        # Eye recess, upper and lower orbit, glabella, forehead, temples
        d=10.4*bell(a-31,19)*bell(z-116,13)
        d-=7.4*bell(a-27,24)*bell(z-brow(a),8.6)
        d-=3.9*bell(a,11)*bell(z-130,10)
        d+=1.2*bell(a-5,1.9)*bell(z-139,8)
        if index==2:
            # Relax the brow and lift the cheek under the outer canthus.
            d*=.71
            d-=2.4*bell(a-39,16)*bell(z-84,22)
            d+=1.55*bell(a-30,4.2)*bell(z-54-x*.04,6.5)
        d+=2.6*bell(a-62,9)*bell(z-129,22)
        d-=6.9*cheek*bell(a-42,21)*bell(z-94-.24*(a-35),18)
        d-=3.5*bell(a-26,15)*bell(z-104+.07*a,5)
        d+=1.2*bell(a-27,14)*bell(z-98+.24*(a-26),2.3)
        d+=2.8*bell(a-48,12)*bell(z-65,17)
        # Nasal dorsum slopes back into the forehead. Separate the wings,
        # nostril rims and septum rather than extruding a single point.
        width=9.9+.08*(100-z)
        d-=bridge*linear([(71,0),(79,10),(85,18),(91,18),(98,16),(115,9),(130,1),(148,0)],z)*bell(a,max(6,width))
        d-=bridge*14*bell(a,10.4)*bell(z-82,7.5)
        d-=10.8*bell(a-12.5*ala,5.6*ala)*bell(z-79-.16*a,5.7)
        d+=4.5*bell(a-10*ala,3.8)*bell(z-76.6,2.2)
        d-=4.3*bell(a,3)*bell(z-75,4)
        d+=1.4*bell(a-18*ala,2.)*bell(z-81,5.9)
        # Nasolabial and chin folds, philtrum, lip parting and lower lip
        d+=2.1*bell(a-(18*ala+.37*(76-z)),2.3)*bell(z-61,16)
        d-=6.9*bell(a,33*mouth)*bell(z-54,18)
        d-=1.4*bell(a-4.1,2.1)*bell(z-63,7.2)
        l=z-(48.+lip_curve(x))
        d-=4.1*bell(a,19*mouth)*bell(l-3.1,3.6)
        d+=1.8*bell(a,21*mouth)*bell(l,1.35)
        d-=5.1*bell(a,17*mouth)*bell(l+4.4,4.2)
        d+=2.5*bell(a,16)*bell(z-33,4.8)
        d+=1.4*bell(a-24*mouth,3)*bell(l+1.6,3)
        d-=2.2*bell(a,23)*bell(z-17,9)
        return d
    def surface(t,z,sec):
        w,o,d,b=sec
        c=cos(t)
        x=w*sin(t)*(cheek+(jaw-cheek)*bell(z-39,41))
        y=o-d*c**.82+ramp(.07,.52,c)*relief(x,z) if c>=0 else o-b*c
        # The mandible climbs towards the hinge behind the jaw.
        height=z+(1-c)*.5*42*(1.-ramp(-8,85,z))
        return x,y,height

    def hair_edge(t):
        c=cos(t)
        edge=linear([(0,181),( .37,180),(.76,169),(.96,140),(1.19,129),(1.38,133),
                     (1.63,130),(1.93,103),(2.14,81),(2.49,66),(pi,64)],abs(t))
        edge+=3.1*sin(t*4.4+index)+1.2*cos(t*12)+.87*cos(t*37)
        edge+=min(1,max(0,c))*[4,14,-3,6,0,-1][index]
        edge-=11*bell(abs(t)-1.21,.12)
        if index==1:
            edge+=12*bell(abs(t)-.6,.24)
        if index==2:
            edge+=7*bell(abs(t)-.82,.22)-3*bell(t+.16,.44)+5*cos(3*t)
            edge+=4.5*bell(t-.63,.11)-8*bell(abs(t)-1.31,.12)
            edge+=1.3*sin(13*t)*bell(t,.85)+4*bell(abs(t)-1.23,.09)
            edge+=ramp(1.7,2.7,abs(t))*(6.+2.7*sin(t*8)+1.2*sin(36*t))
        if index==5:
            edge-=13*bell(t+.33,.42)
        if index==0:
            edge+=5*bell(t-.5,.49)
        return edge

    # Paired rings widening into eyelids. Front and rear use a continuous
    # surface. The two visible eye apertures have separate curved inserts.
    angles=[i*pi/116 for i in range(-58,59)]+[pi*.5+i*pi/39 for i in range(1,39)]
    levels=[(z,0) for z in [-11,-8,-5,-2,0,1.3,3,5,7,10,13,16,19,22,25,28]]
    levels += [(z,0) for z in np.arange(30,47,1.24)]
    levels += [(48,-2),(48,2)]
    levels += [(z,0) for z in np.arange(49.4,90,1.24)]
    levels += [(z,0) for z in [91,94,97,100,103,106,109,111,113,114.6]]
    levels += [(116,-1),(116,1)]
    levels += [(z,0) for z in [117,118,119.7,121.5,124,126,129,132,135,138,141,144,148,152,156]]
    levels += [(z,0) for z in [160,165,170,175,180,185,190,195,200,204,208,212,215,218,221,223,224,225]]
    rows=[];eyes={}
    for z,bound in levels:
        row=[]
        sec=section(z)
        for t in angles:
            x,y,h=surface(t,z,sec)
            if lift and z>54:
                # The close crop and the skull sample different rings. Leave
                # clearance under the hair, even on the opposite side of the part.
                inside=ramp(6,38,z-hair_edge(t))
                x*=1.-inside*.046
                y*=1.-inside*.046
                h-=inside*2.7
            amt=0.
            wet=0.
            # The sealed mouth shares vertices outside both corners. For
            # speech the lower lip and chin pivot back towards the hinge.
            if z<=60 and cos(t)>.25:
                span=1.-ramp(.42,1.,abs(x)/(25.*mouth))
                if span>0. or (index==2 and abs(x)<39):
                    curve=1.-ramp(22,39,abs(x)) if index==2 else span
                    h+=lip_curve(x)*curve*bell(z-48,10 if index==2 else 6)
                    if bound: h+=bound*.058*span
                    y=surface(t,h,section(h))[1]
                if z<48 or bound==-2:
                    opening=span*ramp(18,44,z)+(.84-.55*ramp(35,63,abs(x)))*(1.-ramp(18,44,z))
                    opening*=ramp(.28,.65,cos(t))
                    if opening>0: amt=1000*(1.+opening)
            if cos(t)>.25 and 98<z<134:
                u=(abs(x)-31.5)/15.25
                span=max(0,1-u*u)**.77
                if span>0:
                    upper=bound>0 or z>116
                    a=1.-ramp(0,15,abs(z-116))
                    height=5.1*span if upper else -3.49*span
                    if index==2:
                        height=(5.65 if upper else -3.95)*span
                    h+=a*(height+u*.88)
                    y=surface(t,h,section(h))[1]
                    y-=span*(4.*a+1.64*bell(abs(z-116)-1.,1.3))
                    amt=a*a*height
                    wet=a**5
            # A broad band beyond the temples blends into side pigmentation.
            coverage=ramp(.12,.59,cos(t))*ramp(-6.,2.,z)
            coverage*=1.-ramp(61,70,abs(x))
            if index!=4:
                coverage*=1.-ramp(152,184,z)
            else:
                coverage*=1.-ramp(157,188,z+abs(x)*.25)
            occlusion=1.-(.10 if index==2 else .26)*bell(abs(x)-32,21)*bell(z-115,14)*ramp(.33,.73,cos(t))
            occlusion*=.43+.57*ramp(-4,20,z)
            if lift and z>30:
                occlusion*=1.-.33*ramp(-14,4,z-hair_edge(t))
            occlusion*=.74+.26*ramp(-2,24,z) if index in [3,4] else 1.
            follow=ramp(41,95,z)
            if index==2:
                follow+=.85*bell(z-48,15)*(1.-follow)
            row.append(point(place(x,y,h),(coverage,occlusion,wet,7,amt*.001),
                             'Head',pigment(x,z+(h-z)*follow)))
        if bound==2:
            row=[lo if vs[lo]==vs[hi] else hi for lo,hi in zip(eyes[-2],row)]
        if bound==1:
            # Weld the ring outside of the eyes. Otherwise light creates
            # a horizontal crease that runs all the way around the ears.
            row=[lo if vs[lo]==vs[hi] else hi for lo,hi in zip(eyes[-1],row)]
        if bound:eyes[bound]=row
        rows.append(row)
    for lower,upper in zip(rows,rows[1:]):
        if lower is eyes[-2]:
            # A recessed ribbon joins both lips. Taper it to one vertex
            # at each corner and shade the tooth line in local coordinates.
            strip=[]
            for lo,hi in zip(lower,upper):
                if lo==hi:
                    strip.append([])
                    continue
                line=[]
                for f in (0.,.09,.28,.52,.79,1.):
                    p=Vector(vs[lo]).lerp(Vector(vs[hi]),f)
                    p.y+=.004*sin(pi*f)
                    weight=(colors[lo][4]-1.)*(1.-f)
                    line.append(point(tuple(p),(.12,.02,.02,13,1.+weight),'Head',(p.x/.026,f)))
                strip.append(line)
            for i,line in enumerate(strip):
                if not line: continue
                if strip[i+1]:
                    link([strip[i+1],line],False,False)
                for side in (-1,1):
                    if strip[i+side]: continue
                    corner=point(vs[lower[i+side]],(.12,.02,.02,13,1.),'Head',(side,.5))
                    for a,b in zip(line,line[1:]):
                        faces.append((corner,a,b) if side<0 else (corner,b,a))
        elif lower is not eyes[-1]:
            link([lower,upper],True,False)
        else:
            for j in range(len(lower)):
                k=(j+1)%len(lower)
                if vs[lower[j]]==vs[upper[j]] and vs[lower[k]]==vs[upper[k]]:
                    continue
                strip=[]
                for v in range(9):
                    line=[]
                    f=v/8
                    for i in (j,k):
                        if v>0 and lower[i]==upper[i]:
                            line.append(strip[0][len(line)])
                            continue
                        p=Vector(vs[lower[i]]).lerp(Vector(vs[upper[i]]),f)
                        rise=colors[upper[i]][4]-colors[lower[i]][4]
                        p.y-=.00005+rise*.26*sin(pi*f)
                        adjust=colors[lower[i]][4]*(1.-f)+colors[upper[i]][4]*f
                        uv=pigment(p.x*1000,p.z*1000+10)
                        line.append(point(tuple(p),(.62+.29*sin(f*pi),.5,.5,8,adjust),'Head',uv))
                    strip.append(line)
                for a,b in zip(strip,strip[1:]):
                    faces.append(tuple(dict.fromkeys((a[0],a[1],b[1],b[0]))))
    faces.append(tuple(reversed(rows[0])))
    faces.append(tuple(rows[-1]))

    for side in (-1,1):
        # A curled helix, concha, lobe and inner ridge rather than a sphere.
        shell=[(-6,-18),(-10,6),(-10,20),(-3,28),(8,27),(13,22),(13,14),(11,6),(8,-6),(5,-19),(1,-27),(-4,-29)]
        rings=[]
        shell=[(.12*shell[i-1][0]+.76*a+.12*shell[(i+1)%len(shell)][0],
                .12*shell[i-1][1]+.76*b+.12*shell[(i+1)%len(shell)][1])
               for i,(a,b) in enumerate(shell)]
        for scale,depth,lum in [(.06,-3,.39),(.25,-3,.47),(.44,.8,.68),(.62,2,.95),(.77,1.3,.73),(.86,4.,1.),(.95,4.,1.),(1.,1.,.84),(.94,-2,.67),(.58,-6,.62),(.1,-7,.45)]:
            row=[]
            for a,b in shell:
                u,v=a*scale,b*scale
                x=side*(72+depth+u*.55+v*.055)
                y=u-depth*.62+v*.24
                row.append(point(place(x,y,98+v),shade(skin,lum),'Head'))
            rings.append(row)
        link(rings if side<0 else rings[::-1])
        for path in [[(-3.,-17.),(0.,-9.),(4.,2.),(7.,13.),(5.,18.)],[(3.,2.),(-1.,7.),(-3.,14.)]]:
            tube([(place(side*(75+u*.53+v*.055),u-2+v*.24,98+v),.0017) for u,v in path],shade(skin,.89),'Head',7)
        ell(place(72*side,-9,93),(.0042,.0043,.0075),skin,'Head',n=12)
        ell(place(72*side,-6,77),(.0055,.0067,.0079),shade(skin,.81),'Head',n=12)
        # Recessed ear canal and small inner flap.
        ell(place(74*side,-5,98),(.002,.003,.0068),shade(skin,.19),'Head',n=10)
        # Apply short directional stubble over the transition to the jaw.
        if index in (0,1,2,3,4):
            for i in range(324 if index in (3,4) else 218 if index==2 else 87):
                a=r(.58,1.35)
                z=r(4,27+41*(a-.6))
                x,y,h=surface(a*side,z,section(z))
                if h>60 and a<.82: continue
                tuft=shade(hair,r(.48,2.1) if index!=4 else r(.5,6.6))
                tube([(place(x,y,h),.00019),
                      (place(x+.62*side,y-.34,h-r(.87,2.69)),.00008)],tuft,'Head',3)

    if not lift:
        return
    # Swept fibres with a fine, tapered boundary. Hair roots share the skull
    # surface and turn round the ears. Hair never uses the portrait alpha.
    def comb(t,v):
        edge=hair_edge(t)
        z=edge+(225-edge)*v
        x,y,h=surface(t,z,section(z))
        volume=(.9+.16*sin(19*t-5*v)+.14*sin(48*t-7*v)+.05*sin(89*t+13*v))
        relief=1.-ramp(.44,1.6,abs(t))*.65
        pad=.005+ramp(.0,.19,v)*(.01+lift*volume*.0051)*relief
        if index==3:
            pad+=ramp(.10,.29,v)*(.02*cos(79*t+63*v)+.007*sin(37*v-8*t))
        if index==5:
            pad+=.035*v*cos(2*t-1.6)
        if index==2:
            # Sculpt an asymmetric swept crest. The part narrows into the
            # crown while the nape stays short enough to follow the skull.
            side=ramp(.72,1.52,abs(t))
            roll=bell(t-.22+.44*v,.71)
            part=bell(t-.64-.25*v,.055+.026*v)
            wave=sin(pi*v)**1.35
            crest=sin(pi*v*.79)*roll*(1.-v**5)
            pad+=wave*(.08*roll-.038*part+.013*cos(27*t+v*13))
            pad=max(.008,pad*(1.-.33*side))
            return (x*(1+pad)-16*v*v-7.5*crest,
                    y*(1+pad)+9*v*v-4*crest,
                    h+lift*v+crest*16+wave*(3.3*volume-6*part)-.2)
        if index==0:
            pad+=.033*v*cos(t+1.)
        pad=max(pad,.007+.02*ramp(0,.11,v))
        return (x*(1+pad)+lift*v*v*.49,y*(1+pad),h+lift*v*(.75+.41*volume)-.21*(1-v))
    rows=[]
    for j in range(24):
        row=[]
        for i in range(112):
            t=(i/56-1)*pi;v=j/23
            if index==2: t+=.16*sin(t)*sin(pi*v)*ramp(.82,1.8,abs(t))
            p=comb(t,v)
            base=shade(hair,.8+.22*cos(36*t-5*v)+.15*cos(92*t+v*5))
            # Fine fade around temples and nape. Wider on short crops.
            fade=1-ramp(0.,.38 if index in (1,3) else .14,v)
            if index==2:
                side=ramp(.89,1.9,abs(t))
                fade=1-ramp(.0,.08+.29*side,v)
                base=shade(hair,1.31+.46*cos(32*t+12*v)+.19*cos(80*t+9*v))
            boundary=(.69 if index in (1,3) else .43)+.19*sin(t*97.)
            if index==2: boundary=.47+.12*side+.14*sin(t*97.)
            row.append(point(place(*p),mix(base,skin,fade*boundary),'Head',(t*.083,v*.13)))
        rows.append(row)
    link(rows,True,False)
    faces.append(tuple(rows[-1]))
    if index==2:
        # Layer tapered clumps over the low-frequency shape. Use the same
        # part for both the large locks and the finer lines on their ridges.
        for i in range(94):
            t=(i/47-1)*pi+r(-.016,.016)
            front=1-ramp(.56,1.7,abs(t))
            length=r(.43,.75)+.2*front
            width=r(.029,.069)
            sweep=(.19 if t>.64 else -.49)*front+.15*sin(t)
            tint=r(.81,1.82)
            net=[]
            for j in range(13):
                f=j/12
                u=length*f+(1.-front)*.17*(1.-f)
                a=t+sweep*(1-cos(f*pi*.74))+.027*sin(f*6+5*t)*f
                a=(a+pi)%tau-pi
                row=[]
                for l in range(5):
                    w=(l-2)/2
                    alpha=a+w*width*(.69+.45*sin(pi*f)-.56*f)
                    x,y,z=comb(alpha,u)
                    ridge=(.32+.98*front)*sin(pi*f)**.72*(1.9-2.7*w*w)-.56*(1.-f)**4
                    h=sin(u*pi*.5)
                    pos=place(x+ridge*sin(alpha),y-ridge*cos(alpha),z+h*ridge-.8*(1-f)**5)
                    col=mix(shade(hair,tint*(1.13-.35*w*w)),skin,.105*(1.-front)*(1-f)**4)
                    row.append(point(pos,col,'Head',(t*.083+w*.004,u*.13)))
                net.append(row)
            link(net,False,False)
        # Scatter fine roots into the forehead and side fades. Keep their
        # tips on the swept contour so the silhouette survives a profile view.
        for i in range(396):
            t=r(-1.43,1.43)
            length=r(.075,.32)
            sweep=(.19 if t>.64 else -.52)*(1.-ramp(.44,1.42,abs(t)))+.12*sin(t)
            start=r(-4.3,.5)
            root=[]
            for j in range(6):
                f=j/5
                a=t+sweep*f*length+.012*sin(pi*f)
                x,y,z=comb(a,length*f)
                push=.45+.94*sin(pi*f)
                root.append((place(x+push*sin(a),y-push*cos(a),z+start*(1-f)**3),
                             .000045+.00022*sin(pi*f)))
            tube(root,shade(hair,r(.8,2.4)),'Head',3)
    for i in range(248 if index!=3 else 122):
        t=r(-1.38,1.38);height=r(.21,.98) if index!=3 else r(.18,.42)
        strand=[]
        for k in range(8):
            f=k/7
            a=t+f*(.17+.28*sin(t+.45))
            if index==2:
                a=t+f*(.21 if t>.64 else -.48)*(1-ramp(.6,1.5,abs(t)))+.14*f*sin(t)
            x,y,z=comb(a,height*f)
            offset=sin(pi*f)*(.45 if index==3 else 1.)
            if index==2: offset*=.79
            strand.append((place(x+2*sin(a)*offset,y-1.6*cos(a)*offset,z+1.7*offset-3.1*(1-f)**5),
                           .00009+.00047*offset))
        tube(strand,shade(hair,r(.63,1.62)),'Head',4)
