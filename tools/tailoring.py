"""Original uniforms, riding coat and footwear for the shared rig.

Loaded by rig.py. Garments are drafted in metres. The same curved pattern
is sampled for the shell, inset panels, edge seams and pocket flaps, so
those layers keep their distance even on bent shoulders. Every accessory
belongs to the skin, including buttons and stitched edges.
"""

# Navy serge, oxblood waxed leather and midnight calfskin.
_shell = {0: paint('31404c',1), 1: paint('51332f',2), 4: paint('292e36',2)}
_facing = {0: paint('1c2832',1), 1: paint('2e2423',2), 4: paint('16181e',2)}
_pants = {0: paint('252d38',1), 1: paint('302e31',1), 4: paint('252731',1)}
_brass = paint('c79c58',3)
_pewter = paint('aaa79e',3)
_binding = paint('191c21',2)
_glove = paint('29282a',2)
_silk = paint('6e2632',1)


def _bell(t):
    return exp(-t*t)


def _profile(knots,z):
    for p,q in zip(knots,knots[1:]):
        if z<=q[0]:
            f=clamp((z-p[0])/(q[0]-p[0]))
            return tuple(a+(b-a)*f for a,b in zip(p[1:],q[1:]))
    return knots[-1][1:]


def _edge(points,col,owner,width=.0016):
    tube([(p,width) for p in points],col,owner,6)


def _patch(net,col,owner):
    """Align the warp with the long axis of the strip, trim both edges."""
    rows=[]
    for strip in net:
        row=[]
        for i,p in enumerate(strip):
            c=shade(col,.65 if i in (0,len(strip)-1) else 1.)
            row.append(point(p,c,owner))
        rows.append(row)
    link(rows,False,False)


def _contour(shape,levels,count,material,owner):
    rows=[]
    for z in levels:
        row=[]
        for i in range(count):
            angle=tau*(i/count-.5)
            p,lum=shape(angle,z)
            row.append(point(p,shade(material,lum),owner,(angle*.093,p[2])))
        rows.append(row)
    link(rows)


def _stud(p,col,owner,radius=.008):
    x,y,z=p
    ell(p,(radius*1.17,.003,radius*1.17),_binding,owner,n=10)
    ell((x,y-.003,z),(radius,.004,radius),col,owner,n=10)


def _coat_weight(z):
    return trunk(min(z,1.44))


