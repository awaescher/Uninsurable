"""Parametric glove patterns for the hand poses in the first person rig.

Run through models.py. Centres, panel thicknesses and stitches are in mm.
The first texture channel is cut along the inside of each pattern. A square
in that chart has the same grain size on a finger and on the cuff.
"""
import bisect

hide = mat("leatherNappa", "1c1c1e", .505)
gusset = mat("leatherGoat", "17181a", .62)
panel = mat("leatherWax", "202022", .53)
thread = mat("saddle", "635c51", .72)
lining = mat("threadDark", "151314", .64)


_formed = {}
def form_glove(geo):
    # Join the palm, pads, thumb saddle and fingers into one continuous
    # shell. Reproject the pattern UVs before adding welts and raised seams.
    import hashlib, array
    points = array.array('f',[0.]*(len(geo.vertices)*3))
    geo.vertices.foreach_get("co",points)
    key = hashlib.sha256(points).digest()
    if key in _formed:
        return _formed[key].copy()
    mold = bpy.data.objects.new("Last",geo)
    bpy.context.collection.objects.link(mold)
    bpy.context.view_layer.objects.active = mold
    geo.remesh_voxel_size = .00235
    geo.remesh_voxel_adaptivity = .022
    geo.use_remesh_preserve_attributes = True
    geo.use_remesh_preserve_volume = True
    bpy.ops.object.voxel_remesh()
    smooth = mold.modifiers.new("Fit","SMOOTH")
    smooth.factor = .62
    smooth.iterations = 4
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    shape = mold.data
    if not shape.uv_layers:
        raise RuntimeError("Missing hide chart after remeshing")
    shape.polygons.foreach_set('use_smooth',[True]*len(shape.polygons))
    shape.update()
    _formed[key] = shape.copy()
    bpy.data.objects.remove(mold,do_unlink=True)
    return shape


