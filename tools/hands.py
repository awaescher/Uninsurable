"""Tailored leather sleeves and posed hands for the first person camera."""
def sweep(points,radii,m,aspect=1.,folds=0.,n=18):
    # Smooth a centre line and its widths together, retaining the knuckle pads.
    path=[Vector((*p,d)) for p,d in zip(points,radii)]
    for _ in range(2):
        path=[path[0]]+[a.lerp(b,t) for a,b in zip(path,path[1:]) for t in (.25,.75)]+[path[-1]]
    vs=[]; fs=[]; old=None
    for j,k in enumerate(path):
        c=k.xyz
        tangent=(path[min(j+1,len(path)-1)].xyz-path[max(j-1,0)].xyz).normalized()
        if old is None:
            old=Vector((1,0,0)) if abs(tangent.x)<.91 else Vector((0,0,1))
        v=tangent.cross(old).normalized()
        u=v.cross(tangent)
        old=u
        for i in range(n):
            t=i*2*pi/n
            f=k.w*(1+folds*(.47*sin(t*5+j*.29)+.32*sin(t*9-j*.04)+.22*cos(t*3+j*.52)))
            vs.append(c+f*(u*cos(t)+v*sin(t)*aspect))
            if j:
                a=(j-1)*n+i;b=(j-1)*n+(i+1)%n
                fs.append((a,b,b+n,a+n))
    fs+=[tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))]
    mesh=bpy.data.meshes.new('Tailored')
    mesh.from_pydata(vs,[],fs)
    mesh.update()
    obj=bpy.data.objects.new('Tailored',mesh)
    bpy.context.collection.objects.link(obj)
    for face in mesh.polygons:face.use_smooth=True
    finish(obj,m)

def finger(p,w):
    sweep(p,[w*x for x in (1.,1.09,.91,1.04,.88,.95,.77,.24)],leather,.96,.027,14)
    # Narrow lateral pleats at each interphalangeal bend.
    for j in (2,4):
        c=Vector(p[j]); d=(Vector(p[j+1])-Vector(p[j-1])).normalized()
        for f in (-.0016,.0016):
            rod(c+d*f,c+d*(f+.00086),w*.994,fabric,n=18)

def sleeve(start,end):
    a=Vector(start); b=Vector(end); axis=(b-a).normalized()
    sweep([a.lerp(b,t) for t in (0.,.21,.38,.53,.66,.69,.74,.77,.85,.88,.93,1.)],
          [.093,.091,.087,.078,.073,.087,.066,.074,.061,.071,.061,.055],fabric,.89,.108,28)
    rod(b-axis*.035,b+axis*.012,.065,leather,.057,n=36)
    for i in range(3):
        t=b-axis*(.026+i*.004)
        rod(t,t+axis*.0013,.064+i*.00065,trim if i==0 else black,n=32)
    for j in range(3):
        t=b-axis*(.044+j*.019)
        rod(t,t+axis*.004,.067+j*.003,black,n=36)
    # Two parallel saddle-stitched cuff seams.
    u=axis.cross(Vector((0,0,1))).normalized()
    v=axis.cross(u)
    for i in range(34):
        t=i*2*pi/34.
        c=b-axis*.014
        def at(theta):return c+.0627*(u*cos(theta)+v*sin(theta))
        rod(at(t),at(t+.098),.00075,trim,n=6)