def _jacket(role):
    # The front panels are creased towards the waist and under the arms.
    visitor=role==4
    officer=role==0
    body=_shell[role]
    facing=_facing[role]
    profile=[(.836,.189,.132,-.003),(.844,.193,.139,-.004),(.952,.177,.129,-.003),
             (1.035,.162,.116,0.),(1.121,.163,.114,-.002),(1.205,.18,.115,-.004),
             (1.278,.195,.127,-.007),(1.34,.213,.137,-.006),(1.405,.225,.129,-.002),
             (1.45,.228,.111,.002),(1.474,.214,.099,.005),(1.50,.144,.084,.005),
             (1.521,.084,.075,.004)]
    hem=.865 if officer else .915 if visitor else .911

    def shape(a,z,offset=0):
        width,depth,y=_profile(profile,z)
        width+=.018*clamp((.935-z)*17)
        depth+=.009*clamp((.935-z)*17)
        if visitor:
            width+=.014*clamp((1.39-z)*4)-.012*_bell((z-1.071)/.11)
            depth+=.008-.006*_bell((z-1.08)/.10)
        elif role==1:
            width+=.008
        side=sin(a)
        front=cos(a)
        u=abs(side)
        # Long stress folds from the armholes, lighter folds above the hip.
        roll=.004*sin(12*a+18*z)*_bell((z-1.026)/.22)
        roll+=.008*sin(19*u+4*z)*_bell((z-1.21)/.2)*u
        roll+=.007*sin(82*z+6*u+side)*_bell((z-1.145+.088*side)/.079)*u
        roll-=.007*_bell((z-1.317+.214*u)/.016)*_bell((u-.56)/.24)
        roll-=.005*_bell((z-1.356+.144*u-.012*side)/.019)*_bell((u-.77)/.22)
        roll+=.008*_bell((z-1.282+.203*u)/.017)*_bell((u-.72)/.28)
        roll+=.005*sin(65*z+6*a)*_bell((z-.94)/.065)
        roll-=.005*_bell((u-.59-.23*(z-1.2))/.046)
        roll-=.005*_bell((abs(a)-2.36)/.056)
        if visitor:
            roll*=.52+.48*clamp((abs(z-1.012)-.03)/.08)
            # Compression above the belt. Tension runs diagonally away
            # from each shoulder blade and meets the centre back seam.
            roll-=.008*_bell((z-1.071-.049*u-.012*side)/.013)
            roll+=.008*_bell((z-1.052-.048*u-.012*side)/.013)
            roll+=.004*_bell((z-1.222+.109*u)/.019)
            if front<0:
                roll-=.009*_bell(side/.15)*_bell((z-1.29)/.19)
                roll+=.011*_bell((u-.48)/.25)*_bell((z-1.334)/.101)
                roll-=.009*_bell((z-1.201-.188*u+.014*side)/.018)*_bell((u-.48)/.35)
                roll+=.005*_bell((z-1.176-.188*u+.014*side)/.016)
        lum=1.+roll*27.-.26*u*_bell((z-1.322)/.136)
        if front>0:
            lum-=.32*_bell(side/.34)*clamp((z-1.16)*11)
        bulge=roll+offset
        p=((width+bulge)*math.copysign(abs(side)**.88,side),
           y-(depth+bulge)*math.copysign(abs(front)**.88,front),z)
        return p,lum

    def front(x,z,lift):
        width=_profile(profile,z)[0]
        if visitor: width+=.014*clamp((1.39-z)*4)-.012*_bell((z-1.071)/.11)
        elif role==1: width+=.008
        a=math.asin(math.copysign(clamp(abs(x/width))**(1/.88),x))
        return x,shape(a,z)[0][1]-lift,z

    def cloth(rows,col,lift,bow=.002,trim=None):
        net=[]
        for z,left,right in rows:
            net.append([front(left+(right-left)*i/6,z,lift+bow*sin(pi*i/6)) for i in range(7)])
        _patch(net,col,_coat_weight)
        if trim:
            _edge([row[-1] for row in net],trim,_coat_weight)

    levels=[hem,hem+.006]+[z*.001 for z in range(int(1000*hem)+15,1450,13)]
    levels+=[1.45,1.462,1.474,1.488,1.5,1.514,1.521]
    if visitor:
        levels=sorted(levels+[(l+r)/2 for l,r in zip(levels,levels[1:]) if 1.<l<1.38])
    _contour(shape,levels,72 if visitor else 48,body,_coat_weight)
    # Back yoke, centre seam, side darts and hem binding.
    row=[shape(pi+i*.048,1.407-.041*cos(i*.083),.002)[0] for i in range(-32,33)]
    if not visitor: _edge(row,facing,'Chest',.0036)
    dart_levels=[z for z in levels if z>=1.] if visitor else levels
    _edge([shape(pi,z,.001)[0] for z in dart_levels],facing,_coat_weight)
    if not visitor:
        _edge([shape(i*tau/56,hem+.007,.001)[0] for i in range(57)],facing,'Pelvis',.002)
    for s in (-1,1):
        for a in (2.37,1.42):
            _edge([shape(s*(a+.065*sin(7*z)),z,.001)[0] for z in dart_levels[:-5]],facing,_coat_weight,.0017)
        # Slanted hand pockets with welt and raised piping.
        path=[]
        for i in range(13):
            t=i/12
            a=s*(.555+t*.58)
            z=.93+t*.056 if officer else (.939+t*.044 if visitor else .977+t*.111)
            path.append([shape(a,z+k,.005+.003*sin(j*pi/4))[0]
                         for j,k in enumerate((-.015,-.012,0,.012,.014))])
        _patch(path,facing,_coat_weight)
        _edge([line[3] for line in path],shade(body,1.55),_coat_weight,.002)
        if not officer:
            _edge([line[2] for line in path],iron,_coat_weight,.0015)
            _stud(path[-2][2],_pewter,_coat_weight,.004)

    # The shirt front follows the chest. The upper rows wrap into a
    # curved neckline so the collar rolls behind the chin, even in profile.
    inset=paint('9baeb3',1) if officer else paint('333339',1) if visitor else paint('29282b',1)
    shirt=[]
    start=1.139 if officer or visitor else 1.305
    for j in range(31):
        u=j/30
        row=[]
        for i in range(25):
            t=i/12-1
            x=t*(.004+.08*u**.8)
            z=start+(1.516-start)*u-.019*(1.-t*t)*u**4
            roll=.0018*sin(16*t+5*u)+.0012*sin(29*t-7*u)
            roll+=.0032*_bell((u-.71+.137*abs(t))/.038)
            roll-=.0026*_bell((u-.78-.132*t)/.025)
            roll+=.0028*_bell((u-.947-.025*sin(t*4))/.026)
            roll*=.52+.48*abs(t)
            lum=1.+roll*63.-.56*abs(t)**3-.32*_bell((u-.964)/.061)
            row.append(point(front(x,z,.007+roll),shade(inset,lum),_coat_weight,(x,z)))
        shirt.append(row)
    link(shirt,False,False)

    # Model both the outside of the collar and its turned inner edge.
    collar_net=[]
    for j in range(13):
        u=j/12
        row=[]
        for i in range(64):
            a=pi*(i/32-1)
            t=cos(a)
            curve=max(0.,t)
            level=1.536 if officer else 1.546
            if visitor:
                level+=.014+.036*((1.-t)*.5)**2
            z=1.482+(level-1.482)*u
            z-=curve**3*(.011 if officer else .013)*u
            z+=.0021*sin(a*3+u*1.35)
            roll=.003*sin(12*u+sin(7*a))*(.2 if officer else 1.)
            roll+=.0015*sin(25*a+u*2)
            roll-=.021*_bell((1.-u)/.086)
            if visitor:
                roll+=.003*sin(4*a+11*u)+.0012*sin(29*a)*_bell((u-.71)/.22)
            x=sin(a)*(.082-.011*u+roll)
            y=-t*(.088-.018*u+roll+(.014 if officer else .023)*curve**3)
            col=shade(inset,.94+16*roll-.31*_bell(u/.17))
            row.append(point((x,y,z),col,blend('Chest','Neck',.44*u),(a*.075,z)))
        collar_net.append(row)
    link(collar_net,True,False)
    if officer:
        # A four-in-hand knot with the dimple running into the blade.
        cloth([(1.164,-.002,.002),(1.219,-.022,.022),(1.286,-.025,.025),
               (1.337,-.022,.022),(1.426,-.015,.015),(1.466,-.012,.013)],_silk,.015,.006)
        knot=[]
        for z,w,d in [(1.454,.009,.021),(1.461,.013,.024),(1.467,.012,.026),
                      (1.487,.024,.028),(1.497,.023,.025),(1.501,.021,.01)]:
            row=[]
            for i in range(13):
                t=i/6-1
                pinch=.007*_bell(t/.26)*_bell((z-1.465)/.012)
                bow=.006*(1.-t*t)
                lift=d+bow-pinch+.0014*sin(7*t)
                p=front(w*t+.001,z+.0017*t,lift)
                row.append(point(p,shade(_silk,.96+28*(bow-pinch)),'Chest'))
            knot.append(row)
        link(knot,False,False)
        for s in (-1,1):
            wing=[]
            for z,left,right,depth in [(1.406,.042,.044,.017),(1.427,.036,.054,.021),
                                       (1.469,.018,.069,.023),(1.487,.012,.078,.024),
                                       (1.501,.021,.082,.022),(1.512,.036,.079,.019),
                                       (1.522,.053,.074,.012),(1.527,.062,.07,.006)]:
                row=[]
                for i in range(9):
                    u=i/8
                    p=front(s*(left+(right-left)*u),z,depth+.005*sin(pi*u)-.007*u*u)
                    row.append(point(p,shade(inset,.8+.32*sin(pi*u)),'Chest'))
                wing.append(row)
            link(wing,False,False)
            for k in (0,-1):
                _edge([vs[j[k]] for j in wing],shade(inset,.58),'Chest',.001)
    else:
        _edge([vs[idx] for idx in collar_net[9]+[collar_net[9][0]]],
              shade(inset,1.3),'Neck',.0017)
        if visitor:
            # Concealed placket and snap fasteners on the visitor's knit.
            for s in (-1,1):
                path=[front(s*.011,z,.012) for z in (1.255,1.288,1.32,1.36,1.392,1.428,1.46,1.489)]
                _edge(path,_binding,'Chest',.002)
            for z in (1.364,1.421,1.473):
                _stud(front(0,z,.011),iron,'Chest',.0045)
    if officer or visitor:
        for s in (-1,1):
            leaf=[(1.114,.002,.003),(1.16,.007,.026),(1.236,.023,.056),
                  (1.288,.031,.081),(1.338,.041,.107),(1.39,.049,.133),
                  (1.422,.057,.151),(1.439,.064,.107)]
            collar=[(1.416,.060,.094),(1.441,.062,.141),(1.461,.064,.127),
                    (1.487,.068,.099),(1.513,.071,.077)]
            for panel in (leaf,collar):
                cloth([(z,s*a,s*b) for z,a,b in panel],facing,.013,.008,shade(body,1.46))
        # Double welt and brass buttons in pairs on the officer's coat.
        for s in (-1,1):
            for z in (.951,1.034,1.114,1.19):
                _stud(front(.052*s,z,.009),_brass if officer else iron,_coat_weight,.009)
        _edge([front(-.02,z,.006) for z in levels if z<1.135],facing,_coat_weight,.002)
    if officer:
        for s in (-1,1):
            # Epaulettes, cuff pins and a satin breast welt.
            strap=[]
            for x,z in [(.084,1.524),(.099,1.52),(.155,1.501),(.212,1.485)]:
                strap.append([(x*s,y,z-.007*(y/.03)**2) for y in (-.033,-.027,0.,.027,.033)])
            _patch(strap,facing,'Chest')
            ell((s*.106,0,1.519),(.008,.008,.004),_brass,'Chest',n=10)
            for x,z in [(.163,1.5),(.177,1.496)]:
                _edge([(x*s,-.027,z-.003),(x*s,0,z+.002),(x*s,.027,z-.003)],_brass,'Chest',.0022)
            cloth([(1.307,.109*s,.181*s),(1.311,.108*s,.182*s),
                   (1.324,.11*s,.18*s)],facing,.009,.003)
        for i,c in enumerate([_brass,_silk,_pewter,_brass]):
            x=.112+i*.012
            cloth([(1.342,x,x+.012),(1.355,x,x+.012)],c,.012)
        # Enamel shield and inset rosette. Follow the surface under the arm.
        for w,c,d in ((1.,_brass,.012),(.8,paint('263e4c',3),.015)):
            cloth([(1.35+h*w,-.14-u*w,-.14+u*w)
                   for h,u in [(-.022,.001),(-.011,.015),(.012,.017),(.016,.006),(.019,.003)]],
                  c,d,.001)
        _stud(front(-.14,1.35,.018),_brass,'Chest',.007)
        for i in (-1,1):
            _edge([front(-.14+i*x,1.348+z,.017) for x,z in [(.002,0),(.01,.005),(.012,.011)]],
                  _brass,'Chest',.0016)
        _edge([front(x,1.312,.021) for x in (-.021,0,.021)],_brass,'Chest',.0032)
    if role==1:
        # Cropped rider jacket over a charcoal collar. The asymmetric
        # zipper runs into the folded storm flap.
        for s in (-1,1):
            cloth([(1.295,.002*s,.003*s),(1.344,.021*s,.039*s),
                   (1.402,.041*s,.118*s),(1.446,.059*s,.151*s),
                   (1.484,.072*s,.109*s),(1.51,.068*s,.079*s)],facing,.016,.009,shade(body,1.51))
            _stud(front(.127*s,1.449,.025),_pewter,'Chest',.006)
            _edge([front(s*x,1.29+x*.33,.008) for x in (.064,.094,.132,.167)],facing,'Chest',.007)
            _edge([front(s*x,1.29+x*.33,.015) for x in (.064,.094,.132,.167)],iron,'Chest',.0018)
        zipline=[(min(.047,(1.292-z)*.216),z) for z in levels if z<1.308]
        for dx,col,radius in [(0,facing,.009),(-.003,iron,.002),(.003,_pewter,.002)]:
            _edge([front(x+dx,z,.009+(.008 if dx else 0)) for x,z in zipline],col,_coat_weight,radius)
        _edge([front(0,1.295,.023),front(-.003,1.266,.027)],_pewter,'Chest',.004)
        _contour(lambda a,z: shape(a,z,.006),[hem+.003,hem+.006,hem+.021,hem+.038],48,facing,'Pelvis')
        _edge([shape(i*tau/50,hem+.032,.003)[0] for i in range(51)],facing,'Pelvis',.006)
    if visitor:
        _visitor_shell(shape)
        visitor_details()


