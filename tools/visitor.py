"""Anatomical sections and surface detail for portrait 2. Units are mm."""

# The mandible sits well behind the upper lip. Keep the cheek broad at the
# level of the eyes and give the vault a rounder sweep above the temples.
SECTIONS = [
    (-11,33, 6,41,38),(-8,39, 3,56,40),(-5,44, 2,64,41),
    (0,51, 1,71,45),(7,56, 1,76,48),(15,60, 1,78,54),
    (24,62, 1,78,55),(34,64, 1,79,59),(47,65, 1,80,66),
    (62,66, 0,77,80),(78,69, 0,77,85),(94,72, 1,78,89),
    (110,72, 2,80,92),(128,72, 3,84,94),(142,73, 4,86,94),
    (157,74, 5,85,91),(172,73, 7,83,87),(185,69, 9,78,81),
    (198,60,10,68,71),(209,47,11,54,56),(216,33,12,39,39),
    (221,18,12,22,22),(223,1,12,1,1)]


def relief(x,z):
    a=abs(x)
    # Continuous orbital rim, soft transition into the temples and cheeks.
    d=6.9*bell(a-32,18)*bell(z-116,12.4)
    d-=4.6*bell(a-27,24)*bell(z-131-.045*(a-25),10)
    d-=2.2*bell(a,13)*bell(z-130,11)
    d+=1.9*bell(a-64,11)*bell(z-131,21)
    d-=5.9*bell(a-41,25)*bell(z-91-.18*(a-35),21)
    d-=1.4*bell(a-25,17)*bell(z-103,7.2)
    d+=.56*bell(a-27,18)*bell(z-99+.18*(a-27),3.7)
    d+=1.25*bell(a-51,13)*bell(z-65,17)

    # Round tip and vertical dorsum. The root blends into the forehead.
    # A continuous section avoids sharp steps at the end of the bridge.
    bridge=14.9*bell(z-94,26)*ramp(67,83,z)
    d-=bridge*bell(a,11.8+.047*(99-z))
    tip=(z-79.1)/9.3
    d-=11.5*exp(-abs(tip)**2.6-(a/11.9)**2.25)
    d-=9.5*bell(a-12.6,6.3)*bell(z-76-.1*a,6.65)
    d-=4.2*bell(a,5.1)*bell(z-72.8,4.4)
    d-=1.5*bell(a,10.8)*bell(z-91,6.7)
    d+=1.2*bell(a,9.3)*bell(z-82,5.7)
    d+=2.7*bell(a,9.7)*bell(z-117,12.7)
    d+=3.2*bell(a-9.2,4.5)*bell(z-73.2-.15*(a-9),2.65)
    d+=.9*bell(a-18.9,3.1)*bell(z-76,6.6)

    # Cushion under the lips, relaxed corners, and a shallow
    # labiomental fold instead of two separate projecting shelves.
    d+=.36*bell(a-19-.37*(73-z),3.7)*bell(z-61,14)
    d-=5.1*bell(a,34)*bell(z-54,18)
    d-=.85*bell(a-4.1,2.4)*bell(z-62,6)
    l=z-(48.+lip_curve(x))
    d-=3.3*bell(a,21)*bell(l-3.1,4.8)
    d+=1.4*bell(a,21)*bell(l,1.6)
    d-=3.65*bell(a,18.3)*bell(l+4.4,4.5)
    d+=1.21*bell(a,18)*bell(z-33,5.4)
    d+=.43*bell(a-26,3.7)*bell(l+1.6,3.3)
    d-=1.22*bell(a,22)*bell(z-15,10.5)
    return d


def lip_curve(x):
    return .32*bell(abs(x)-6,5)-1.12*(x/26)**2


