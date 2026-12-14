"""Original meshes for Lunacy Lobby. Run with blender -b --factory-startup -P tools/models.py."""
import bpy, math, random, os
from mathutils import Vector, Quaternion, Euler
from math import sin,cos,pi
random.seed(432)
r=random.uniform
P=pi
def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
def mat(name,c,rough=.48,metal=0.,light=0.):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    rgb=tuple((i/255)**2.2 for i in bytes.fromhex(c))+(1.,)
    p.inputs['Base Color'].default_value=rgb
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    if light:
        p.inputs['Emission Color'].default_value=rgb
        p.inputs['Emission Strength'].default_value=light
    return m
fabric=mat('gabardine','21252a',.67)
leather=mat('leather','252928',.39,.14)
black=mat('graphite','171b20',.31,.45)
walnut=mat('walnut','744533',.37,.03)
titan=mat('titan','546264',.32,.69)
chrome=mat('iceChrome','e3e9ee',.15,.88)
ceramic=mat('ceramic','343b47',.24,.55)
glacier=mat('glacier','91ddff',.19,.25,3.8)
edge=mat('gunmetal','6b7779',.29,.74)
plate=mat('nickel','899395',.33,.79)
brass=mat('brass','9c7951',.31,.68)
trim=mat('stitched','5d5c51',.61)
glass=mat('smoke','13262b',.09,.71)
orange=mat('fire','ff6622',.2,.25,3.8)
mint=mat('mint','b9fff0',.18,.27,3.)
blood=mat('viscera','7e1015',.25)
sinew=mat('torn','ab3330',.42)
skin=mat('porcelain','a0a491',.67)
bone=mat('bone','c9b793',.42)
hole=mat('cavity','280810',.43)
objects=[]
def finish(o,m):
    o.data.materials.append(m)
    objects.append(o)
    return o