def _visitor_shell(shape):
    # A two-layer rain guard breaks over the shoulder blades. Give the
    # free lower edge a real return rather than painting a line on it.
    def guard(a,t,h=0.):
        peak=_bell(a/.20)
        bottom=1.327+.069*(abs(a)/1.52)**1.44-.024*peak
        z=bottom+(1.487-bottom)*t
        lift=(.014-.007*t+.004*_bell((t-.05)/.1))*(1.-.7*t**4)
        lift+=.003*sin(10*a+4*t)*(1-t)
        lift-=.018*clamp((abs(a)-1.38)/.14)
        p,l=shape(pi+a,z,lift+h)
        return p,l*(.76+.22*_bell((t-.24)/.28))
    rows=[]
    for t,h in [(0,-.021),(0,-.005),(.008,-.001)]+[(j/18,0) for j in range(1,19)]:
        row=[]
        for i in range(-38,39):
            a=i*.04
            p,l=guard(a,t,h)
            c=shade(_shell[4],l*(.45 if h else 1.))
            row.append(point(p,c,_coat_weight,(a*.18,p[2])))
        rows.append(row)
    link(rows,False,False)
    _edge([guard(i*.04,.013)[0] for i in range(-38,39)],_binding,_coat_weight,.002)
    _stitches([guard(i*.02,.056,.0006)[0] for i in range(-75,76)],_coat_weight)
    for s in (-1,1):
        for a in (.70,.738):
            _edge([guard(s*(a+.11*t),t,.001)[0] for t in (j/18 for j in range(19))],
                  _facing[4],_coat_weight,.0017)
    # Centre stud and a short leather tab secure the point of the cape.
    tab=[]
    for t,w in [(.06,.018),(.086,.048),(.17,.067),(.49,.067),(.54,.054)]:
        tab.append([guard(i*w/4,t,.003)[0] for i in range(-4,5)])
    _patch(tab,_binding,_coat_weight)
    x,y,z=guard(0,.15,.006)[0]
    ell((x,y,z),(.006,.003,.006),_gunmetal,_coat_weight,n=10)

    # Fit the leather belt to the same cinched profile as the coat.
    # All parts follow the same skin weights, including the buckle.
    belt_colour=paint('211f21',2)
    def belt(a,t,h=0.):
        z=.988+.047*t+.002*sin(a+.7)
        raised=.009+.0015*sin(pi*t)
        p,l=shape(a,z,raised+h)
        return p,l
    rows=[]
    for t,h in [(0,-.013),(0,-.002),(.045,0),(.24,0),(.76,0),(.955,0),(1,-.002),(1,-.013)]:
        row=[]
        for i in range(80):
            a=i*tau/80
            p,l=belt(a,t,h)
            row.append(point(p,shade(belt_colour,l*(.5 if h else 1.)),_coat_weight,(a*.165,p[2])))
        rows.append(row)
    link(rows,True,False)
    for t in (.1,.9):
        _edge([belt(i*tau/80,t)[0] for i in range(81)],paint('473b32',2),_coat_weight,.0009)
    for s in (-1,1):
        for a in (.52,1.51,2.77):
            net=[]
            for t,h in [(-.22,-.008),(-.11,.004),(.08,.008),(.92,.008),(1.11,.004),(1.22,-.008)]:
                net.append([belt(s*a+i*.028,t,h)[0] for i in range(-2,3)])
            _patch(net,_facing[4],_coat_weight)
            _edge([net[1][2],net[1][3]],_thread,_coat_weight,.0012)
        _edge([belt(s*.188,t,.007)[0] for t in (.087,.5,.913)],_gunmetal,_coat_weight,.004)
    for t in (.087,.913):
        _edge([belt(.047*i,t,.007)[0] for i in range(-4,5)],_gunmetal,_coat_weight,.004)
    _edge([belt(.06*i,.5,.008)[0] for i in range(-1,5)],_gunmetal,_coat_weight,.0029)