def surface(t,z,sec):
    w,o,d,b=sec
    c=cos(t)
    x=w*sin(t)
    # The jaw rises towards the ear, then blends into the neck behind it.
    jaw=1.-ramp(-6,86,z)
    h=z+(1.-c)*jaw*(24.-4.*ramp(.0,.7,c))
    h+=5.5*bell(z,27)*ramp(.22,.85,c)
    # Ease the underside back into the neck. At the midline the lowest
    # ring meets the throat, leaving a smooth tangency under the chin.
    if z<0: h+=16.5*ramp(-.18,1.,c)*(-z/11)**1.65
    h-=5.*bell(z-33,37)*bell(c+.51,.48)
    h-=10.*ramp(.28,.92,-c)*(1.-ramp(-11,44,z))
    x*=1.-.078*bell(z+4,11)*bell(c+.42,.7)
    # Recess the skull inside each pinna so the concha stays open.
    x*=1.-.091*bell(abs((t+pi)%tau-pi)-1.58,.2)*bell(z-100,29)
    if c<0:
        nape=5.*bell(z-48,27)+11.*bell(z-10,26)
        return x,o-(b-nape)*c,h
    y=o-d*c*(1.+(.16+.12*bell(z-104,40))*(1.-c))
    return x,y+ramp(.08,.51,c)*relief(x,z),h


def ear(side,place):
    # A single folded shell, open on its medial side inside the skull.
    # Local u points towards the back of the head, v towards the crown.
    rings=[]
    shell=[(i/24.,0.) for i in range(1,23)]
    shell+=[(.95,-.22),(.98,-.9),(1.,-2.),(.997,-3.3),(.965,-4.7),
            (.91,-6.),(.79,-8.),(.57,-10.),(.17,-12.)]
    for r0,roll in shell:
        row=[]
        for j in range(60):
            a=tau*j/60
            u=cos(a)*r0
            v=sin(a)*r0
            taper=.83+.17*v+.09*bell(v-.5,.46)
            y=16.8*u*taper+6.6*v+2.+2.45*bell(v+.57,.36)
            z=100+30*v+1.25*u
            # Roll the helix into the scapha. The antihelix forks above
            # the concha, leaving the central bowl in shadow.
            helix=bell(min(r0,.9)-.88,.113)*ramp(-.86,-.38,v)
            bowl=bell(u+.18,.41)*bell(v+.1,.33)
            fold=bell(u-.38+.68*v*v,.15)*bell(v,.6)
            fork=bell(u+.75*v-.17,.13)*bell(v-.4,.24)
            lobe=bell(v+.75,.26)
            tragus=bell(u+.6,.2)*bell(v+.13,.23)
            depth=3.0*helix-4.3*bowl+4.5*fold+3.3*fork+4.2*lobe+5.*tragus
            x=side*(73.+depth+6.6*u+2.65*v+roll)
            shade_factor=.78+.13*helix-.64*bowl+.17*fold+.14*lobe
            col=shade(paint('a8664c'),shade_factor)
            row.append(point(place(x,y,z),col,'Head',(u*.03,v*.04)))
        rings.append(row)
    link(rings if side<0 else rings[::-1])


def hair_edge(t):
    # A shallow centre dip and uneven recesses above the temples. The
    # sideburns taper gradually into the crop just in front of the ears.
    t=(t+pi)%tau-pi
    a=abs(t)
    h=linear([(0,181),(.36,184),(.59,181),(.78,174),(.92,159),
              (1.07,146),(1.2,126),(1.31,122),(1.44,135),(1.64,136),
              (1.86,122),(2.07,91),(2.28,79),(2.75,67),(pi,65)],a)
    return h+1.6*sin(8*t+.3)+1.2*cos(14*t)+.64*sin(23*t)-4.5*bell(t+.8,.22)


