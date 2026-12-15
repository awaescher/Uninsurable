"""Rest-space UV charts and short range ambient visibility on rigid costume pieces."""
from mathutils.bvhtree import BVHTree
import hashlib

_pattern_cache = {}


def shade_pattern(obj):
    mesh = obj.data
    if mesh.uv_layers.get("Relief"):
        return  # The left-hand export inherits both maps on the mirrored loops.
    cloth = obj.name in ("Gauntlet", "Support", "Palm", "Sleeve", "LoadingGlove")
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    if not cloth:
        # Project each hard face in the original illustration grid. The UV
        # chart follows the moving part, including its fillets and end caps.
        layer = mesh.uv_layers[0]
        for poly in mesh.polygons:
            n = poly.normal
            axis = max(range(3),key=lambda j:abs(n[j]))
            a,b = [(1,2),(0,2),(0,1)][axis]
            for i in poly.loop_indices:
                p = mesh.vertices[mesh.loops[i].vertex_index].co
                layer.uv[i].vector = p[a],p[b]

    # Reuse the bake only for identical geometry. A moving piece never
    # receives shadows from other pieces frozen in the rest pose.
    layer = mesh.uv_layers.new(name="Relief",do_init=False)
    coords = [0.]*(len(mesh.vertices)*3)
    mesh.vertices.foreach_get("co",coords)
    import array
    loops = [0]*len(mesh.loops)
    mesh.loops.foreach_get("vertex_index",loops)
    key = hashlib.sha256(array.array("f",coords)).digest(), hashlib.sha256(array.array("i",loops)).digest()
    if key not in _pattern_cache:
        pos = [p.co.copy() for p in mesh.vertices]
        normals = [p.normal.copy() for p in mesh.vertices]
        bvh = BVHTree.FromPolygons(pos,[tuple(p.vertices) for p in mesh.polygons])
        count = 28
        hemisphere = []
        for j in range(count):
            angle = j*2.39996323
            r = math.sqrt((j+.5)/count)
            hemisphere.append(Vector((r*cos(angle),r*sin(angle),math.sqrt(1.-r*r))))
        extent = .017 if cloth else .022
        values = []
        for p,n in zip(pos,normals):
            rot = n.to_track_quat("Z","Y")
            start = p+n*.00024
            block = 0.
            for sample in hemisphere:
                dist = bvh.ray_cast(start,rot@sample,extent)[3]
                if dist is not None:
                    block += (1.-dist/extent)**2
            values.append(1.-block/count)
        # Only convex edges acquire burnished highlights. Flat faces carry
        # a zero wear mask, even where their corners are strongly bevelled.
        relief = []
        for poly in mesh.polygons:
            n = poly.normal
            for i in poly.vertices:
                bend = max(0.,1.-n.dot(normals[i]))
                wear = 0. if cloth else min(1.,bend*4.5)*max(0.,(values[i]-.7)*3.3)
                # glTF flips V. Openness is stored independently on U.
                relief.extend((values[i],1.-wear))
        _pattern_cache[key] = relief
    layer.uv.foreach_set("vector",_pattern_cache[key])
    mesh.uv_layers.active_index = 0
    mesh.update()