_thread=paint('7c6f5c',1)
_gunmetal=paint('99866b',3)


def _stitches(points,owner):
    # Short runs of thread sit just above the panel surface.
    for a,b in zip(points[::2],points[1::2]):
        _edge([a,b],_thread,owner,.00075)


def _coat_tails(s,side):
    # Narrow at the hip with a sloping front cutaway and a rear riding
    # vent. The high yoke stays with the pelvis, then transfers gradually
    # into the leg so a stride lifts the tail without splitting the back.
    def panel(u,t,h=0.):
        a=(.083+.831*u**.73)*(1-t)+(pi-.006-.138*u*u)*t
        hem=clamp((u-.04)*4)
        roll=.021*sin(10*a+2*u+.25*s)+.018*sin(19*a-6*u)
        roll+=.049*_bell((a-2.54+.12*u)/.12)-.083*_bell((a-2.41+.11*u)/.091)
        roll-=.064*_bell((a-1.6-.21*u)/.114)
        roll-=.048*_bell((a-1.11-.195*u-.03*s)/.089)
        roll*=.3+.7*hem
        roll+=.016*sin(53*u-7*a)*_bell((u-.136)/.116)
        waist=clamp(u*6)
        radius=.185+.055*waist+.045*u+.011*_bell((u-.34)/.17)
        depth=.133+.048*waist+.028*u+.009*_bell((u-.31)/.22)
        kick=.077*u*u*(1+.21*sin(4*a+.34*s))
        x=s*((radius*(1+roll)+h)*sin(a)+.008*u)
        y=-(depth*(1+roll)+h)*cos(a)+kick
        z=.962-.65*u+.087*u*(1-t)**5+.011*u*sin(8*a+.27*s)
        w=clamp((u-.08)*1.75)
        w=(w*w*(3-2*w))*(.60-.19*t)
        return (x,y,z),{'Pelvis':1.-w,'Thigh'+side:w},a,1+roll*4
    net=[]
    n=48
    for j in range(41):
        u=j/40
        row=[]
        for i in range(n+1):
            t=i/n
            p,weight,a,l=panel(u,t)
            col=_facing[4] if i in (0,1,n-1,n) or j>=39 else _shell[4]
            row.append(point(p,shade(col,l),weight,(a*.225,p[2])))
        net.append(row if s<0 else row[::-1])
    link(net,False,False)
    # Turn under the facings and vent hems. Use the same weights on each
    # return so no edge becomes detached during large steps.
    borders=[[(u/40,t) for u in range(41)] for t in (0,1)]
    borders.append([(1,t/n) for t in range(n+1)])
    for path in borders:
        ribbon=[]
        for u,t in path:
            row=[]
            for h in (.0,-.002,-.006):
                p,w,a,l=panel(u,t,h)
                row.append(point(p,shade(_facing[4],l),w))
            ribbon.append(row)
        link(ribbon,False,False)