def hair(place,section):
    # Follow the same vault as the face. Distances along the scalp use
    # latitude rather than height to keep the width of locks at the crown.
    def scalp(t,v,offset=0):
        edge=hair_edge(t)
        angle=math.acos(clamp((edge-119)/104.)) if edge>=119 else pi*.5+(119-edge)/104.
        latitude=angle*(1.-v)
        z=119+104*cos(latitude)
        if edge<119: z+=(edge-119-104*cos(angle))*(1.-v)**4
        x,y,h=surface(t,z,section(z))
        front=bell(t,.98)
        side=bell(abs(t)-1.4,.74)
        swell=ramp(-.025,.31,v)
        flow=t+.24*sin(v*3)
        waves=(1.65*sin(9*flow+1.8*v)+1.*sin(18*t-5*v+.4)+.48*cos(31*flow))
        thickness=.18+swell*(5.+2.*side+5.*front+waves*.62)
        thickness+=2.3*front*bell(v-.23,.18)
        elevation=bell(t+.29,.57)*bell(v-.43,.31)
        direction=sin(latitude)
        radius=(thickness+offset)*direction
        x+=radius*sin(t)-3.4*v*v
        y-=radius*cos(t)
        h+=cos(latitude)*(offset+swell*(5+3.1*front+waves*.62)*direction+8*v*v)+4.4*elevation
        return x,y,h

    def hair_point(t,v,offset,tone):
        x,y,z=scalp(t,v,offset)
        # Reuse the hair in the source portrait. The sample stays inside
        # the locks, clear of the forehead and the studio backdrop.
        u=linear([(-pi,580),(-2.16,942),(-1.07,281),(0.,632),
                  (1.04,968),(2.14,326),(pi,580)],(t+pi)%tau-pi)
        u+=(632-u)*.26*v
        base=linear([(190,388),(255,334),(334,305),(378,228),(413,177),
                     (469,151),(565,160),(627,182),(710,157),(827,150),
                     (890,167),(926,209),(974,301),(1070,365)],u)
        top=20+.0008*(u-620)**2
        y_tex=base+(top-base)*sin(clamp(v)*2.35)
        # Break up the long vertical projection at the nape.
        rear=ramp(1.8,2.4,abs((t+pi)%tau-pi))
        u+=rear*(14*sin(16*v+2*t)+23*cos(6*v-4*t))
        tone*=1.-.37*rear
        uv=((2+u/1254.)/3.,y_tex/(-2*1254.)+1.)
        fade=(1.-ramp(-.01,.115,v))*(.91+.09*ramp(.8,1.37,abs(t)))
        return point(place(x,y,z),(tone,fade,0.,14),'Head',uv)

    rows=[]
    for j in range(32):
        row=[]
        for i in range(160):
            t=(i/80-1)*pi
            v=(j/31)**1.17
            row.append(hair_point(t,v,-.72,.60))
        rows.append(row)
    link(rows,True,False)
    faces.append(tuple(rows[-1]))

    # Locks grow from staggered roots. A raised rounded centre fades
    # into the scalp on both sides and rolls into a tapered end.
    for i in range(135):
        t=(i/67.5-1)*pi+r(-.018,.018)
        front=bell(t,1.05)
        root=r(.04,.12) if i%3 else r(.12,.49)
        length=min(.98-root,r(.29,.57)+.21*front)
        sweep=(.32 if t>.39 else -.42)*front+.22*sin(t)
        sweep+=r(-.2,.17)
        phase=r(0,tau)
        width=r(.041,.094)
        rise=r(.52,1.32)+1.*front
        wave=r(.038,.11)
        tone=r(.59,.99)
        net=[]
        for j in range(17):
            f=j/16
            arch=sin(pi*f)
            v=root+length*f
            a=t+sweep*f+wave*sin(phase+f*7.2)*arch
            row=[]
            for l in range(5):
                w=(l-2)/2
                alpha=a+w*width*(.32+.81*arch-.23*f)
                offset=rise*(1.-w*w)*arch**.84-.79
                row.append(hair_point(alpha,v,offset,tone*(1.-.20*w*w)))
            net.append(row)
        link(net,False,False)

    # Fine irregular strands break up the temple, forehead and silhouette.
    for i in range(360):
        t=r(-pi,pi) if i%3 else r(-1.23,1.23)
        length=r(.11,.43)
        root=r(-.011,.036) if i%3 else r(.09,.55)
        sweep=(.28 if t>.4 else -.49)*bell(t,1.03)+.23*sin(t)+r(-.15,.15)
        rise=r(.52,1.42)
        strand=[]
        for j in range(9):
            f=j/8
            a=t+sweep*f+.032*sin(7*f)*sin(pi*f)
            p=scalp(a,root+length*f,rise*sin(pi*f)+.23)
            strand.append((place(*p),.000072+.00018*sin(pi*f)))
        tube(strand,shade(paint('241a17',9),r(.45,1.73)),'Head',3)

    # Broken roots follow the growth direction of the part. Short tapered
    # ribbons start inside the skin, come forwards and tuck into the crown.
    for i in range(540):
        t=r(-1.6,1.6)
        start=r(-.051,.015)*(.97-.75*ramp(.78,1.42,abs(t)))
        arc=r(.077,.216)
        sweep=r(.06,.16)*(1. if t>.35 else -1.)
        width=r(.0018,.0085)
        tone=r(.51,.91)
        net=[]
        for j in range(7):
            f=j/6.
            a=t+sweep*(1-cos(f*pi*.54))
            v=start+f*arc
            net.append([hair_point(a+side*width*(.12+f),v,.3+1.3*sin(pi*f),tone)
                        for side in (-1,1)])
        link(net,False,False)


