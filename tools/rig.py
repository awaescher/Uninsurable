"""Lunacy Lobby ensemble. Parametric geometry, UVs and bone weights, no input meshes.
blender -b --factory-startup --disable-autoexec -P tools/rig.py
"""
import bpy, math, mathutils, sys, os, random
import numpy as np
from mathutils import Vector, Matrix, Euler
from math import sin,cos,pi,sqrt,exp
random.seed(4392)
r=random.uniform
tau=pi*2
names=['usher','sentinel','hollow','feral','visitor']
def rgb(c):
    return tuple((v/255.)**2.2 for v in bytes.fromhex(c))
def paint(c,k=0):return (*rgb(c),k)
def shade(c,f):
    return (c[0]*f,c[1]*f,c[2]*f,c[3])
def mix(a,b,x):
    return (*(u*(1-x)+v*x for u,v in zip(a[:3],b[:3])),a[3])
fabric=paint('21272d',1)
seam=paint('454948',1)
leather=paint('242328',2)
shoe=paint('1b1819',2)
bone=paint('c8aa77')
gold=paint('d9af66',3)
white=paint('d0ccc2',1)
iron=paint('61656a',3)
marrow=paint('78141a',4)
flesh=paint('655c50',4)
clot=paint('3b1213',4)
dark=paint('170e10')
lamp=paint('fca748',5)
def clamp(x): return max(0.,min(1.,x))
def blend(a,b,t):return {a:1.-clamp(t),b:clamp(t)}
def chain(z,desc):
    for (a,lo),(b,hi) in zip(desc[:-1],desc[1:]):
        if z<(lo+hi)*.5:
            return blend(a,b,(z-lo)/(hi-lo))
    return {desc[-1][0]:1.}
def trunk(z):
    if z<1.17:return blend('Pelvis','Spine',(z-.98)/.137)
    if z<1.45:return blend('Spine','Chest',(z-1.177)/.16)
    if z<1.53:return blend('Chest','Neck',(z-1.46)/.063)
    return blend('Neck','Head',(z-1.54)/.075)
def point(p,col,weights,uv=None):
    if callable(weights): weights=weights(p[2])
    if type(weights)==str:weights={weights:1.}
    vs.append(p); colors.append(col); influences.append(weights)
    coords.append(uv if uv else (p[0]+p[1]*.32,p[2]+p[1]*.27))
    return len(vs)-1
def link(rows,closed=True,cap=True):
    n=len(rows[0]); end=n if closed else n-1
    for a,b in zip(rows[:-1],rows[1:]):
        for j in range(end):
            m=(j+1)%n
            faces.append((a[j],a[m],b[m],b[j]))
    if cap and closed:
        faces.append(tuple(reversed(rows[0])));faces.append(tuple(rows[-1]))
def tube(track,c,wt,n=9):
    rows=[]
    for j,(p,rad) in enumerate(track):
        axis=(Vector(track[min(len(track)-1,j+1)][0])-Vector(track[max(0,j-1)][0])).normalized()
        a=axis.cross(Vector((1,0,0)) if abs(axis.x)<.8 else Vector((0,1,0))).normalized()
        if j: a=(old-axis*old.dot(axis)).normalized()
        b=axis.cross(a);old=a
        rows.append([point(tuple(Vector(p)+rad*(a*cos(t*tau/n)+b*sin(t*tau/n))),c,wt) for t in range(n)])
    link(rows)