def visitor_details():
    for s,side in [(-1,'L'),(1,'R')]:
        _coat_tails(s,side)
        # A low brow, softened corners and a tapered lower rim. The bridge
        # and both temple hinges end on the same curved surface as the glass.
        frame=paint('353139',3)
        enamel=paint('231f24',2)
        def lens(u,a):
            def soften(v,exponent):
                return math.copysign(abs(v)**exponent,v)
            dx=soften(cos(a),.68)
            dz=soften(sin(a),.61 if sin(a)>0 else .78)
            x=.034+u*(.0262*dx+.0015*dz)
            z=1.670+u*(.0153*dz+.0017*dx-.001*dx*dx)
            y=-.105+.021*(x/.065)**2+.0022*u*u-.002*dz*u
            return s*x,y,z
        net=[]
        for j in range(1,10):
            ring=[]
            for i in range(52):
                p=lens(j/9,-s*tau*i/52)
                tint=clamp(.48+(p[2]-1.67)*31)
                ring.append(point(p,mix(paint('332e29',3),paint('111c24',3),tint),'Head'))
            net.append(ring)
        link(net,True,False)
        faces.append(tuple(reversed(net[0])))
        rim=[vs[i] for i in net[-1]]
        _edge(rim+[rim[0]],frame,'Head',.0012)
        _edge([lens(1.02,pi*i/32) for i in range(33)],enamel,'Head',.00155)
        hinge=lens(1.,.11)
        tube([(hinge,.0021),((s*.067,-.079,1.676),.0028),
              ((s*.074,-.056,1.678),.0025),((s*.077,-.029,1.677),.0019),
              ((s*.077,-.013,1.675),.0019),((s*.074,.002,1.664),.0022)],frame,'Head',10)
        _edge([hinge,(s*.067,-.079,1.678),(s*.074,-.056,1.68)],_pewter,'Head',.0006)
        for t in (0.,.20):
            x,y,z=lens(1.,t)
            ell((x,y-.001,z),(.00087,.00075,.00087),_pewter,'Head',n=8)
        _edge([lens(1.,pi-.19),(s*.004,-.105,1.676),(0.,-.106,1.677)],frame,'Head',.00145)
        tube([(lens(1.,pi+.2),.001),((s*.01,-.096,1.663),.0013),
              ((s*.011,-.092,1.658),.0021)],frame,'Head',8)
    # Split collar lifted above the shoulders at the back.
    rows=[]
    for i in range(7):
        u=i/6
        row=[]
        for j in range(42):
            a=.68+(tau-1.36)*j/41
            crease=.0023*sin(7*a+4*u)+.002*sin(16*a-3*u)
            crease+=.0034*sin(12*u+.8*sin(3*a))*_bell((u-.46)/.37)
            z=1.462+(.095-.057*cos(a)+.003*cos(a*6))*u
            # Flare the collar foot behind the neck and roll it over the
            # top of the rain guard. The two edges tuck under the lapels.
            flare=.016*_bell((u-.27)/.19)*max(0.,-cos(a))
            x=(.117-.027*u+crease+flare)*sin(a)
            y=-(.113-.038*u+crease+flare)*cos(a)+.006*u
            row.append(point((x,y,z),shade(_facing[4],.7+.45*u),'Chest',(a*.12,z)))
        rows.append(row)
    link(rows,False,False)
    # A rolled backstand with a charcoal wool lining. Both lips meet at
    # the rim so close views never look down a thin sheet of leather.
    lining=[]
    for level in rows[::-1]:
        turn=[]
        for i in level:
            x,y,z=vs[i]
            turn.append(point((x*.928,y*.928,z-.001),paint('202227',1),'Chest'))
        lining.append(turn)
    link([rows[-1]]+lining,False,False)
    for k in (0,-1):
        link([[row[k],lining[-j-1][k]] for j,row in enumerate(rows)],False,False)
    _edge([vs[j] for j in rows[-1]],_shell[4],'Chest',.0023)
    _edge([vs[j] for j in rows[-2]],shade(_shell[4],1.28),'Chest',.001)
    for k in (0,-1):
        _edge([vs[row[k]] for row in rows],_shell[4],'Chest',.0024)