class Pattern:
    """One indexed batch per fabric. Keep UV cuts independent of shading."""
    def __init__(self):
        self.parts = {}
        self.shell = Pattern.__new__(Pattern)
        self.shell.parts = {}
        self.shell.shell = None

    def add(self, material, rows, closed=True, cap=True):
        vs, faces, coords, flat = self.parts.setdefault(material, ([], [], [], []))
        offset = len(vs)
        n = len(rows[0])
        distance = .0
        # UV origin inside the palm, duplicate only the loop UV at the cut.
        for j, row in enumerate(rows):
            vs.extend(p*.001 for p in row)
            if j:
                distance += sum((a-b).length for a,b in zip(row,rows[j-1]))/n
            u = [0.]
            for a,b in zip(row, row[1:] + row[:1]):
                u.append(u[-1]+(b-a).length)
            uv = [((x-u[-1]*.5)*.001, distance*.001) for x in u]
            if j:
                base = offset + (j-1)*n
                for i in range(n if closed else n-1):
                    a, b = base+i, base+(i+1)%n
                    faces.append((a,b,b+n,a+n))
                    coords.extend([last[i],last[i+1],uv[i+1],uv[i]])
            last = uv
        if cap and closed:
            for j, order in [(0,range(n-1,-1,-1)), (len(rows)-1,range(n))]:
                start = offset + n*j
                flat.append(len(faces))
                faces.append(tuple(start+i for i in order))
                radius = (rows[j][0]-rows[j][n//2]).length*.0005
                coords.extend((radius*cos(i*2*pi/n),radius*sin(i*2*pi/n)) for i in order)

    def sew(self, fn, count, radius=.47, material=thread):
        # Pull both ends of each stitch through the leather.
        for j in range(count):
            pts = [fn((j+t)/count) for t in (.04,.21,.65,.79)]
            self.cord(pts,radius,material)

    def cord(self, pts, radius, material):
        rows = []
        prev = None
        for i,p in enumerate(pts):
            d = (pts[min(len(pts)-1,i+1)]-pts[max(i-1,0)]).normalized()
            if prev is None:
                prev = Vector((1,0,0)) if abs(d.x)<.8 else Vector((0,1,0))
            b = d.cross(prev).normalized()
            prev = b.cross(d)
            f = radius*(.48 if i in (0,len(pts)-1) else 1.)
            rows.append([p+f*(prev*cos(t*pi/3)+b*sin(t*pi/3)) for t in range(6)])
        self.add(material,rows)

    def build(self):
        if self.shell is not None:
            self.shell.build()
        for material,(vs,faces,coords,flat) in self.parts.items():
            geo = bpy.data.meshes.new("Pattern")
            geo.from_pydata(vs,[],faces)
            geo.update()
            geo.polygons.foreach_set('use_smooth',[True]*len(faces))
            for i in flat:
                geo.polygons[i].use_smooth = False
            layer = geo.uv_layers.new(name="UVMap")
            layer.uv.foreach_set("vector",[v for p in coords for v in p])
            if self.shell is None:
                geo=form_glove(geo)
            obj = bpy.data.objects.new("Pattern",geo)
            bpy.context.collection.objects.link(obj)
            finish(obj,material)
        self.parts.clear()


class Last:
    """Rounded sections transported around a centreline, without twisting."""
    def __init__(self, path, front, squareness=.91, ripple=None, smooth=2):
        knots = [tuple(row) for row in path]
        for _ in range(smooth):
            knots = [knots[0]]+[tuple(x+(y-x)*t for x,y in zip(a,b))
                    for a,b in zip(knots,knots[1:]) for t in (.25,.75)]+[knots[-1]]
        self.frames = []
        self.lengths = [0.]
        self.ripple = ripple
        self.power = squareness
        points = [Vector(k[:3]) for k in knots]
        f = Vector(front)
        for i,(p,k) in enumerate(zip(points,knots)):
            d = (points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
            if abs(d.dot(f.normalized()))>.996:
                f = Vector((0,1,0)) if abs(d.y)<.8 else Vector((1,0,0))
            side = d.cross(f).normalized()
            f = side.cross(d)
            self.frames.append((p,f*k[3],side*k[4]))
            if i:
                self.lengths.append(self.lengths[-1]+(points[i]-points[i-1]).length)
        self.lengths = [x/self.lengths[-1] for x in self.lengths]

    def at(self,t,a,lift=0.):
        t = min(1.,max(.0,t))
        j = max(1,bisect.bisect_left(self.lengths,t))
        k = (t-self.lengths[j-1])/max(.00001,self.lengths[j]-self.lengths[j-1])
        p,u,v = (x.lerp(y,k) for x,y in zip(self.frames[j-1],self.frames[j]))
        def form(y): return math.copysign(abs(y)**self.power,y)
        r = u*form(cos(a))+v*form(sin(a))
        if self.ripple:
            lift += self.ripple(t,a)
        return p+r+r.normalized()*lift

    def close(self,pat,material,n):
        if material==hide: pat=pat.shell
        pat.add(material,[[self.at(t,(2*i/n-1)*pi) for i in range(n)] for t in self.lengths])

    def patch(self,pat,material,start,end,half,thick,tilt=0.,n=18,m=10):
        # Skived edges, rounded corners and a bowed welt across the hand.
        def point(u,v):
            angle = u*half*(1-.09*abs(2*v-1)**6)
            t = start+(end-start)*(.045*abs(u)**5+v*(1-.09*abs(u)**5))+tilt*u
            height = thick*(1.-abs(u)**8)*(1.-abs(2*v-1)**8)
            return self.at(t,angle,height-.36)
        pat.add(material,[[point(i*2/n-1,j/m) for i in range(n+1)] for j in range(m+1)],False)
        return point


def soft_folds(t,a):
    return (.74*sin(6*a+7*t)+.21*cos(13*a-13*t)+.22*sin(29*t+2*a))*sin(t*pi)


def digit(pat, path, width, facing, long=False):
    # Lateral gusset with a single uninterrupted piece of leather across
    # the tip. Slightly squared pads narrow beyond the last joint.
    widths = (1.13,1.04,.94,1.,.88,.89,.83,.69,.34,.075)
    pts = [Vector(v) for v in path]
    direction = (pts[-1]-pts[-2]).normalized()
    pts.insert(-1,pts[-2].lerp(pts[-1],.58))
    pts.append(pts[-1]+direction*width*.12)
    # A glove has round knuckles. Continue the first section under the
    # palm so the visible junction never exposes a flat cylinder end.
    axis = (pts[0]-pts[1]).normalized()
    pts = [pts[0]+axis*width*.98,pts[0]+axis*width*.62]+pts
    widths = (.19,.88)+widths
    def wrinkle(t,a):
        r = .14*sin(6*a+17*t)
        for joint in (.43,.71):
            y = t-joint+.019*cos(2*a+.5)
            r += .57*math.exp(-260*y*y)*cos(y*121)
        return r*sin(pi*t)
    pad = Last([(*p,width*w*.94,width*w) for p,w in zip(pts,widths)],facing,.84,wrinkle)
    pad.close(pat,hide,16)
    for sign in (-1,1):
        pat.cord([pad.at(.09+.79*i/18,sign*(1.08+.09*sin(i*.36)),-.12) for i in range(19)],.48,gusset)
    if long:
        for j in (.43,.71):
            for d in (-.033,.021):
                pat.cord([pad.at(j+d-.022*cos(i*.49),-1.+i*.20,.09) for i in range(11)],.39,lining)
        pat.sew(lambda t:pad.at(.17+t*.62,.80,-.34),10,.42,lining)


def sleeve(pat, start, end):
    a,b = Vector(start),Vector(end)
    d = (b-a).normalized()
    def cloth_fold(t,q):
        return (2.1*sin(6*q+8*t)+1.4*cos(11*q-3*t)+
                (2.2*sin(46*t+2*cos(q))+1.6*cos(68*t+4*sin(2*q)))*t)
    tube = Last([(*a.lerp(b,t),w*.85,w*.92) for t,w in
                 [(0,83),(.25,81),(.45,75),(.57,68),(.62,75),(.69,60),(.73,71),
                  (.78,61),(.81,69),(.85,55),(.88,58),(.94,48),(1.,42)]],
                (0,1,1),.95,cloth_fold)
    tube.close(pat,fabric,28)
    cuff = Last([(*(b+d*t),w*.81,w*.94) for t,w in
                 [(-56,50),(-53,57),(-47,58),(-43,55),(-33,54),(-15,51),
                  (-11,53),(-8,53),(-4,49),(5,47),(8,43)]],(0,1,1),.87,soft_folds)
    cuff.close(pat,gusset,36)
    strap = cuff.patch(pat,hide,.20,.75,2.1,2.9,.05,36,12)
    for v in (.105,.895):
        pat.sew(lambda t:strap(t*1.88-.94,v),43,.48)
    for t in (.11,.82):
        pat.cord([cuff.at(t,(j/46-.5)*2*pi,.27) for j in range(47)],1.02,lining)
    # A recessed antique brass rivet on the fastening tab.
    p = strap(-.49,.5)
    normal = (strap(-.48,.5)-p).cross(strap(-.49,.53)-p).normalized()
    for r,h,m in [(6.,1.,lining),(4.9,1.65,brass),(3.8,1.88,black)]:
        rod(p*.001,(p+normal*h)*.001,.001*r,m,n=24)


def back_panel(pat, palm, large=False):
    # A scalloped piece of the same hide. Shallow pressed ribs follow the
    # curve over the metacarpals rather than sitting on top like hard bars.
    def flap(u,v,lift=0.):
        a=u*(1.34-.18*abs(2*v-1)**3)
        lower=.145+.095*u*u
        upper=.88-.093*u*u-.025*cos(9*u)
        if large: upper-=.032
        t=lower+(upper-lower)*v
        rib=sum(math.exp(-((u-i*(.265+.205*v))/.065)**2) for i in (-1,0,1))
        rise=1.48+(.92 if large else .63)*rib*sin(pi*v)**2
        return palm.at(t,a,rise*(1-u**10)*(1-(2*v-1)**12)-.20+lift)
    pat.add(panel,[[flap(i/24-1,j/30) for i in range(49)] for j in range(31)],False)
    for s in (-1,1):
        pat.sew(lambda t:flap(s*.934,.084+t*.835,.09),13,.39)
    for v in (.068,.926):
        pat.sew(lambda t:flap(t*1.86-.93,v,.1),23,.38)
    # The small eyelets are pressed into the leather, with a matte edge.
    for i in range(4):
        for j in range(3):
            u=(i-1.5)*.37+(j-1)*.067
            pat.cord([flap(u,.781-.035*abs(u)),flap(u,.797-.035*abs(u))],.89,lining)


def main_glove(style=None):
    pat=Pattern()
    sleeve(pat,(-258,368,-401),(-39,78,-122))
    # The heel slopes down into the sleeve. The top of the fist is a
    # double curve. The knuckle side is wider than the thumb side.
    def flex(t,a):
        fold=sin(43*t-2.7*cos(2*a))*.84*math.exp(-((t-.3)/.19)**2)
        return soft_folds(t,a)+fold+.88*sin(5*a+2*t)*sin(pi*t)
    palm=Last([(-41,88,-130,27,34),(-37,72,-117,33,40),
               (-33,56,-100,35,46),(-30,37,-85,36,50),
               (-34,19,-79,38,53),(-42,6,-82,32,49),
               (-49,-14,-83,23,46),(-51,-33,-84,18,42),
               (-49,-44,-86,10,31)],(-1,.71,.18),.91,flex)
    palm.close(pat,hide,36)
    back_panel(pat,palm)
    # The web and thumb share one tapered arc. The first rings sit
    # inside the palm so that its silhouette continues into the saddle.
    wide=6 if style==6 else 2 if style==5 else 0
    def saddle_folds(t,a):
        # Shallow, uneven compression across the leather on either side
        # of the joint. These are folds in the shell, not dark line meshes.
        d=t-.49+.025*cos(2*a+.13)
        e=t-.70+.013*sin(3*a)
        return (.72*flex(t,a)+1.55*sin(d*111)*math.exp(-310*d*d)
                +.94*sin(94*e)*math.exp(-420*e*e))
    thumb=Last([(-37,52,-94,19,23),(-28,44,-81,30,31),
                (-10,36,-78,36,38),(4,29,-67,32,34),
                (19,18,-56,26,26),(30+wide*.7,7,-51,20,21),
                (36+wide,-5,-49,19,20),(37+wide,-20,-53,17,17),
                (38+wide,-32,-53,15,16),(36+wide,-46,-55,14.3,14),
                (33+wide,-58,-58,13,13),(29+wide,-68,-60,12.7,12.6),
                (26+wide,-73,-62,10,10),(25+wide,-77,-63,6,6),
                (24+wide,-78,-64,1,1)],(.3,.72,1),.89,saddle_folds,3)
    thumb.close(pat,hide,30)
    # A bias-cut seam runs around the outside of the pad.
    pat.cord([thumb.at(.14+.8*i/40,-.64+.16*sin(i*.16),-.04) for i in range(41)],.58,gusset)
    pat.sew(lambda t:thumb.at(.16+.71*t,-.51+.16*sin(t*6+.25),-.11),21,.38,trim)
    for i in range(4):
        z=-46-i*23.2
        length=(1,1.06,1.,.88)[i]
        digit(pat,[(-43,12,z-7),(-53,-8,z),(-55,-35*length,z+3),
                   (-49,-61*length,z+2),(-34,-80*length,z),(-15,-87*length,z-4),
                   (1,-84*length,z-6),(10,-77*length,z-8)],
              [12.4,12.9,12.2,11.4][i],(-1,0,.2))
    pat.build()
    batch("Gauntlet")
    if style in (0,5,6):
        second_glove(style)
        lift={0:.021,5:.018,6:.008}[style]
        # The imported origin doubles as the pose pivot. Move the
        # sculpture in mesh space so the animation stays unchanged.
        for key in ("Gauntlet","Support"):
            mesh=bpy.context.scene.objects[key].data
            for vertex in mesh.vertices: vertex.co.z+=lift
            mesh.update()


def second_glove(style):
    # A left-hand sculpture in the same local space. The folded fingers
    # pass under the right glove and the two sleeves diverge at the wrist.
    pat=Pattern()
    sleeve(pat,(374,272,-416),(49,42,-153))
    def grain(t,a):
        return soft_folds(t,a)+.71*cos(4*a-4*t)*sin(pi*t)+1.16*sin(56*t+3.1*cos(2*a))*math.exp(-((t-.32)/.16)**2)
    palm=Last([(54,57,-157,28,31),(50,37,-143,36,39),
               (47,20,-133,39,44),(45,0,-118,39,46),
               (42,-23,-106,36,46),(41,-43,-100,33,45),
               (39,-65,-98,30,44),(35,-82,-95,19,40),
               (30,-91,-96,9,33)],(1,.83,.44),.89,grain)
    palm.close(pat,hide,36)
    back_panel(pat,palm)
    edge=10 if style==6 else 5 if style==5 else 0
    thumb=Last([(47,16,-123,21,24),(42,4,-117,29,30),
                (43,-18,-107,27,30),(44,-40,-92,23,26),
                (43+edge*.60,-59,-81,20,19),(40+edge*.73,-78,-74,15,16),
                (36+edge,-91,-69,14,14),(30+edge,-102,-66,13,13),
                (23+edge,-110,-65,13,13),(15+edge,-115,-68,11,11),
                (11+edge,-116,-70,8,7),(9+edge,-116,-71,2,2)],(1,.4,.7),.89,grain)
    thumb.close(pat,hide,26)
    pat.cord([thumb.at(.30+.60*i/40,.45+.26*sin(i*.14),-.13) for i in range(41)],.61,gusset)
    pat.sew(lambda t:thumb.at(.32+.54*t,.58+.26*sin(t*5.2+.22),-.08),14,.38,trim)
    for i in range(4):
        z=-61-i*22
        d=(0,5,0,-12)[i]
        digit(pat,[(38,-47,z-15),(41,-70,z-7),(36,-89-d,z-4),(23,-101-d,z-3),
                   (3,-106-d,z-3),(-22,-104-d,z-3),(-41,-94-d,z-5),(-50,-84-d,z-6)],
              12.4-.52*i,(0,-1,.46))
    pat.build()
    batch("Support")


def mirror_view(name):
    # A paired view is made of two independent hands. Do not duplicate
    # the extra support geometry into the left-hand asset.
    extra=bpy.context.scene.objects.get("Support")
    if extra: bpy.data.objects.remove(extra,do_unlink=True)
    for obj in bpy.context.scene.objects:
        if obj.type=='MESH':
            for vert in obj.data.vertices: vert.co.x*=-1
            obj.data.flip_normals()
    export(name)


def support(k,length,w,h):
    cy=-365 if k==7 else -length*(550 if k==12 else 615)
    z=-90 if k==7 else -158 if k==12 else -112 if k==11 else -78
    x=69 if k==12 else 49
    if k in (11,12):
        box((0,cy*.001,z*.001+.008),(.093,.137,.064),black,.012)
        batch('Cradle')
    pat=Pattern()
    sleeve(pat,(460,125,-417),(112,cy+81,z-66))
    palm=Last([(126,cy+94,z-73,32,38),(101,cy+66,z-57,38,45),(83,cy+42,z-43,39,49),
               (54,cy+19,z-38,35,54),(24,cy-5,z-38,28,52),(-4,cy-9,z-34,19,45)],
              (0,1,-1),.86,soft_folds)
    palm.close(pat,hide,28)
    back_panel(pat,palm)
    for i in range(4):
        yy=cy-39+i*25
        edge=-x-14+4*abs(1-i)
        digit(pat,[(24,yy,z-38),(-2,yy,z-42),(-29,yy,z-36),(edge+6,yy,z-21),
                   (edge,yy,z+1),(edge+5,yy,z+21),(edge+12,yy,z+32),(edge+18,yy,z+38)],
              12.8-i*.5,(0,0,-1))
    # Thenar pad curving out of the heel into the thumb.
    web=Last([(102,cy+64,z-58,23,30),(87,cy+43,z-38,29,33),
              (72,cy+21,z-16,25,24),(68,cy-2,z+1,19,20),
              (68,cy-24,z+23,14,15)],(1,1,.6),.86,soft_folds)
    web.close(pat,hide,24)
    welt=web.patch(pat,gusset,.12,.87,1.08,1.76)
    pat.sew(lambda t:welt(-.82,.12+.76*t),14,.48)
    digit(pat,[(61,cy+37,z-35),(68,cy+17,z-14),(70,cy-3,z+2),(69,cy-25,z+20),
               (65,cy-48,z+35),(61,cy-65,z+43),(57,cy-76,z+44),(54,cy-84,z+41)],
          17.4,(1,.3,1),True)
    pat.build()
    batch("Support")
