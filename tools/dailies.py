import bpy, math, mathutils, sys, os
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=4
s.cycles.use_denoising=True
s.world.color=(.5,.51,.55)
s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.24,.24,.24,1.)
files=['art/'+name+'.glb' for name in ('usher','sentinel','visitor','feral','hollow')]
if '--' in sys.argv:files=sys.argv[sys.argv.index('--')+1:]
for i,f in enumerate(files):
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f))
    o=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    vs=[o.matrix_world@v.co for v in o.data.vertices]
    mi=mathutils.Vector([min(v[k] for v in vs) for k in range(3)])
    ma=mathutils.Vector([max(v[k] for v in vs) for k in range(3)])
    print('MODEL',f,mi,ma)
    pivot=bpy.data.objects.new('pivot',None);bpy.context.collection.objects.link(pivot)
    for obj in bpy.context.selected_objects:
        if not obj.parent:obj.parent=pivot
    scale=1.86/(ma.z-mi.z)
    pivot.scale=(scale,)*3
    pivot.location=(1.34*(i-(len(files)-1)/2)-(ma.x+mi.x)*.5*scale,0,-mi.z*scale)
bpy.ops.object.camera_add(location=(0,-6,.97),rotation=(math.pi/2,0,0))
s.camera=bpy.context.object
s.camera.data.type='ORTHO'
s.camera.data.ortho_scale=1.34*len(files)
for p,power,col in [((-3,-4,4),482,(1,.96,.91)),((3,-3,2),372,(.8,.89,1)),((0,2,3),370,(.95,.74,.57))]:
    bpy.ops.object.light_add(type='AREA',location=p)
    l=bpy.context.object
    l.data.energy=power
    l.data.color=col
    l.data.shape='DISK';l.data.size=4
    l.rotation_euler=(mathutils.Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
s.render.resolution_x=340*len(files)
s.render.resolution_y=502
s.render.filepath=os.path.abspath('captures/models.png')
bpy.ops.render.render(write_still=True)