def outfit(role):
    # The portrait shell continues down to the neckline.
    _jacket(role)


def _suit_tube(shape,levels,count,col,side,bones,bend,split):
    """Cut through one sampled ring. Preserve the fabric profile on both sides
    and never skin an edge seam across a separating limb."""
    proximal,distal,terminal=bones
    divided=split in ('Multi',distal+side)

    def skin(z):
        if terminal=='Foot' and z<.29:
            return blend('Foot'+side,distal+side,(z-.085)/.103)
        if divided: return distal+side if z<bend else proximal+side
        return blend(distal+side,proximal+side,(z-bend+.074)/.148)

    for upper in ([False,True] if divided else [None]):
        span=levels if upper is None else [z for z in levels if z>=bend] if upper else [z for z in levels if z<=bend]
        owner=skin if upper is None else proximal+side if upper else lambda z:skin(min(bend-.001,z))
        _contour(shape,span,count,col,owner)
        _edge([shape((1.83 if side=='R' else -1.83),z,.0015)[0] for z in span],shade(col,.66),owner,.0017)
        if divided:
            ring=[shape(i*tau/count,bend)[0] for i in range(count)]
            x=sum(p[0] for p in ring)/count
            y=sum(p[1] for p in ring)/count
            rows=[]
            for scale,depth in [(1.018,0),(.96,.005),(.79,.012),(.38,.014)]:
                rows.append([point((x+(a-x)*scale,y+(b-y)*scale,bend+(-depth if upper else depth)),
                                   shade(paint('402327',1),scale),owner) for a,b,c in ring])
            link(rows[::-1] if upper else rows)


def _trousers(s,side,split):
    profile=[(.118,.137,.064,.069),(.151,.136,.07,.073),(.187,.135,.071,.071),
             (.236,.134,.069,.073),(.316,.133,.079,.087),(.385,.13,.076,.078),
             (.447,.126,.074,.08),(.487,.125,.082,.084),(.52,.123,.082,.086),
             (.578,.12,.085,.092),(.688,.113,.095,.102),(.754,.103,.101,.108),
             (.794,.097,.103,.108),(.84,.088,.09,.092),(.879,.083,.084,.093),
             (.904,.08,.08,.092),(.925,.077,.066,.086)]
    color=_pants[role]

    def shape(a,z,offset=0):
        x,w,d=_profile(profile,z)
        out=sin(a)*s
        front=cos(a)
        # Diagonal folds bunch over the instep and behind the joint.
        calf=_bell((z-.175)/.041)
        knee=_bell((z-.466)/.062)
        upper=_bell((z-.764)/.06)
        fold=.004*sin(z*132+4*out+front*2+s*.54)*calf
        fold-=.009*_bell((z-.22+.032*out+.021*front)/.009)
        fold+=.008*_bell((z-.24+.034*out+.011*front)/.016)
        fold-=.008*_bell((z-.44+.03*out-.035*front)/.012)*(.64-.38*front)
        fold+=.005*sin(z*113-3*out+3*front+s)*knee*(.58-.52*front)
        fold-=.008*_bell((z-.541-.059*out)/.012)*_bell((front-.43)/.5)
        fold+=.006*sin(z*72+4*out-1.6*front)*upper
        fold+=.0024*sin(9*a+z*13)+.0013*sin(13*a-8*z)
        fold+=.006*_bell(sin(a+.08)/.127)*_bell((z-.593)/.37)
        if role==4:
            # Fine wool narrows at the ankle and creases over the kneecap.
            w-=.006*_bell((z-.268)/.128)
            fold+=.006*_bell((z-.483-.041*out)/.012)*max(0.,front)
            fold-=.006*_bell((z-.475-.039*out)/.011)*max(0.,front)
            fold+=.005*_bell((z-.166-.037*out)/.011)*max(0.,front)
        y=-.015*_bell((z-.484)/.098)+.012*_bell((z-.329)/.074)
        # Turn the upper thigh profile into a flatter seat under the coat.
        seat=.019*clamp((z-.76)*9)*(.45+.55*out)
        p=(x*s+sin(a)*(w+fold+offset),y-front*(d+fold+offset-seat),z)
        light=(.93+fold*24)*(.94+.1*out)*(.58+.42*clamp((.9-z)*11))
        return p,light

    levels=[.118,.125]+[z/1000 for z in range(136,260,11)]
    levels+=[.273,.299,.318,.355,.392]+[z/1000 for z in range(404,589,11)]
    levels+=[.614,.65,.685,.705,.725,.741,.758,.774,.787,.803,.823,.846,.872,.901,.925]
    _suit_tube(shape,levels,26,color,side,('Thigh','Knee','Foot'),.492,split)


