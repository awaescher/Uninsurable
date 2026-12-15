"""Cosmetic lofts and inlays for the Arc series. Loaded by models.py.

Work in a common illustration grid, with the player looking at the +Y
face. All of these parts are solid stage geometry. The cap, highlight
and side details remain in their parent mesh when the pose changes.
"""
import bmesh

ink = mat('basalt','232831',.42,.48)
patina = mat('patina','ae8953',.27,.68)
iron_blue = mat('deepSteel','3b4959',.33,.68)
olive = mat('slate','616555',.4,.51)
ochre = mat('lacquerGold','c98031',.39,.18)
ivory = mat('ivoryInlay','acc4bf',.29,.21,.23)
ebony = mat('carbon','111418',.61)
oiled = mat('rosewoodOil','713d29',.37,.03)


def enamel_mesh(verts, faces, material, fillet):
    # A narrow highlight at each turn is readable in grazing light. Keep
    # planar panels flat so the reflected windows don't buckle at the corners.
    mesh = bpy.data.meshes.new("Enamel")
    mesh.from_pydata([Vector(p)*.001 for p in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if fillet:
        bm.normal_update()
        edges = [e for e in bm.edges if e.calc_face_angle(0.) > .18]
        bmesh.ops.bevel(bm, geom=edges, offset=fillet*.001,
                        segments=3 if fillet >= 3 else 2, clamp_overlap=True)
        # A fillet clamped to a short shoulder can collapse its last
        # segment. Weld it before triangulation and glTF normal splitting.
        bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1.e-7)
    bmesh.ops.triangulate(bm, faces=[p for p in bm.faces if len(p.verts) > 4])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    o = bpy.data.objects.new("Enamel",mesh)
    bpy.context.collection.objects.link(o)
    return finish(o,material)


def join_rings(rings, material, fillet):
    n = len(rings[0])
    faces = [tuple(reversed(range(n)))]
    for j in range(len(rings)-1):
        for i in range(n):
            a = j*n+i
            b = j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
    faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    return enamel_mesh([v for ring in rings for v in ring],faces,material,fillet)


def relief(axis, face, inset, outline, material, fillet=.4):
    def draw(u,v,d):
        if axis=='top': return (u,v,d)
        if axis=='side': return (d,u,v)
        return (u,d,v)
    return join_rings([[draw(u,v,d) for u,v in outline] for d in (face,inset)],material,fillet)


def contour(rows, material, radius=1.6):
    # Each station shapes an individual octagonal section. Varying both
    # shoulders gives the castings a different silhouette in foreshortening.
    rings = []
    for y,x,b,t,c,d in rows:
        rings.append([(u,y,v) for u,v in [
            (-x+d,b),(x-d,b),(x,b+d),(x,t-c),(x-c,t),(-x+c,t),(-x,t-c),(-x,b+d)]])
    return join_rings(rings,material,radius)


def bead(x,y,z,rx,ry,rz,m):
    return bulb((x*.001,y*.001,z*.001),(rx*.001,ry*.001,rz*.001),m,detail=16)


def coin(x,y,z,radius,fill=ink,ring=edge):
    for forward,scale,m,sides in [(0,1.08,ebony,24),(.64,.89,ring,32),(1,.65,fill,24),(1.3,.36,ebony,6)]:
        rod((x*.001,(y+forward-.8)*.001,z*.001),(x*.001,(y+forward+.4)*.001,z*.001),
            radius*scale*.001,m,n=sides)


def signet(y,z,size,fill):
    # A split diamond, repeated on badges and embossed heel caps.
    for sign in (-1,1):
        relief("back",y-.45,y+.42,[(sign*x*size,z+v*size) for x,v in
            [(.12,1),(.98,.04),(.12,-1),(.12,-.54),(.55,.04),(.12,.58)]],fill,.1)
    bead(0,y+.34,z,.15*size,.37,.15*size,fill)


def cap(k,y,z,radius,depth,base,trim_mat,center):
    # Three nested bevels on the part facing the camera. The outer outline
    # and the inlaid outline don't share normals or coplanar faces.
    for dy,scale,m in [(0,1.,base),(1.1,.90,trim_mat),(1.65,.83,ink)]:
        x = radius*scale
        h = depth*scale
        outline = [(-x*.63,z-h),(x*.63,z-h),(x,z-h*.54),(x,z+h*.66),
                   (x*.69,z+h),(-x*.69,z+h),(-x,z+h*.66),(-x,z-h*.54)]
        relief("back",y+dy-2,y+dy+.36,outline,m,.65 if dy==0 else .24)
    if k in (0,5):
        signet(y+2,z,min(radius,depth)*.385,center)
        for side in (-1,1):
            for j in range(3):
                x=side*radius*(.47+j*.1)
                v=(.24+j*.057)*depth
                relief('back',y+1.79,y+2.36,[(x-.53,z-v),(x-.53,z+v),
                       (x+.53,z+v),(x+.53,z-v)],trim_mat,.16)
    elif k in (2,11):
        for j in range(3):
            v=z+(.34-j*.26)*depth
            a=(.51-j*.085)*radius
            relief('back',y+1.7,y+2.81,[(-a,v),(0,v-3),(a,v),(a,v-1.6),
                   (0,v-4.6),(-a,v-1.6)],trim_mat if j==0 else black,.18)
    else:
        coin(0,y+2,z,depth*.63,black,trim_mat)
        signet(y+3.72,z,depth*.31,trim_mat)



def escutcheon(side, x, y, z, width, height, base, face):
    # Offset, chased side panels on the exposed quarter of a shell.
    for step, sz, m in [(0,1.,base),(.6,.81,face)]:
        relief('side',side*(x-1),side*(x+step+.68),[(y+u*width*sz,z+v*height*sz) for u,v in
            [(-.5,-.35),(-.42,-.5),(.34,-.5),(.5,.2),(.46,.5),(-.41,.5),(-.5,.25)]],m,.35)
    for off in (-.406,.373):
        a,b = (x+1.15)*.001,(x+2.25)*.001
        v = (y+off*width)*.001
        rod((side*a,v,z*.001),(side*b,v,z*.001),.003,edge,n=18)
        rod((side*b,v,z*.001),(side*(b+.00053),v,z*.001),.00162,ebony,n=6)


def reed(side,x,y,z,width,height,count,m,slope=4):
    for j in range(count):
        u = y-j*width
        v = z-height*.5
        a = width*.49
        relief('side',side*(x-.85),side*(x+1.28),
               [(u,v),(u+a,v),(u+a+slope,v+height-2),(u+slope,v+height)],m,.43)


def spine(y0,y1,z,x,metal,center):
    for dy,dz,w,m in [(0,0,x,metal),(4,.7,x*.74,center)]:
        a,b = y0-dy,y1+dy
        relief('top',z-.9,z+.85+dz,[(-w*.54,a),(w*.54,a),(w,a-8),(w,b+16),
               (w*.38,b),(-w*.38,b),(-w,b+16),(-w,a-8)],m,.36)


def furniture(k,span,w,h,body,trim_mat):
    # Carved undersides, pinched through the middle and flared toward the
    # near end. Retains the shared space occupied by the glove in every pose.
    # Tuck the buried skin inside the contour. On the narrow version
    # the previous loft protruded across the inlay in the camera view.
    if k==0:
        cloth([(0,-.038,-.135,.033,.041),(0,-.044,-.068,.031,.043),
               (0,-.056,-.035,.023,.042),(0,-.064,-.018,.021,.040)],ink)
    else:
        cloth([(0,-.038,-.135,.038,.045),(0,-.041,-.05,.034,.044),(0,-.079,.004,.031,.042)],black)
    contour([(5,w*.71,-h*.33,13,5,6),(-16,w,-h*.44,18,8,7),
             (-span*.57,w,-h*.44,18,8,7),(-span*.89,w*.84,-h*.34,14,7,9),
             (-span*.95,w*.72,-h*.25,16,6,6)],ink,2.1)
    for s in (-1,1):
        relief('side',s*(w-1),s*(w+1.3),[(-15,-4),(-span*.55,-4),(-span*.52,-9),(-26,-9)],trim_mat,.45)
        reed(s,w,-24,-h*.22,7,11,6,black,-4)
    if k in (0,5): return
    if k in (2,4):
        # Broader saddle over the support glove. The front bevel follows
        # the sculpted thumb instead of leaving daylight beside the palm.
        y=-span*.615
        contour([(y+66,36,-74,-22,9,7),(y+32,52,-91,-26,13,9),
                 (y-47,53,-91,-26,13,7),(y-82,45,-78,-21,7,9),
                 (y-93,29,-62,-22,6,6)],ink,3.8)
        for side in (-1,1):
            reed(side,52,y+18,-59,9,34,8,body,-7)
    contour([(-76,w*.72,-67,-21,6,9),(-99,w*.89,-126,-25,7,11),
             (-141,w*.89,-137,-25,7,11),(-165,w*.59,-99,-30,6,8)],black,3)
    if k in (2,4): return
    contour([(-span*.47,w*.68,-62,-23,8,9),(-span*.58,w*.85,-h*.75,-25,8,9),
             (-span*.79,w*.85,-h*.75,-25,8,9),(-span*.84,w*.63,-57,-22,5,6)],body,3)
    for s in (-1,1):
        reed(s,w*.85,-span*.62,-h*.53,10,h*.27,6,ink,-4)


def compact(k,span,w,h,body,trim_mat):
    # The Argos has a dark planar roof. Aureus carries a bowed, champagne
    # coloured shoulder with fine fan inlays. Wespe uses shorter facets and
    # offsets its black cap forward of the stained metal collar.
    t=h*.68
    c={0:7,5:14,2:10}[k]
    contour([(7,w*.83,-1,t-6,c-2,5),(0,w,0,t,c,6),
             (-span*.33,w,0,t,c,6),(-span*.38,w*.92,2,t,c,4),
             (-span*.86,w*.92,2,t,c,4),(-span*.97,w*.81,3,t-3,c-2,4),
             (-span,w*.7,6,t-9,c-3,4)],body,1.6)
    cap(k,7,t*.48,w*.64,t*.322,black,trim_mat,ivory if k==0 else trim_mat)
    for s in (-1,1):
        reed(s,w,-span*.061,t*.43,8,t*.49,7,ink,-6 if k==0 else 6)
        escutcheon(s,w*.92,-span*.613,t*.429,span*.418,t*.445,ink,black)
        relief('side',s*(w*.92+.85),s*(w*.92+1.61),
               [(-span*.47,t*.39),(-span*.58,t*.39),(-span*.73,t*.48),(-span*.5,t*.48)],trim_mat,.14)
    if k==5:
        spine(-39,-span*.91,t,w*.55,patina,ink)
        for s in (-1,1):
            for i in range(10):
                y=-53-10*i
                relief('top',t+1.39,t+2.28,[(s*1.6,y),(s*10,y-9),(s*10,y-12),(s*1.6,y-2)],patina,.18)
    elif k==2:
        for i in range(6):
            y=-54-i*28
            contour([(y,w*.83,t-6,t+1,3,2),(y-12,w*.83,t-6,t+2,3,2)],ink,1)
        spine(-229,-336,t,15,iron_blue,black)
    else:
        spine(-36,-span*.89,t,w*.57,ink,black)
        for i in range(11):
            y=-51-i*8
            relief('top',t+1.29,t+2.08,[(-8,y),(8,y),(8,y-2),(-8,y-2)],iron_blue,.22)


def monolith(k,span,w,h,body,trim_mat):
    t = h*.62
    # Wide collar, stepped roof, then a different transition for each prop.
    contour([(11,w*.76,-4,t-8,11,7),(0,w,-5,t,17,9),
             (-105,w,-5,t,17,9),(-132,w*.9,1,t-6,9,6),
             (-span*.78,w*.9,1,t-6,9,6),(-span*.98,w*.59,8,t-16,6,4)],body,2.8)
    cap(k,11,t*.428,w*.68,t*.341,black,trim_mat,trim_mat)
    for s in (-1,1):
        coin(s*w*.47,13,t*.434,4.35)
        reed(s,w,-25,t*.4,9,t*.475,8,ink,-7)
        escutcheon(s,w*.9,-206,t*.47,123,40,black,body)
    spine(-44,-104,t,w*.54,ink,black)
    if k==4:
        # Split crest with a skyline of light-catching recesses.
        for s in (-1,1):
            relief('side',s*32,s*45,[(-93,57),(-114,102),(-130,112),(-244,112),
                   (-277,95),(-299,58)],iron_blue,2.4)
            relief('side',s*43,s*47,[(-119,83),(-143,103),(-234,103),(-264,83)],ink,1.3)
            reed(s,47,-147,92,12,16,8,edge,4)
        for i in range(10):
            y=-306-17*i
            contour([(y,36,t-14,t+1,4,3),(y-9,36,t-14,t+1,4,3)],black,1.2)
    if k==11:
        for j in range(8):
            y=-243-j*36
            contour([(y,60,t-31,t+8,15,5),(y-18,60,t-31,t+8,15,5)],ink,2)
            relief("top",t+6,t+9,[(-32,y-4),(32,y-4),(32,y-7),(-32,y-7)],edge)
        for s in (-1,1):
            relief('side',s*39,s*64,[(-96,-12),(-118,20),(-209,20),(-255,-10),
                (-232,-89),(-122,-89)],olive,5)
            escutcheon(s,64,-172,-31,127,81,ink,olive)
            reed(s,65,-139,-28,13,46,6,black,13)
    if k==12:
        for s in (-1,1):
            for i in range(3):
                coin(s*25,13,20+i*10,3.8,ink,patina)


def whorl():
    for i in range(6):
        a=pi*i/3.
        # Curved ceramic fins and thin bronze lips turn together.
        for r0,d,m in [(.102,.043,iron_blue),(.122,.009,black)]:
            box((r0*cos(a),-.417,r0*sin(a)),(d,.466,.044),m,.008,(0,-a,0))
        box((.102*cos(a),-.191,.102*sin(a)),(.023,.037,.026),patina,.009,(0,-a,0))
    for y in [-.203,-.371,-.584]:
        for off,rad,m in [(0,.012,ink),(.007,.006,patina),(-.007,.004,titan)]:
            bpy.ops.mesh.primitive_torus_add(major_radius=.123,minor_radius=rad,
                major_segments=64,minor_segments=10,location=(0,y+off,0),rotation=(pi/2,0,0))
            finish(bpy.context.object,m)
    for i in range(18):
        t=i*pi/9
        coin(122*cos(t),-191,122*sin(t),4.6)
    batch("Rotor")


def crown(k,span,h,level,accent):
    # Chamfered wings around the two existing in-game marker points. The
    # outline flares at the lower end to blend into the crown of the loft.
    tall=k in (4,11,12)
    z=level*1000
    base=h*(.565 if tall else .595)
    for s in (-1,1):
        wing=[(8,z),(18,z),(22,z-4),(22,z-9),(29,base+3),
              (26,base-3),(10,base-3),(8,base+3)] if tall else [
              (8,z),(18,z),(22,z-5),(22,base-3),(9,base-3)]
        relief('back',-11,-38,[(s*x,t) for x,t in wing],ink,1.3)
        coin(s*14,-10.9,z-4,3.8,ink,edge)
        bead(s*14,-9.6,z-4,2.1,1,1.6,accent)
        if tall:
            relief('back',-10.35,-12,[(s*14,z-11),(s*18,z-11),(s*23,base+3),(s*15,base+3)],black,.5)
    y=-span*.94
    relief('side',-4,4,[(y+7,z),(y-7,z),(y-18,h*.37),(y+11,h*.37)],black,.8)
    bead(0,y+7,z-2.1,2.3,.96,2.1,accent)


def rosette(y):
    # Solid staggered tiles with lightly convex facets. The dark core
    # shows through the seams when the prop turns toward the camera.
    for j in range(7):
        a=(j-3)*22
        for i in range(14):
            angle=(2*i+j%2)*pi/14
            rings=[]
            for dz in (-10,0,10):
                height=a+dz
                radius=65*math.sqrt(1-(height/96)**2)
                rings.append([(r*cos(angle+offset),y+r*sin(angle+offset),height+17)
                              for r,offset in [(radius-12,-.205),(radius-12,.205),
                              (radius,.205),(radius+1,0),(radius,-.205)]])
            join_rings(rings,ochre if j==5 else olive,1.35)
    for z in (89,96):
        rod((0,y*.001,z*.001),(0,y*.001,z*.001+.003),.0435,patina,n=40)