def eyewear(place):
    """Smoked lenses, rolled rims and temples, all in head joint space."""
    gunmetal=paint('414449',3)
    polish=paint('989891',3)
    acetate=paint('1b1a1b',6)

    def wire(path,material,n=10):
        tube([(place(x,y,z),radius*.001) for x,y,z,radius in path],material,'Head',n)

    # A shallow arch with the feet tucked into the nasal side of the rims.
    wire([(x,-95.7+.022*x*x,121.6-.046*x*x,.99-.18*bell(x,5))
          for x in range(-10,11)],gunmetal,12)
    for side in (-1,1):
        # Both surfaces are dished, with a steep bevel at the cut edge.
        # The rim follows the same section instead of intersecting a flat disc.
        def section(a,radius):
            u=math.copysign(abs(cos(a))**.91,cos(a))*radius
            v=math.copysign(abs(sin(a))**(.79 if sin(a)>0 else .96),sin(a))*radius
            x=35.55+27.65*u+1.65*v
            y=-95.7+18.7*(x/65)**2+2.15*radius**2-1.18*v
            z=115.65+14.2*v+1.66*u-.56*u*u
            return side*x,y,z,v

        angles=[-side*tau*i/64 for i in range(64)]
        rings=[]
        bevel=[(.979,.05),(1.,.32),(1.,1.21),(.979,1.52)]
        layers=[(i/12.,0.) for i in range(1,12)]+bevel+[(i/8.,1.57) for i in range(7,0,-1)]
        for radius,depth in layers:
            ring=[]
            for a in angles:
                x,y,z,v=section(a,radius)
                ring.append(point(place(x,y+depth,z),(.5+.5*v,0.,0.,15),'Head',
                                  (.5+.5*radius*cos(a),.5+.5*v)))
            rings.append(ring)
        link(rings)

        rim=[]
        for a in angles+[angles[0]]:
            x,y,z,v=section(a,1.)
            rim.append((x,y+.77,z,.81+.17*v))
        wire(rim,gunmetal,12)
        # Each nose pad has a dogleg support and a soft, oval contact face.
        wire([(side*x,y,z,w) for x,y,z,w in [
            (8.3,-93,116,.71),(10.6,-90.5,114.3,.51),(11,-86.5,113,.52),
            (10.4,-84,110.5,.65)]],gunmetal)
        ell(place(9.6*side,-82.4,109.8),(.0014,.0032,.0052),paint('584c43',6),'Head',
            (.21,-side*.25,-side*.34),16)

        def arm(path,material):
            wire([(side*x,y,z,w) for x,y,z,w in path],material,12)
        arm([(62.45,-76.3,117.7,1.87),(65,-74,118,1.69),(67.8,-70,118.4,1.47),
             (69.5,-66,118.85,1.42)],gunmetal)
        # Pin, hinge barrel, raised cap and the small inlaid temple stripe.
        arm([(69.5,-66,116.7,1.52),(69.5,-66,121.1,1.52)],gunmetal)
        arm([(69.5,-66,121.1,.85),(69.5,-66,121.34,.85)],polish)
        arm([(69.5,-66,118.85,1.72),(71,-61,119.35,1.84),(72.4,-54,120,1.66),
             (73.3,-46,121,1.21),(74,-33,122.4,1.14),(74.2,-23,123.65,1.20),
             (74.1,-13,125,1.21),(74.,-6,125.65,1.25)],gunmetal)
        arm([(72.7,-61,119.35,.43),(73.88,-54,120,.35),(74.5,-47,120.9,.15)],polish)
        arm([(74.1,-14,124.9,1.23),(74.,-9,125.62,1.64),(73.7,-1,126.3,1.83),
             (73.,6,126.,1.91),(72.6,11,124,1.98),(72.2,15,120.3,2.1),
             (71.8,18,114.5,2.26),(70.,18.5,110,2.3),(68.,18.,107,1.7),
             (67.,18.,106.,.55)],acetate)