def _sleeve(s,side,split):
    profile=[(.944,.343,.052,.054),(.971,.34,.055,.057),(.996,.338,.056,.06),
             (1.063,.329,.059,.063),(1.124,.316,.067,.077),(1.175,.305,.068,.074),
             (1.23,.296,.067,.075),(1.29,.282,.076,.082),(1.35,.258,.081,.09),
             (1.4,.235,.085,.097),(1.439,.222,.081,.088),(1.465,.216,.066,.069),
             (1.49,.212,.036,.043),(1.493,.211,.018,.02)]
    coat=_shell[role]
    trim=_facing[role]

    def shape(a,z,offset=0):
        x,w,d=_profile(profile,z)
        out=sin(a)*s
        front=cos(a)
        elbow=_bell((z-1.225)/.085)
        cuff=_bell((z-1.022)/.043)
        # Bias the folds toward the crook of the elbow. Avoid a repeating
        # ring around the outside where the jacket stretches straight.
        fold=.0022*sin(132*z-3*out+1.6*front+s*.18)*elbow*(.64+.65*front)
        fold+=.0022*sin(151*z+2*front+out-s)*cuff
        fold+=.0018*(sin(9*a+z*14)+.51*sin(14*a-z*13))
        fold-=.008*_bell((z-1.136-.041*out+.02*front)/.01)*_bell((front-.35)/.78)
        fold+=.006*_bell((z-1.12-.043*out+.018*front)/.016)*_bell((front-.5)/.83)
        fold-=.011*_bell((z-1.188+.04*out-.024*front)/.014)*_bell((front-.86)/.79)
        fold+=.007*_bell((z-1.2+.034*out-.018*front)/.012)*_bell((front-.84)/.82)
        fold-=.007*_bell((z-1.264-.044*out+.016*front)/.011)*_bell((front-.86)/.82)
        fold+=.005*_bell((z-1.284-.048*out+.026*front)/.015)*_bell((front-.77)/.7)
        fold-=.007*_bell((z-1.39-.047*out)/.018)*_bell((front-.78)/.47)
        fold-=.01*_bell((z-1.422-.058*out)/.015)*_bell((front+.89)/.52)
        fold-=.005*_bell((z-1.018+.046*out)/.015)*_bell((front-.6)/.78)
        if role!=0:
            # Cut across the long underarm seam as the sleeve turns.
            fold+=.006*_bell((z-1.084+.057*front+.013*s)/.014)*_bell((out-.67)/.55)
            fold-=.007*_bell((z-1.102+.049*front+.013*s)/.011)*_bell((out-.82)/.62)
            fold+=.006*_bell((z-1.159-.038*front)/.019)*_bell((out-.77)/.62)
            fold-=.008*_bell((z-1.182-.034*front)/.01)*_bell((out-.77)/.65)
            fold+=.005*_bell((z-1.31-.042*front+.017*s)/.013)*_bell((out-.67)/.7)
            fold-=.006*_bell((z-1.332-.054*front+.017*s)/.011)*_bell((out-.72)/.6)
            fold+=.004*sin(12*a+18*z)*_bell((z-1.377)/.105)
        w*=.915
        d*=.95
        x-=.012*clamp((z-1.134)*4)
        lum=(1.+fold*32.)*(1.-.26*_bell((out+.92)/.3))
        return (s*x+sin(a)*(w+offset+fold),-.013-front*(d+offset+fold),z),lum

    levels=[.944,.947,.96,.98]+[z/1000 for z in range(988,1455,9)]
    levels+=[1.229,1.465,1.475,1.484,1.49,1.493]
    levels.sort()
    _suit_tube(shape,levels,26,coat,side,('UpperArm','Elbow','Wrist'),1.229,split)
    elbow='Elbow'+side
    upper='UpperArm'+side

    def band(z,width,c,owner,lift=.003):
        def rim(a,h):
            p,l=shape(a,h,lift+.0014*sin(pi*(h-z)/width))
            return p,l
        _contour(rim,[z,z+.15*width,z+.85*width,z+width],26,c,owner)

    # The shirt cuff overlaps the glove by a few millimetres. It stays
    # coupled to the sleeve when the wrist bends.
    cuff=paint('b9bdbe',1) if role==0 else _binding
    loft([(s*.344,-.018,.921,.048,.048),(s*.344,-.018,.927,.049,.05),
          (s*.343,-.015,.952,.048,.05)],cuff,elbow,24,.008)
    band(.946,.022 if role==0 else .043,trim,elbow)
    if role!=4:
        for i in range(3 if role==0 else 1):
            p=shape(1.295*s,.966+i*.019,.004)[0]
            ell(p,(.004,.006,.006),_brass if role==0 else _pewter,elbow,n=8)
    if role==0:
        band(.972,.004,_brass,elbow,.002)
        band(1.341,.065,trim,upper,.008)
        for z in (1.357,1.376):
            _edge([shape((1.45+t)*s,z-.012*abs(t),.012)[0] for t in (-.58,-.34,0,.34,.58)],
                  _brass,upper,.002)
    else:
        _edge([shape(1.68*s,z,.003)[0] for z in (.95,.982,1.028,1.081)],iron,elbow,.002)
        if role==1:
            # Three curved, padded sections on the shoulders.
            for j in range(3):
                band(1.34+.035*j,.032,trim,upper,.006)
        else:
            # Shaped shoulder overlay with a recessed welt. A curved panel
            # replaces the cylindrical band around the upper arm.
            panel=[]
            for j in range(13):
                t=j/12
                row=[]
                for i in range(-14,15):
                    a=i/14
                    z=1.328+.044*a*a+t*(.15-.05*a*a)
                    p,l=shape(s*(1.60+1.20*a),z,.005+.002*sin(pi*t))
                    row.append(point(p,shade(trim,l*1.45),upper,(a*.105,z)))
                panel.append(row if s>0 else row[::-1])
            link(panel,False,False)
            for k in (0,-1):
                _edge([vs[row[k]] for row in panel],trim,upper,.002)
            _edge([vs[i] for i in panel[0]],trim,upper,.002)
            _stitches([vs[i] for i in panel[1]],upper)

            # Turned cuff, tab and polished snap.
            for z in (.951,.985):
                _edge([shape(tau*i/32,z,.004)[0] for i in range(33)],trim,elbow,.0012)
            tab=[]
            for j in range(15):
                a=s*(1.03+j*.095)
                r=.012*clamp((j+2)*.24)
                tab.append([shape(a,.966+t*r,.007+.001*(1-t*t))[0] for t in (-1,-.8,0,.8,1)])
            _patch(tab,trim,elbow)
            ell(tab[3][2],(.005,.007,.007),_gunmetal,elbow,n=10)