def ell(p,d,c,wt,rot=(0,0,0),n=14,noisy=0):
    rows=[]
    m=Euler(rot).to_matrix()
    for j in range(n//2+1):
        lat=(j/(n//2)-.5)*(pi-.015)
        row=[]
        for i in range(n):
            t=tau*i/n
            a=Vector((cos(t)*cos(lat)*d[0],sin(t)*cos(lat)*d[1],sin(lat)*d[2]))
            xyz=Vector(p)+m@(a*(1+r(-noisy,noisy)))
            row.append(point(tuple(xyz),c,wt))
        rows.append(row)
    link(rows)
def sheet(pts,c,wt):
    indices=[point(x,c,wt) for x in pts]
    for i in range(1,len(indices)-1):faces.append((indices[0],indices[i],indices[i+1]))
def loft(rings,c,wt,n=24,wrinkle=.01,superellipse=.9):
    rows=[]
    for j,(x,y,z,rx,ry) in enumerate(rings):
        row=[]
        for k in range(n):
            t=tau*k/n
            w=wrinkle*(sin(9*t+5*z)+.46*sin(13*t-4*z)+.65*cos(5*t-21*z))
            xx=x+rx*math.copysign(abs(sin(t))**superellipse,sin(t))*(1.+w)
            yy=y-ry*math.copysign(abs(cos(t))**superellipse,cos(t))*(1.+w)
            row.append(point((xx,yy,z+wrinkle*.07*sin(t*3+z*28)),shade(c,1.+w*1.7),wt,(t*rx,z)))
        rows.append(row)
    link(rows)
def hface(role):
    # Anatomical landmarks are in millimetres relative to the chin.
    skin=paint(['c78d6b','89583f','','','b87951'][role],0)
    hair=paint(['39291f','21181a','','','231b1c'][role])
    stubble=paint('563d32' if role==0 else '39231d')
    root=1.553
    def pos(x,y,z):return (x*.00108,y*.00106-.016,root+z*.00106)
    def g(x,w):return exp(-((x/w)**2))
    knots=[(0,9,-45,15),(7,32,-40,38),(19,49,-29,52),(36,62,-16,64),(55,68,-7,74),(79,69,2,80),(96,72,3,83),(117,76,6,84),(143,76,7,90),(172,74,8,90),(193,68,10,78),(210,55,10,62),(224,28,11,34),(228,2,11,3)]
    def size(z):
        k=next((k for k in range(1,len(knots)) if knots[k][0]>=z),len(knots)-1)
        n,a,b,c=knots[k-1]; m,d,e,f=knots[k]
        t=clamp((z-n)/(m-n))
        return a+(d-a)*t,b+(e-b)*t,c+(f-c)*t
    def relief(x,z):
        a=abs(x)
        delta=12*g(a-30,18)*g(z-110,12) # eye sockets
        delta-=8.3*g(a-30,22)*g(z-128-.13*(a-25),9)
        delta-=10.1*g(a-43,21)*g(z-88,17)
        delta+=3.3*g(a-46,11)*g(z-57,16)
        delta-=17*g(a,10)*g(z-102,35)+26*g(a,12)*g(z-80,12)
        delta-=12*g(a-13,6.1)*g(z-74,6.2)
        delta+=4.4*g(a-8,6.)*g(z-71,4.)
        delta-=6.9*g(a,33)*g(z-51,18)
        delta+=2.5*g(a-25+.34*(z-50),3.)*g(z-59,17)
        delta-=6*g(a,19)*g(z-22,10)
        delta+=3.2*g(a,17)*g(z-33,4.)
        delta-=1.4*g(a-4,2.4)*g(z-62,8.)
        return delta
    def front(x,z):
        w,o,d=size(z)
        return o-d*(max(.001,1.-(x/w)**2)**.39)+relief(x,z)
    rows=[]
    for j in range(86):
        z=j*228./85; w,o,d=size(z)
        row=[]
        for k in range(88):
            t=tau*k/88
            x=w*sin(t)
            f=clamp(cos(t)*3)
            y=o-d*math.copysign(abs(cos(t))**.78,cos(t))+f*relief(x,z)
            color=shade(skin,1-.34*g(abs(x)-32,19)*g(z-110,13)*f-.13*g(abs(x)-15,15)*g(z-71,7)*f)
            if z<73 and f>.1:
                cover=clamp((69-z)/18+.5*g(abs(x)-54,14))*(1.-g(x,22)*g(z-50,13))
                color=mix(color,stubble,cover*(.45 if role==0 else .78))
            row.append(point(pos(x,y,z),color,'Head',(t*.088,z*.001)))
        rows.append(row)
    link(rows)
    def spot(x,y,z,s,c,rot=(0.,0.,0.),n=16):ell(pos(x,y,z),tuple(.001*t for t in s),c,'Head',rot,n)
    for s in (-1,1):
        spot(74*s,0,102,(11,16,30),skin,(.14,.11*s,0))
        spot(79*s,-8,104,(6,10,20),shade(skin,.52))
        spot(80*s,-10,94,(5,7,10),skin)
        spot(9*s,front(9,72)-.8,72,(4.9,1.9,2.15),shade(skin,.16),(.3,0,.24*s))
        # Almond-shaped whites plus inset irises and lids following the surface.
        eye=[]
        for v in range(7):
            row=[]
            for j in range(17):
                x=j/8-1; a=31+14*x
                z=109+(1-x*x)*(-3.2+v*1.39)+x*1.5
                y=front(a,z)-2.4-3.1*(1-x*x)*sin(pi*v/6)
                row.append(point(pos(a*s,y,z),paint('dbd4c8'),'Head'))
            eye.append(row)
        link(eye,False,False)
        y=front(31,110)-5.9
        spot(s*31,y,110,(5.1,1.75,4.75),paint('422e20',3))
        spot(s*31,y-1.77,110,(2.86,.8,3.3),paint('140f11',3))
        spot(s*31-1.32,y-2.5,111.7,(.79,.7,.76),white)
        for t in [-1,1]:
            path=[]
            for j in range(15):
                f=j/7-1; x=31+14*f
                z=109+f*1.5+(1-f*f)*(5.44 if t>0 else -3.68)
                path.append((pos(x*s,front(x,z)-2.,z),.0014 if t<0 else .002))
            tube(path,shade(skin,.75 if t<0 else .45),'Head',6)
        brow=[]
        for j in range(14):
            x=11+j*3.48;z=122+7*sin(j*.19)+j*.17
            brow.append((pos(x*s,front(x,z)-1.,z),.00029+.00355*sin(.22+j*.215)))
        tube(brow,hair,'Head',8)
    for t in [-1,1]:
        path=[]
        for i in range(21):
            x=(i/10-1)*25
            z=47.+(1 if t>0 else -1)*(2.1+1.23*g(abs(x)-6,5))*(1.-(x/26)**2)-.98*(x/25)**2
            path.append((pos(x,front(x,z)-.61,z),.0005+.00274*(1.-(x/25)**2)))
        tube(path,mix(skin,paint('7c302d'),.49),'Head',9)
    tube([(pos(x,front(x,47)-2.9,47-(x/25)**2),.00084) for x in range(-23,24,2)],shade(skin,.22),'Head',6)
    for s in (-1,1):
        for j in range(45):
            x=s*r(11.,57.)
            z=r(22.,64.) if role==1 else r(26.,44.)
            y=front(x,z)
            tube([(pos(x,y-.9,z),.00038),(pos(x*.98,y-1.62,z-r(1.,3.)),.00009)],stubble,'Head',4)
        for j in range(15):
            x=r(14.,55.)
            z=121.8+6.6*sin((x-9.)*.063)
            tube([(pos(s*x,front(x,z)-2.,z),.0006),(pos(s*(x+3.),front(x,z)-2.,z+3.),.0001)],hair,'Head',5)
    # Combed hair cap with a swept hairline and layered ridges.
    rows=[]
    for j in range(22):
        row=[]
        for k in range(72):
            t=k*tau/72
            bottom=123.+52.*cos(t)+11*sin(t*3)+8*cos(t*5)
            if cos(t)<0:bottom+=13
            u=j/21;z=bottom+(228-bottom)*u
            w,o,d=size(z)
            lift=1.+(.016 if role==1 else .044)+.018*sin(19*t+u*5)
            row.append(point(pos(w*sin(t)*lift+(.2 if role==1 else 6)*u,o-d*math.copysign(abs(cos(t))**.78,cos(t))*lift,z+u*(2.5 if role==1 else 13)),shade(hair,.8+.32*cos(19*t+5*u)),'Head'))
        rows.append(row)
    link(rows)
    if role!=1:
        for i in range(36):
            x=r(-53,53)
            tube([(pos(x,-48,190),.002),(pos(x*.84+6,-45,217),.004),(pos(x*.46+12,-13,235),.003),(pos(x*.35+17,30,228),.001)],shade(hair,r(.8,1.4)),'Head',5)
def visitor_details():
    # Split, pleated leather tails. Each panel follows its nearer leg.
    for sign,side in [(-1,'L'),(1,'R')]:
        rows=[]
        for j in range(28):
            u=j/27
            row=[]
            for i in range(36):
                t=i/35
                a=(.24+.74*u**1.25)*(1-t)+(pi-.006-.10*u*u)*t
                fly=u*u*(.072+.019*sin(6*a))
                w=1+.026*cos(15*a+u)+.013*sin(25*a-4*u)
                x=sign*((.208+u*.068)*sin(a)*w+.024*u)
                y=-(.151+.062*u)*cos(a)*w+fly
                z=.953-.661*u+.075*u*(1-t)**5+.02*u*sin(8*a)
                wt={'Pelvis':1.-u*.73,'Thigh'+side:u*.73}
                col=paint('16171b',2) if i in (0,35) or j==27 else shade(leather,w**4)
                row.append(point((x,y,z),col,wt,(a*.24,z)))
            rows.append(row)
        link(rows,False,False)
        # Curved smoke lenses, graphite rim, hinge and temples.
        edge=[]
        for i in range(41):
            a=tau*i/40
            x=.037+.032*cos(a)
            edge.append((sign*x,-.128+.022*(x/.07)**2,1.671+.020*sin(a)+.002*cos(a)))
        center=point((sign*.036,-.129,1.671),paint('151e24',3),'Head')
        for p,q in zip(edge[:-1],edge[1:]):
            faces.append((center,point(p,paint('18232a',3),'Head'),point(q,paint('18232a',3),'Head')))
        tube([(p,.0023) for p in edge],iron,'Head',10)
        tube([((sign*.069,-.107,1.675),.0035),((sign*.08,-.059,1.679),.003),
              ((sign*.085,-.009,1.675),.0025),((sign*.079,.005,1.656),.002)],shoe,'Head')
        ell((sign*.068,-.111,1.675),(.003,.003,.002),gold,'Head')
        # A welt running from the collar into the side panel.
        tube([((sign*x,y,z),.002) for x,y,z in [(.082,-.074,1.508),(.128,-.113,1.424),(.096,-.144,1.34),(.027,-.139,1.164)]],seam,trunk,7)
    tube([((-.009,-.128,1.677),.002),((0,-.132,1.681),.002),((.009,-.128,1.677),.002)],iron,'Head')
    loft([(0,0,1.47,.112,.099),(0,.012,1.51,.126,.112),(0,.023,1.545,.116,.103)],shoe,trunk,28,.013)
    loft([(0,0,.98,.176,.136),(0,0,1.025,.18,.135)],shoe,'Pelvis',34,.011)

def outfit(role):
    jacket=[paint('25373d',1),paint('333035',2),None,None,leather][role]
    trim=paint('131c21',2)
    skin=paint(['c78d6b','89583f','','','b87951'][role])
    tie=paint('804137' if role==0 else '303c4c',1)
    loft([(0,0,1.46,.079,.077),(0,0,1.525,.064,.061),(0,0,1.614,.058,.053),(0,.006,1.65,.057,.061)],skin,trunk)
    rings=[(.841,.194,.14),(.855,.193,.139),(.92,.178,.124),(.99,.157,.111),(1.025,.163,.116),(1.053,.161,.112),(1.094,.157,.114),(1.152,.167,.112),(1.237,.186,.126),(1.344,.213,.137),(1.413,.241,.124),(1.451,.229,.113),(1.472,.216,.107),(1.497,.151,.093),(1.526,.086,.084)]
    if role==4:rings=[(.828,.212,.154),(.937,.208,.15)]+rings[3:]
    loft([(0,0,z,w,b) for z,w,b in rings],jacket,trunk,40,.023,.82)
    # Shirt, lapels, welt seams, French cuffs and tie.
    sheet([(-.093,-.104,1.491),(0,-.157,1.122),(.093,-.104,1.491),(0,-.112,1.535)],white,trunk)
    sheet([(-.023,-.122,1.476),(-.019,-.154,1.261),(0,-.16,1.174),(.021,-.154,1.26),(.018,-.122,1.476)],tie,trunk)
    ell((0,-.12,1.468),(.024,.012,.031),tie,'Chest')
    loft([(0,0,1.48,.085,.081),(0,0,1.53,.071,.072),(0,0,1.535,.07,.07)],white,'Neck',28)
    for s in [-1,1]:
        sheet([(s*.079,-.067,1.535),(s*.014,-.119,1.488),(s*.048,-.148,1.417)],white,'Chest')
        line=[(s*x,y,z) for x,y,z in [(.072,-.091,1.505),(.153,-.119,1.431),(.116,-.138,1.41),(.148,-.137,1.395),(.039,-.158,1.197),(-.014,-.145,1.09)]]
        for j in range(len(line)-1):
            sheet([line[j],line[j+1],(s*.054,-.157,1.349)],trim,trunk)
        tube([(p,.0018) for p in line],seam,trunk,5)
        tube([((s*.083,-.122,.971),.006),((s*.158,-.093,1.008),.006)],trim,'Pelvis')
        for k in range(3):ell((s*.05,-.135,1.057-k*.082),(.007,.005,.007),gold,trunk,n=8)
        tube([((s*.16,-.112,1.345),.005),((s*.089,-.148,1.332),.005)],seam,'Chest')
        # Slight ridges, belt, epaulettes.
        tube([((s*.084,-.014,1.501),.009),((s*.212,-.025,1.469),.012)],trim,'Chest')
        ell((s*.125,-.025,1.503),(.008,.009,.006),gold,'Chest')
    loft([(0,0,.98,.168,.123),(0,0,1.03,.168,.122)],trim,'Pelvis')
    sheet([(-.035,-.128,.987),(.035,-.128,.987),(.035,-.128,1.023),(-.035,-.128,1.023)],iron,'Pelvis')
    # Dark side panels, shoulder yoke, textile folds and button detailing.
    for s in (-1,1):
        tube([((s*.139,-.086,1.479),.003),((s*.2,-.067,1.433),.002),((s*.176,-.081,1.323),.003)],seam,'Chest',7)
        for j in range(4):
            x=s*(.076+j*.012)
            tube([((x,-.128,1.202),.001),((x*.97,-.11,1.155-j*.021),.003),((x*.77,-.106,1.046),.0006)],trim,trunk,6)
        for j in range(5):
            z=.86+j*.042
            tube([((s*.046,-.139,z),.0012),((s*.142,-.087,z+.027),.0012)],seam,'Pelvis',6)
        if role==1:
            tube([((s*.073,-.089,1.513),.008),((s*.152,-.116,1.43),.009),((s*.082,-.15,1.26),.005),((s*.015,-.15,1.074),.005)],iron,trunk,8)
    hface(role)
    if role==4:visitor_details()
def revenant(role):
    pale=role==2
    dermis=paint('867a68' if pale else '565552',4)
    loft([(0,0,.766,.126,.118),(0,0,.93,.164,.135),(0,-.015,1.093,.138,.101),(0,0,1.17,.169,.103),(0,.012,1.274,.218,.153),(0,0,1.378,.241,.15),(0,0,1.425,.238,.135),(0,-.043,1.503,.138,.105),(0,-.079,1.612,.09,.092)],dermis,trunk,36,.069)
    for s in [-1,1]:
        for j in range(8):
            x=s*(.096+j*.006);z=1.095+j*.038
            tube([((0,-.134,z),.009),((x,-.144,z-.027),.019),((x*1.24,-.064,z-.058),.012)],flesh if j%3 else marrow,trunk)
        ell((s*.103,-.129,1.352),(.117,.044,.061),dermis,'Chest',(.19,s*.21,0),20,.081)
        for j in range(7):
            a=(s*r(.115,.211),r(-.01,.087),r(1.38,1.464))
            b=(s*r(.191,.32),r(.124,.243),r(1.42,1.698) if pale else r(1.69,1.893))
            tube([(a,.032),((a[0],.108,a[2]+.044),.024),(b,.0004)],clot if j%2 else bone,'Chest')
        for j in range(5):
            a=(s*(.041+j*.017),-.117,1.392)
            tube([(a,.009),((s*.081,-.166,1.46),.012),((s*.075,-.157,1.632),.005)],marrow if j%2 else dermis,trunk,7)
    for j in range(9):ell((0,.12,1.06+j*.047),(.035,.044,.028),bone,trunk,n=10,noisy=.16)
    loft([(0,0,.76,.196,.134),(0,0,.808,.185,.135),(0,0,.938,.157,.143)],fabric,'Pelvis',24,.067)
    wt='Head'
    ell((0,-.103,1.704),(.101,.113,.132),dermis,wt,n=32,noisy=.039)
    ell((0,-.184,1.618),(.072,.047,.104),dark,wt,n=20)
    for s in [-1,1]:
        ell((s*.041,-.204,1.72),(.046,.018,.032),clot,wt,(0,s*-.34,0),18)
        ell((s*.047,-.222,1.721),(.01,.008,.008),lamp,wt,n=12)
        ell((s*.044,-.211,1.748),(.057,.023,.016),flesh,wt,(0,-s*.29,0),16,.11)
        tube([((s*.08,-.132,1.74),.017),((s*.076,-.206,1.671),.028),((s*.056,-.227,1.541),.01)],dermis,wt)
        for j in range(7):
            x=s*(.006+j*.009)
            tube([((x,-.226,1.672),.006),((x,-.24,r(1.601,1.662)),.0008)],bone,wt,6)
            tube([((x,-.235,1.552),.005),((x,-.237,r(1.566,1.597)),.0008)],bone,wt,6)
            tube([((s*.09,-.132,1.68),.009),((s*r(.056,.088),-.217,1.63),.004),((s*.05,-.236,1.55),.003)],marrow,wt,6)
    ell((0,-.219,1.54),(.072,.027,.02),flesh,wt,n=18,noisy=.142)

def garment(rings,cloth,weight,wrinkle,side,joint,upper,split):
    if split not in ('Multi',joint+side):
        loft(rings,cloth,weight,24,wrinkle)
        return
    # Split the tailored loft at a ring. No vertex on either side may
    # blend across a released joint, including the two closed fabric ends.
    height=.492 if joint=='Knee' else (1.184 if role in [2,3] else 1.229)
    idx=next(i for i,row in enumerate(rings) if row[2]>height)
    a,b=rings[idx-1:idx+1]
    ratio=(height-a[2])/(b[2]-a[2])
    x,y,z,u,v=[p+(q-p)*ratio for p,q in zip(a,b)]
    def lower(t):
        return weight(t) if t<height-.14 else joint+side
    cap=(x,y,z,u,v)
    loft(rings[:idx]+[cap],cloth,lower,24,wrinkle)
    loft([cap]+rings[idx:],cloth,upper+side,24,wrinkle)
    for sign,owner in [(-1,upper+side),(1,joint+side)]:
        fold=[(x,y,z+sign*d,u*k,v*k) for d,k in [(0,1.008),(.008,.94),(.012,.71),(.014,.22)]]
        loft(fold if sign>0 else fold[::-1],paint('301d21',1),owner,24,.067)

def limbs(s,side,monster,split=''):
    def leg(z):
        if z>.35:return blend('Knee'+side,'Thigh'+side,(z-.402)/.173)
        return blend('Foot'+side,'Knee'+side,(z-.071)/.11)
    def arm(z):
        if z>1.10:return blend('Elbow'+side,'UpperArm'+side,(z-1.157)/.156)
        return blend('Wrist'+side,'Elbow'+side,(z-(.736 if monster else .885))/.126)
    leg_color=paint('14161a',1) if role==4 else fabric if not monster else paint('514646',1)
    points=[(.111,.138,.066,.059),(.161,.136,.075,.069),(.18,.136,.079,.078),(.199,.133,.071,.066),(.225,.135,.077,.081),(.26,.133,.069,.074),(.354,.133,.081,.087),(.432,.129,.072,.077),(.456,.126,.081,.084),(.48,.124,.077,.087),(.503,.124,.088,.09),(.53,.122,.082,.086),(.66,.116,.096,.109),(.741,.109,.106,.114),(.861,.096,.109,.122),(.921,.088,.096,.114)]
    garment([(s*x,-.018*exp(-((z-.47)/.092)**2),z,rx,ry) for z,x,rx,ry in points],leg_color,leg,.042,side,'Knee','Thigh',split)
    foot='Foot'+side
    for z,col in [(.042,shoe),(.069,leather)]:
        ell((s*.14,-.051,z),(.078,.149,.032 if z<.05 else .061),col,foot,n=20)
    ell((s*.14,.009,.116),(.068,.081,.078),leather,foot)
    for j in range(5):
        tube([((s*.098,-.109+.009*j,.121+.008*j),.003),((s*.175,-.106+.009*j,.123+.008*j),.003)],seam,foot,5)
    upper='UpperArm'+side
    if not monster:
        jacket=paint('29383f',1) if role==0 else paint('302c30',2)
        profile=[(.93,.343,.053),(.971,.34,.058),(.988,.338,.064),(1.026,.334,.059),(1.081,.323,.064),(1.14,.312,.079),(1.184,.303,.066),(1.21,.298,.078),(1.238,.289,.069),(1.27,.288,.073),(1.35,.265,.083),(1.411,.236,.092),(1.448,.23,.074),(1.47,.221,.049),(1.48,.212,.012)]
        garment([(x*s,-.013,z,w*.89,w*.958) for z,x,w in profile],jacket,arm,.039,side,'Elbow','UpperArm',split)
        for z,col in [(.934,white),(.961,shoe),(1.357,shoe)]:
            x=(.341 if z<1. else .26)*s; rad=.061 if z<1. else .081
            loft([(x,-.013,z-.009,rad,rad),(x,-.013,z+.009,rad,rad)],col,arm,21,.008)
        for j in range(3):
            ell((s*.38,-.068,.976+j*.017),(.006,.006,.006),gold,'Elbow'+side,n=8)
        base=.349
        z=.891
    else:
        garment([(s*x,-.012,h,w,w*1.14) for h,x,w in [(.758,.472,.05),(.921,.453,.078),(1.12,.389,.073),(1.184,.364,.066),(1.296,.317,.082),(1.396,.246,.105),(1.434,.239,.116),(1.507,.228,.029)]],flesh,arm,.046,side,'Elbow','UpperArm',split)
        for j in range(0 if split in ('Multi','Elbow'+side) else 6):
            tube([((s*(.213+j*.011),-.091,1.388),.009),((s*.359,-.078,1.165),.007),((s*(.43+.016*j),-.064,.793),.004)],marrow if j%2 else bone,arm,7)
        base=.47
        z=.743
    wrist='Wrist'+side
    ell((s*base,-.029,z),(.053,.046,.078),flesh if monster else leather,wrist,n=16)
    for j in range(5):
        dx=(j-2)*.019
        a=(s*(base+dx),-.052,z-.019)
        b=(s*(base+dx*1.36),-.071,z-(.154 if monster else .071))
        end=(s*(base+dx*1.45),-.157 if monster else -.112,z-(.226 if monster else .052))
        tube([(a,.0135),(b,.011),(end,.005 if monster else .009)],flesh if monster else leather,wrist,8)
        if monster:tube([(end,.009),((end[0],end[1]-.024,end[2]-.043),.0004)],bone,wrist,6)

def export(i,split=''):
    mesh=bpy.data.meshes.new(names[i])
    mesh.from_pydata(vs,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(names[i]+'Skin',mesh)
    bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new(name='Surface')
    mesh.uv_layers.new(name='Class')
    uv,uv2=mesh.uv_layers[0],mesh.uv_layers[1]
    vertex_col=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
    for j,c in enumerate(colors):vertex_col.data[j].color=(*c[:3],1.)
    for j,l in enumerate(mesh.loops):
        uv.data[j].uv=coords[l.vertex_index]
        uv2.data[j].uv=(colors[l.vertex_index][3],0.)
    for p in mesh.polygons:p.use_smooth=True
    mat=bpy.data.materials.new('Pigment')
    mat.use_nodes=True
    vc=mat.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Pigment'
    m=mat.node_tree.nodes['Principled BSDF']
    mat.node_tree.links.new(vc.outputs['Color'],m.inputs['Base Color'])
    mesh.materials.append(mat)
    joints={}
    def joint(name,x,y,z,parent=None):joints[name]=((x,y,z),parent)
    monster=i in [2,3]
    joint('Pelvis',0,0,.894)
    joint('Spine',0,0,1.044,'Pelvis')
    joint('Chest',0,0,1.257,'Spine')
    joint('Neck',0,-.045 if monster else 0,1.49,'Chest')
    joint('Head',0,-.104 if monster else -.025,1.565,'Neck')
    for s,suf in [(1,'R'),(-1,'L')]:
        joint('Shoulder'+suf,s*.092,0,1.428,'Chest')
        joint('UpperArm'+suf,s*.222,-.013,1.43,'Shoulder'+suf)
        joint('Elbow'+suf,s*(.365 if monster else .296),-.013,1.184 if monster else 1.229,'UpperArm'+suf)
        joint('Wrist'+suf,s*(.473 if monster else .344),-.024,.8 if monster else .935,'Elbow'+suf)
        joint('Thigh'+suf,s*.102,0,.892,'Pelvis')
        joint('Knee'+suf,s*.125,-.018,.492,'Thigh'+suf)
        joint('Foot'+suf,s*.137,.004,.123,'Knee'+suf)
        joint('Toe'+suf,s*.14,-.087,.053,'Foot'+suf)
    armature=bpy.data.armatures.new('Kinematics')
    root=bpy.data.objects.new('Rig',armature)
    bpy.context.collection.objects.link(root)
    bpy.context.view_layer.objects.active=root
    bpy.ops.object.mode_set(mode='EDIT')
    for name,(pt,parent) in joints.items():
        b=armature.edit_bones.new(name);b.head=pt;b.tail=Vector(pt)+Vector((0,0,.088))
        if parent:b.parent=armature.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    groups={n:obj.vertex_groups.new(name=n) for n in joints}
    for j,weights in enumerate(influences):
        for name,val in weights.items():
            if val>0:groups[name].add([j],val,'REPLACE')
    mod=obj.modifiers.new('Skin','ARMATURE');mod.object=root
    obj.parent=root
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True);root.select_set(True)
    name=names[i]+('_'+split if split else '')
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('art/'+name+'.glb'),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
    print(names[i],len(vs),'points',len(faces),'polygons')
def divide_coat():
    # Keep every island closed across a moving waist seam. Trim all layers
    # (including shirt, tie and outer coat) in their rest pose before skinning.
    z=1.044
    source=faces.copy()
    faces.clear()
    cut={}
    for i,p in enumerate(vs):
        if .92<p[2]<1.19:
            influences[i]={'Spine' if p[2]>=z else 'Pelvis':1.}
    for face in source:
        high=[vs[i][2]>=z for i in face]
        if all(high) or not any(high):
            faces.append(face)
            continue
        for above,owner in [(True,'Spine'),(False,'Pelvis')]:
            out=[]
            for j,b in enumerate(face):
                a=face[j-1]
                if high[j-1]!=high[j]:
                    key=(min(a,b),max(a,b),above)
                    if key not in cut:
                        t=(z-vs[a][2])/(vs[b][2]-vs[a][2])
                        q=Vector(vs[a]).lerp(Vector(vs[b]),t)
                        cut[key]=point(tuple(q),colors[b],owner)
                    out.append(cut[key])
                if high[j]==above:out.append(b)
            if len(out)>2:faces.append(tuple(out))
    for sign,owner in [(1,'Pelvis'),(-1,'Spine')]:
        rings=[(0,-.006,z+sign*d,.154*f,.121*f) for d,f in [(0,1.05),(.009,.98),(.015,.66),(.022,.14)]]
        loft(rings if sign>0 else rings[::-1],paint('462025',1),owner,32,.08)

def generate(role,split=''):
    global vs,colors,coords,influences,faces
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    vs=[];colors=[];coords=[];influences=[];faces=[]
    if role in [2,3]:revenant(role)
    else:outfit(role)
    if split in ('Spine','Multi'):divide_coat()
    if split=='Multi':
        # The head is its own closed mesh island. Bind the collar solely
        # to the neck so it cannot become a bridge after separation.
        for j,w in enumerate(influences):
            if 'Head' in w and 'Neck' in w:
                influences[j]={'Neck':1.}
        center=-.083 if role in [2,3] else -.017
        for sign,owner in [(1,'Neck'),(-1,'Head')]:
            rings=[(0,center,1.565+sign*d,.056*f,.049*f)
                   for d,f in [(0,1.01),(.008,.96),(.017,.59),(.019,.12)]]
            loft(rings if sign>0 else rings[::-1],paint('472129',1),owner,22,.046)
    for s,side in [(-1,'L'),(1,'R')]:limbs(s,side,role in [2,3],split)
    if '--visitor' in sys.argv and role!=4:return
    if not split and ('--splits' in sys.argv or '--multi' in sys.argv):return
    export(role,split)

for role in range(5):
    if role<4 and '--visitor' not in sys.argv:
        state=random.getstate()
        for split in (['Multi'] if '--multi' in sys.argv else ['ElbowL','ElbowR','KneeL','KneeR','Spine','Multi']):
            random.setstate(state)
            generate(role,split)
        random.setstate(state)
    generate(role)