def box(p,d,m,k=.003,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=bpy.context.object
    for v in o.data.vertices:
        v.co.x*=d[0];v.co.y*=d[1];v.co.z*=d[2]
    o.rotation_euler=rot
    if k:
        bev=o.modifiers.new('radius','BEVEL')
        bev.width=min(k,min(d)*.43)
        bev.segments=3 if k>.004 else 2
        bev.harden_normals=True
        bpy.ops.object.modifier_apply(modifier=bev.name)
    return finish(o,m)
def bulb(p,d,m,rot=(0,0,0),detail=14,rough=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=detail,ring_count=max(6,detail//2),radius=1,location=p)
    o=bpy.context.object
    for v in o.data.vertices:
        v.co.x*=d[0]*(1+r(-rough,rough));v.co.y*=d[1]*(1+r(-rough,rough));v.co.z*=d[2]*(1+r(-rough,rough))
    for pol in o.data.polygons: pol.use_smooth=True
    o.rotation_euler=rot
    return finish(o,m)
def rod(a,b,d,m,d2=None,n=10):
    a=Vector(a);b=Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=d,radius2=d if d2 is None else d2,depth=(b-a).length,location=(a+b)*.5)
    o=bpy.context.object
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return finish(o,m)
def cloth(rings,m,n=24,lobes=0,rip=0):
    vs=[];fs=[]
    for j,(cx,cy,z,w,b) in enumerate(rings):
        for i in range(n):
            t=i*2*pi/n
            f=1+lobes*sin(7*t+z*4)+lobes*.54*cos(11*t+cy*3)
            vs.append((cx+cos(t)*w*f,cy+sin(t)*b*f,z+(r(-rip,rip) if j==0 else 0)))
            if j:
                k=(j-1)*n+i;l=(j-1)*n+(i+1)%n
                fs.append((k,l,l+n,k+n))
    fs.append(tuple(reversed(range(n))))
    fs.append(tuple(range(len(vs)-n,len(vs))))
    geo=bpy.data.meshes.new('sculpt')
    geo.from_pydata(vs,[],fs)
    geo.update()
    o=bpy.data.objects.new('sculpt',geo);bpy.context.collection.objects.link(o)
    for pol in geo.polygons: pol.use_smooth=True
    return finish(o,m)
def batch(name,p=(0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    o=bpy.context.object
    bpy.context.scene.cursor.location=p
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    o.name=name
    objects.clear()
def export(name):
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('art/'+name+'.glb'),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
exec(open(os.path.join(os.path.dirname(__file__),'hands.py')).read())
exec(open(os.path.join(os.path.dirname(__file__),'field.py')).read())
exec(open(os.path.join(os.path.dirname(__file__),'props.py')).read())
def view(k):
    reset()
    if k==3: return donner()
    if k==10: return kurier()
    # Fictional arc projectors, viewed from behind. Brushed insets, cycling top shroud.
    length=[.265,.332,.39,.62,.585,.355,.389,.639,.14,.14,.691,.637,.60][k]
    w=[.052,.065,.076,.094,.084,.071,.084,.085,.081,.081,.075,.121,.133][k]
    h=[.071,.084,.109,.123,.123,.082,.102,.107,.095,.095,.093,.132,.137][k]
    c=[edge,plate,black,edge,black,brass,chrome,ceramic,brass,edge,walnut,titan,ceramic][k]
    accent=glacier if k in (6,7,9) else orange if k in [0,2,4,8] else mint
    datum=max(h*.726+.012,{4:.137,6:.099,11:.116,12:.157}.get(k,.0))
    if k != 8:
        cloth([(0,-.038,-.135,.038,.045),(0,-.041,-.05,.034,.044),(0,-.079,.004,.031,.042)],black)
        box((0,-length*.475,-.016),(w*1.04,length*.95,h*.8),black,.009)
        box((0,-length*.47,-h*.436),(w*.95,length*.89,.024),edge,.006)
        for s in (-1,1):
            box((w*.521*s,-length*.49,-.014),(.006,length*.91,.014),brass,.002)
            for i in range(6):
                box((w*.523*s,-.033-.011*i,-.028),(.005,.007,.016),leather,.0015,(.3,0,0))
    if k in [2,3,4,5,7,10,11,12]:
        box((0,-.044,-.041),(w*.97,.109,.083),leather,.014)
        box((0,-length*.71,-h*.66),(w*.73,.109,.092),black,.01,(.24,0,0))
        for i in range(9):box((0,-length*.72+i*.012,-.066),(w*.927,.007,.028),edge)
        box((0,-.116,-.094),(w*.84,.074,.138),black,.006,(-.22,0,0))
        if k==4:
            for i in range(12):box((0,-.24-.022*i,.071),(.084,.014,.014),edge)
            for s in (-1,1):
                box((s*.036,-.465,.074),(.014,.036,.105),black,.005)
                box((s*.036,-.465,.122),(.01,.035,.01),accent)
    if k==11:
        box((-.106,-.18,-.045),(.103,.166,.146),ceramic,.016)
        for k2 in range(8):
            box((-.113,-.103,-.088+.013*k2),(.083,.017,.007),brass,.002)
        for i in range(7):
            box((0.,-.237-i*.034,.091),(.13,.018,.02),titan,.004)
    if k==12:
        batch("Housing")
        for i in range(6):
            a=pi*i/3.
            box((.102*cos(a),-.417,.102*sin(a)),(.04,.466,.044),titan,.016,(0,-a,0))
            box((.102*cos(a),-.191,.102*sin(a)),(.023,.037,.026),orange,.009,(0,-a,0))
        for y in [-.203,-.371,-.584]:
            bpy.ops.mesh.primitive_torus_add(major_radius=.123,minor_radius=.012,major_segments=38,minor_segments=8,location=(0,y,0),rotation=(pi/2,0,0))
            finish(bpy.context.object,brass)
        batch("Rotor")
    if k==6:
        for side in (-1,1):
            box((.043*side,-.144,-.016),(.009,.289,.039),chrome,.004)
            for i in range(5): box((.048*side,-.113-.007*i,-.023),(.002,.003,.021),ceramic,.0006)
    if k==7:
        batch("Housing")
        for stripe in range(14):
            box((0.,-.28-stripe*.013,-.064),(.086,.009,.057),brass if stripe in (0,13) else leather,.003)
        batch('Slider')
    if objects: batch("Housing")
    main_glove()
    if k in [2,3,4,7,10,11,12]: support(k,length,w,h)
    if k==8:
        # Nova. A segmented ceramic shell, enamel band and off-axis silhouette.
        enamel=mat('lichen','596543',.46,.32)
        paint=mat('ochre','d99b37',.36,.41)
        line=mat('wornLip','84896b',.42,.51)
        y=-.052
        bulb((0,y,.017),(.058,.058,.086),black,detail=42)
        for j in range(7):
            a=(j-3)*.022
            rad=.059*math.sqrt(1.-(a/.092)**2)
            for i in range(14):
                t=i*pi/7
                box((rad*cos(t),y+rad*sin(t),a+.017),(.012,rad*.414,.020),paint if j==5 else enamel,.003,(0,a*6.8,t))
        for z,radius,m in [(.092,.042,enamel),(.099,.038,paint),(.104,.036,black),(.116,.027,edge),(-.066,.031,edge)]:
            rod((0,y,z-.006),(0,y,z+.004),radius,m,n=40)
        box((0,y,.133),(.041,.045,.028),titan,.006)
        box((.012,y,.149),(.086,.033,.009),edge,.003)
        box((.064,y,.105),(.011,.026,.097),line,.003,(0,-.29,0))
        box((.079,y,.033),(.011,.026,.062),enamel,.003)
        bpy.ops.mesh.primitive_torus_add(major_radius=.029,minor_radius=.0027,major_segments=48,minor_segments=9,location=(-.049,y+.014,.119),rotation=(pi/2,.27,-.32))
        finish(bpy.context.object,plate)
        for i in range(3):box((.079,y+.014,.042-.008*i),(.009,.002,.003),paint,.0006)
        for s in [-1,1]:
            rod((s*.012,y+.022,.132),(s*.012,y+.025,.132),.004,brass,n=16)
        batch('Shroud')
        export('arc8')
        return
    box((0,-length*.51,h*.29),(w,length,h*.78),c,.008)
    box((0,-.049,h*.37),(w*1.14,.093,h*.66),chrome if k==6 else black,.008)
    box((0,-.001,h*.351),(w*.88,.013,h*.49),chrome if k==6 else edge,.005)
    box((0,.006,h*.372),(w*.64,.003,h*.34),black,.001)
    for s in (-1,1):
        for i in range(7 if k!=3 else 14):
            box((s*w*.57,-.013-i*.009,h*.364),(.005,.005,h*.49),edge,.001,(-.29,0,0))
        box((s*w*.419,-length*.63,h*.681),(.007,length*.616,.004),edge,.001)
        box((s*w*.478,-length*.61,h*.32),(.008,length*.62,h*.343),black)
        box((s*w*.513,-length*.622,h*.321),(.003,length*.557,.004),accent,.001)
        for frac in [.18,.315,.74,.91]:
            y=-length*frac
            rod((s*w*.49,y,.006),(s*w*.568,y,.006),.004,brass,n=12)
            rod((s*w*.557,y,.006),(s*w*.575,y,.006),.002,black,n=6)
        box((s*.014,-.026,(datum+h*.55)*.5),(.013,.029,datum-h*.55+.002),black,.002)
        box((s*.014,-.011,datum),(.006,.002,.003),accent,.0006)
    for i in range(3):box((0,.008,h*.42-i*.006),(.017-i*.003,.001,.002),accent,.0002)
    box((0,-length*.505,h*.684),(w*.53,length*.564,.004),black,.001)
    for i in range(10):
        box((0,-length*(.304+.043*i),h*.711),(w*.37,.004,.003),edge,.0008,(0,0,.24))
    box((0,-length*.94,(datum+h*.565)*.5),(.008,.015,datum-h*.565),black,.001)
    box((0,-length*.94,datum-.0018),(.004,.016,.0036),accent,.0004)
    for name,y in [('AimPlane',-.011),('AimTip',-length*.94)]:
        guide=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(guide)
        guide.location=(0,y,datum)
    for sign in (-1,1):
        for j in range(15):
            yy=-length*(.38+j*.017)
            box((w*.521*sign,yy,.002),(.0013,.0013,.0035 if j%5 else .0062),plate,.0001)
    for j in range(4):
        box((0.,.004,h*.172-.004*j),(.037-.003*j,.009,.002),edge,.0004)
    if k==6:
        box((0,-length*.556,h*.753),(w*.74,length*.843,.019),chrome,.007)
        for side in [-1,1]:
            box((side*w*.389,-length*.539,h*.734),(.009,length*.853,.019),chrome,.003,(0,side*.6,0))
            box((side*.038,-.049,h*.671),(.014,.093,.017),chrome,.004)
            for i in range(8):
                box((side*.049,-.016-i*.008,h*.42),(.003,.003,.05),ceramic,.0005,(-.23,0,0))
        box((0.,-.172,h*.851),(.008,.123,.002),ceramic,.0005)
    if k==4:
        for side in (-1,1):
            box((side*.043,-.196,.094),(.013,.188,.064),ceramic,.004)
            box((side*.046,-.154,.13),(.017,.109,.016),edge,.004)

    batch('Shroud')
    export('arc'+str(k))
    if k in [0,1,2,5,6]:
        for obj in bpy.context.scene.objects:
            if obj.type=='MESH':
                for vert in obj.data.vertices:vert.co.x*=-1
                obj.data.flip_normals()
        export('arc'+str(k)+'_left')
os.makedirs('art',exist_ok=True)
import sys
selection=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for k in (map(int,selection) if selection else range(13)):
    if k==13:palm()
    elif k in (6,7):
        reset()
        classic(k)
    elif k not in (1,9): view(k)
if not selection:palm()
