"""Original meshes for Uninsurable. Run with blender -b --factory-startup -P tools/models.py."""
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
exec(open(os.path.join(os.path.dirname(__file__),'patina.py')).read())
def export(name):
    for obj in bpy.context.scene.objects:
        if obj.type=='MESH':
            shade_pattern(obj)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('art/'+name+'.glb'),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
exec(open(os.path.join(os.path.dirname(__file__),'hands.py')).read())
exec(open(os.path.join(os.path.dirname(__file__),'field.py')).read())
exec(open(os.path.join(os.path.dirname(__file__),'props.py')).read())
exec(open(os.path.join(os.path.dirname(__file__),'casing.py')).read())


def view(k):
    reset()
    if k==3: return donner()
    if k==10: return kurier()
    # Existing viewmodel sockets and animation groups stay independent of
    # the sculpt. Each projector has its own alloy, silhouette and trim.
    if k != 8:
        length,w,h,body,trim_mat,accent={
            0:(.265,.052,.071,iron_blue,edge,orange),
            2:(.39,.076,.109,titan,ochre,orange),
            4:(.585,.084,.123,ceramic,plate,orange),
            5:(.355,.071,.082,brass,patina,mint),
            11:(.637,.121,.132,olive,titan,ivory),
            12:(.60,.133,.137,ceramic,patina,mint)
        }[k]
        datum=max(h*.726+.012,{4:.137,11:.116,12:.157}.get(k,.0))
        furniture(k,length*1000,w*520,h*1000,body,trim_mat)
        batch("Housing")
        if k==12: whorl()
    main_glove()
    if k in [2,4,11,12]: support(k,length,w,h)
    if k==8:
        # Nova. A segmented ceramic shell, enamel band and off-axis silhouette.
        enamel=mat('lichen','596543',.46,.32)
        paint=mat('ochre','d99b37',.36,.41)
        line=mat('wornLip','84896b',.42,.51)
        y=-.052
        bulb((0,y,.017),(.058,.058,.086),black,detail=42)
        rosette(y*1000)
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
    casing=compact if k in (0,2,5) else monolith
    casing(k,length*1000,w*534,h*1000,body,trim_mat)
    crown(k,length*1000,h*1000,datum,accent)
    for name,y in [('AimPlane',-.011),('AimTip',-length*.94)]:
        guide=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(guide)
        guide.location=(0,y,datum)
    batch('Shroud')
    export('arc'+str(k))
    if k in [0,2,5]:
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
