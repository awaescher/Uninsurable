"""Uninsurable ensemble. Parametric geometry, UVs and bone weights, no input meshes.
blender -b --factory-startup --disable-autoexec -P tools/rig.py
"""
import bpy, math, mathutils, sys, os, random
import numpy as np
from mathutils import Vector, Euler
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
leather=paint('242328',2)
shoe=paint('1b1819',2)
bone=paint('c8aa77')
gold=paint('d9af66',3)
iron=paint('61656a',3)
def clamp(x): return max(0.,min(1.,x))
def blend(a,b,t):return {a:1.-clamp(t),b:clamp(t)}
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
def geometry(label):
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(vs,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(label+'Skin',mesh)
    bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new(name='Surface')
    mesh.uv_layers.new(name='Class')
    uv,uv2=mesh.uv_layers[0],mesh.uv_layers[1]
    vertex_col=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
    for j,c in enumerate(colors):vertex_col.data[j].color=(*c[:3],1.)
    for j,l in enumerate(mesh.loops):
        uv.data[j].uv=coords[l.vertex_index]
        c=colors[l.vertex_index]
        uv2.data[j].uv=(c[3],1.-c[4] if len(c)>4 else 1.)
    for p in mesh.polygons:p.use_smooth=True
    mat=bpy.data.materials.new('Pigment')
    mat.use_nodes=True
    vc=mat.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Pigment'
    m=mat.node_tree.nodes['Principled BSDF']
    mat.node_tree.links.new(vc.outputs['Color'],m.inputs['Base Color'])
    mesh.materials.append(mat)
    return obj


def export(i,split=''):
    obj=geometry(names[i])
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

def neckline(visitor=False):
    # The upper neck nests underneath the sloped mandible and moves from
    # the shirt collar to the head joint. Keep the two separate for Multi.
    rows=[]
    for z,rx,ry,cy,shadow in [(1465,73,64,1,.46),(1502,65,60,3,.67),(1522,58,56,4,.81),
                             (1535,54,52,5,.82),(1542,53,51,6,.76),(1550,52,50,5,.69),
                             (1562,51,49,4,.6),(1578,51,50,4,.53),(1592,52,53,2,.63),
                             (1604,53,54,2,.71),(1621,48,53,0,.7),(1636,35,37,0,.72)]:
        row=[]
        for j in range(60):
            a=pi*(j/30-1)
            tendon=exp(-((abs(a)-(.48+.008*(z-1522)))/.19)**2)
            ridge=exp(-(a/.23)**2-((z-1545)/10)**2)
            hollow=exp(-(a/.71)**2-((z-1574)/18)**2)
            x=sin(a)*(rx+tendon*3)
            y=cy-cos(a)*(ry+2.6*tendon+4.4*ridge)
            tone=shadow*(1+.11*tendon-.28*hollow+.045*sin(7*a+.05*z))
            if visitor:
                # The nape fills the gap under the skull while the throat
                # follows the underside of the shorter chin above the collar.
                nape=(1.-cos(a))*.5
                crest=exp(-((z-1582)/31)**2)
                x*=1.+.046*crest
                y+=crest*(10.*nape-9.*(1.-nape))
                tone*=.80-.17*nape-.24*nape**3
                tone*=1.-.24*exp(-((z-1592)/15)**2)
            col=shade(paint('fff6ed',12),tone)
            row.append(point((x*.001,y*.001,z*.001),col,trunk,(a*.054,z*.001)))
        rows.append(row)
    link(rows)


def generate(role,split=''):
    global vs,colors,coords,influences,faces
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    vs=[];colors=[];coords=[];influences=[];faces=[]
    # Each pattern has its own private helpers but shares mesh buffers.
    monster=role in [2,3]
    pattern=load_pattern('undead' if monster else 'tailoring')
    pattern['revenant' if monster else 'outfit'](role)
    if not monster: neckline(role==4)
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
    for s,side in [(-1,'L'),(1,'R')]:
        pattern['undead_limbs' if monster else 'dressed_limbs'](s,side,split)
    export(role,split)


def load_pattern(name):
    scope=globals().copy()
    path=os.path.join(os.path.dirname(__file__),name+'.py')
    with open(path,encoding='utf-8') as f:
        exec(compile(f.read(),path,'exec'),scope)
    return scope


def head(index):
    global vs,colors,coords,influences,faces
    random.seed(2213+index)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    vs=[];colors=[];coords=[];influences=[];faces=[]
    load_pattern('portraits')['sculpt'](index)
    label='portrait_'+str(index)
    obj=geometry(label)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('art/'+label+'.glb'),
            export_format='GLB',use_selection=True,export_animations=False,
            export_cameras=False,export_lights=False,export_yup=True)
    print(label,len(vs),'points',len(faces),'polygons')


args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for role in range(5):
    if args and names[role] not in args and '--base' not in args: continue
    for split in ([''] if role==4 or '--base' in args else
                  ['','ElbowL','ElbowR','KneeL','KneeR','Spine','Multi']):
        random.seed(4392+role)
        generate(role,split)
if '--visitor-head' in args:
    head(2)
elif not args or '--portraits' in args:
    for index in range(6):
        head(index)