def main_glove():
    sleeve((-.246,.369,-.372),(-.035,.071,-.125))
    sweep([(-.037,.082,-.129),(-.03,.047,-.117),(-.025,.016,-.097),(-.017,-.007,-.083),(-.018,-.028,-.076)],
          [.05,.058,.061,.061,.046],leather,.82,.055,28)
    # Thumb web and curved thumb crossing the inside of the palm.
    bulb((.021,.008,-.084),(.033,.049,.043),leather,(.16,.2,.1),26)
    finger([(.019,.034,-.088),(.041,.013,-.076),(.046,-.003,-.062),(.046,-.022,-.051),
            (.045,-.042,-.045),(.043,-.055,-.042),(.039,-.068,-.046),(.037,-.074,-.047)],.016)
    for i in range(4):
        z=-.047-.024*i
        w=[.0125,.0136,.0127,.0117][i]
        shift=.006*abs(1-i)
        finger([(-.037,.011,z-.008),(-.051,-.009,z),(-.051,-.037,z+.003),
                (-.046,-.065+shift,z),(-.036,-.084+shift,z-.002),(-.014,-.092+shift,z-.006),
                (.002,-.087+shift,z-.007),(.009,-.078+shift,z-.008)],w)
        bulb((-.046,.003,z),(.012,.017,.01),fabric,(.13,0,.2),16)
        sweep([(-.036,.051,z-.022),(-.046,.028,z-.013),(-.053,.009,z+.004)],[.006,.010,.008],fabric,.85,.11,10)
    # The curved top flaps cover the web of the hand. Stitches follow the
    # actual arc of the metacarpals rather than a straight floating strap.
    for i in range(3):
        x=-.049+.021*i
        sweep([(x,.067,-.108),(x,.048,-.079),(x,.016,-.05),(x,-.008,-.041)],
              [.008,.011,.010,.007],fabric,.54,.04,14)
    for i in range(11):
        t=i/11.
        c=Vector((.004-.049*t,.06-.02*t,-.08-.009*sin(t*pi)))
        rod(c,c+Vector((-.003,-.0013,0)),.00064,trim,n=6)
    for i in range(8):
        y=.033-i*.009
        rod((.052,y,-.066-.32*y),(.052,y-.004,-.064-.32*y),.00083,trim,n=7)
    batch('Gauntlet')

def support(k,length,w,h):
    cy=-.365 if k==7 else -length*(.55 if k==12 else .615)
    z=-.09 if k==7 else -.158 if k==12 else -.112 if k==11 else -.078
    x=.049 if k!=12 else .069
    if k==12 or k==11:
        box((0,cy,z+.008),(.093,.137,.064),black,.012)
        batch('Cradle')
    sleeve((.46,.125,-.417),(.101,cy+.082,z-.052))
    sweep([(.116,cy+.093,z-.062),(.085,cy+.054,z-.049),(.054,cy+.019,z-.037),
           (.021,cy-.005,z-.036),(-.004,cy-.009,z-.033)],
          [.045,.053,.059,.059,.048],leather,.65,.056,24)
    for i in range(4):
        yy=cy-.039+i*.025
        edge_x=-x-.014+.004*abs(1-i)
        finger([(.024,yy,z-.038),(-.002,yy,z-.042),(-.029,yy,z-.036),
                (edge_x+.006,yy,z-.021),(edge_x,yy,z+.001),(edge_x+.005,yy,z+.021),
                (edge_x+.012,yy,z+.032),(edge_x+.018,yy,z+.038)],.0128-i*.0005)
    sweep([(.043,cy+.029,z-.022),(.067,cy+.006,z-.001),(.067,cy-.029,z+.02),
           (.061,cy-.053,z+.042),(.058,cy-.077,z+.046),(.056,cy-.085,z+.043)],
          [.028,.026,.021,.017,.015,.006],leather,.86,.021)
    for i in range(3):
        sweep([(.132-i*.017,cy+.073,z-.037),(.091-i*.013,cy+.027,z-.007),
               (.077-i*.012,cy-.007,z+.002)],[.005,.011,.005],fabric,.65,.065,14)
    for i in range(4):
        c=Vector((.116-i*.009,cy+.069-i*.018,z-.015+.006*i))
        rod(c,c+Vector((-.009,.004,-.001)),.0013,black,n=9)
    for i in range(8):
        a=(.081,cy+.019-.008*i,z+.008+.003*i)
        rod(a,(a[0],a[1]-.004,a[2]+.002),.00074,trim,n=6)
    batch('Support')
