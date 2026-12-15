"""Parametric glove patterns for the four hand poses in the first person rig.

Run through models.py. Centres, panel thicknesses and stitches are in mm.
The first texture channel is cut along the inside of each pattern. A square
in that chart has the same grain size on a finger and on the cuff.
"""
import bisect

hide = mat("leatherNappa", "262526", .425)
gusset = mat("leatherGoat", "191b1e", .57)
panel = mat("leatherWax", "352e2b", .37)
thread = mat("saddle", "ad9271", .68)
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
    geo.remesh_voxel_adaptivity = .04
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
    tube = Last([(*a.lerp(b,t),w*.88,w) for t,w in
                 [(0,83),(.25,81),(.45,75),(.57,68),(.62,75),(.69,60),(.73,71),
                  (.78,61),(.81,69),(.85,55),(.88,58),(.94,48),(1.,42)]],
                (0,1,1),.95,cloth_fold)
    tube.close(pat,fabric,28)
    cuff = Last([(*(b+d*t),w*.86,w) for t,w in
                 [(-56,50),(-53,57),(-47,58),(-43,55),(-33,54),(-15,51),
                  (-11,53),(-8,53),(-4,49),(5,47),(8,43)]],(0,1,1),.87,soft_folds)
    cuff.close(pat,gusset,36)
    strap = cuff.patch(pat,hide,.20,.75,2.1,2.9,.05,36,12)
    for v in (.105,.895):
        pat.sew(lambda t:strap(t*1.88-.94,v),38,.55)
    for t in (.11,.82):
        pat.cord([cuff.at(t,(j/46-.5)*2*pi,.27) for j in range(47)],1.02,lining)
    # A recessed antique brass rivet on the fastening tab.
    p = strap(-.49,.5)
    normal = (strap(-.48,.5)-p).cross(strap(-.49,.53)-p).normalized()
    for r,h,m in [(6.,1.,lining),(4.9,1.65,brass),(3.8,1.88,black)]:
        rod(p*.001,(p+normal*h)*.001,.001*r,m,n=24)


def back_panel(pat, palm, large=False):
    flap=palm.patch(pat,panel,.16,.86,1.23,2.68,.01,32,28)
    for s in (-1,1):
        pat.sew(lambda t:flap(s*.924,.09+t*.8),13,.48)
    pat.sew(lambda t:flap(t*1.84-.92,.101),19,.49)
    for i in (-1,0,1):
        # Three tapered raised points with recessed welt edges.
        def line(t,offset=.0):
            return flap((.285+.17*t)*i+offset,.23+.61*t+.018*cos(i*pi))
        pts=[line(j/16) for j in range(17)]
        pat.cord(pts,1.78 if large else 1.24,hide)
        for s in [-1,1]:
            pat.cord([line(j/16,.045*s) for j in range(17)],.44,lining)
    pat.sew(lambda t:flap(t*1.84-.92,.90),19,.44)
    if large:
        for i in range(4):
            for j in range(3):
                u=(i-1.5)*.445+(j-1)*.059
                p=flap(u,.923-.03*abs(u))
                pat.cord([p,p+(flap(u,.937-.03*abs(u))-p)*.75],1.22,lining)


def main_glove():
    pat=Pattern()
    sleeve(pat,(-250,385,-358),(-28,83,-126))
    # Rise from the heel of the palm to a sloping line of knuckles.
    palm=Last([(-27,96,-134,34,41),(-26,77,-120,42,45),(-30,56,-105,43,48),
               (-36,34,-91,38,53),(-41,15,-86,32,55),(-45,-2,-84,26,51),
               (-45,-22,-83,18,44),(-41,-31,-83,12,35)],(0,1,1),.8,soft_folds)
    palm.close(pat,hide,32)
    back_panel(pat,palm)
    # Opposing thumb with an asymmetric, padded saddle.
    thumb=Last([(0,67,-117,22,25),(13,46,-101,26,32),(25,23,-85,23,29),
                (35,9,-78,18,20),(37,-2,-73,12,14)],(0,1,1),.91,soft_folds)
    thumb.close(pat,hide,22)
    flap=thumb.patch(pat,gusset,.13,.86,1.34,2.2,.02)
    pat.sew(lambda t:flap(.74,.08+.82*t),11,.5)
    digit(pat,[(23,29,-91),(35,15,-79),(44,-2,-67),(47,-17,-57),(47,-34,-48),
               (44,-51,-43),(39,-62,-44),(34,-70,-47)],15.7,(1,0,1),True)
    # Join the web between the thumb and first finger. Keep all of
    # this under the upper arc so the camera sees the curved seam.
    web=Last([(-13,42,-101,14,21),(-29,30,-82,17,29),(-38,17,-67,17,25),
              (-43,2,-55,16,19),(-49,-14,-50,13,16)],(0,1,1),.93,soft_folds)
    web.close(pat,hide,24)
    for i in range(4):
        z=-46-i*24
        length=(1,1.05,.99,.87)[i]
        digit(pat,[(-36,13,z-11),(-50,-6,z),(-52,-34*length,z+3),
                   (-46,-61*length,z+2),(-34,-80*length,z),(-15,-87*length,z-4),
                   (1,-84*length,z-6),(10,-77*length,z-8)],
              [12.6,13.2,12.4,11.4][i],(-1,0,.2))
    pat.build()
    batch("Gauntlet")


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