def _boot(s,side):
    """Last, scalloped sole, welt, stitched vamp, lace stay and eyelets."""
    ankle='Foot'+side
    polish=paint('252023',2) if role==0 else paint('291d1b',2) if role==1 else paint('181a1f',2)
    # Rings run from heel to toe. Coordinates are measured above the floor.
    profile=[(.088,.022,.055),(.077,.048,.128),(.05,.056,.169),(.013,.06,.187),
             (-.038,.06,.181),(-.064,.061,.161),(-.086,.064,.144),
             (-.111,.07,.125),(-.143,.073,.098),(-.176,.068,.086),
             (-.197,.057,.079),(-.21,.037,.068),(-.216,.014,.052)]
    net=[]
    for y,width,height in profile:
        row=[]
        x=s*(.137-.012*clamp((-y-.09)*7))
        for t in range(22):
            a=pi*(t/21)
            z=.034+(height-.034)*max(0.,sin(a))**.65
            p=(x+width*math.copysign(abs(cos(a))**.81,cos(a)),y,z)
            color=shade(polish,.52+.53*sin(a)+.21*_bell((y+.178)/.028))
            row.append(point(p,color,ankle,(a*.059,y)))
        net.append(row)
    link(net,False,False)
    for edge in (net[0],net[-1]): faces.append(tuple(edge))
    faces.append(tuple([row[0] for row in net]+[row[-1] for row in net[::-1]]))
    # Profiled rubber sole with heel and toe lift.
    outline=[vs[row[0]] for row in net]+[vs[row[-1]] for row in net[::-1]]
    rows=[]
    for z,spread,lum in [(.01,.001,.34),(.014,.005,.54),(.03,.005,.56),(.035,.004,1.25),(.039,.002,1.12)]:
        row=[]
        for i,(x,y,_) in enumerate(outline):
            rise=.009*_bell((y+.045)/.035)+.012*clamp((-y-.166)*19)
            p=(x+(spread if i<len(net) else -spread),y,z+rise)
            row.append(point(p,shade(_glove,lum),ankle))
        rows.append(row)
    link(rows)
    _edge([vs[j] for j in net[8][1:-1]],_glove,ankle,.0018)
    lace=paint('393839',1)
    for sign in (-1,1):
        path=[]
        for j in range(5):
            y=-.132+j*.014
            z=.11+j*.012
            x=s*.136+sign*.026
            p=(x,y,z)
            path.append(p)
            ell(p,(.005,.004,.004),iron,ankle,n=6)
            if j<4:
                _edge([p,(s*.136,y+.006,z+.016),(x-sign*.052,y+.014,z+.012)],lace,ankle,.0023)
        _edge(path,_glove,ankle,.003)


def _hand(s,side):
    # The palm angles inward. Fingers close past the far knuckles and
    # the thumb traverses them from the other side of the palm.
    wrist='Wrist'+side

    def local(x,y,z):
        return (s*(.344+x),-.024-y,.935-z)

    def finger(path,col=_glove):
        tube([(local(x,y,z),r) for x,y,z,r in path],col,wrist,10)

    loft([(*local(x,y,z),w,d) for x,y,z,w,d in
          [(.027,.04,.086,.013,.028),(.024,.041,.067,.022,.043),
           (.021,.038,.045,.024,.044),(.014,.024,.022,.029,.041),
           (.006,.008,.00,.036,.036),(.003,.004,-.027,.037,.038)]],_glove,wrist,24,.011)
    _edge([local(.006+.037*cos(a*.25),.005+.038*sin(a*.25),.002) for a in range(26)],_binding,wrist,.003)
    for i in range(4):
        y=.073-.020*i
        z=.097-.004*(i-1)**2
        finger([(.026,y,.046,.013),(.028,y,z-.015,.0135),(.019,y,z,.012),
                (-.002,y,z+.003,.0116),(-.019,y+.002,z-.005,.011),
                (-.025,y+.004,z-.021,.01),(-.022,y+.003,z-.032,.008),
                (-.019,y+.002,z-.035,.005)])
        if i<3:
            _edge([local(.031,.016+.014*(3-i),.023),local(.043,y,.047),
                   local(.039,y,z-.016)],shade(_glove,1.63),wrist,.0014)
    finger([(-.006,.018,.006,.021),(-.014,.042,.022,.021),
            (-.022,.052,.044,.017),(-.033,.041,.062,.015),
            (-.034,.024,.072,.012),(-.031,.02,.073,.007)])


def dressed_limbs(s,side,split=''):
    _trousers(s,side,split)
    _sleeve(s,side,split)
    _hand(s,side)
    _boot(s,side)
