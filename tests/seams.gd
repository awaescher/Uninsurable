extends SceneTree
# A detached chain moves independently. No vertex or triangle can belong
# to two such chains, including at the mesh LODs generated during import.
const ACTORS=["usher","sentinel","hollow","feral"]
const SWAPS=["Spine","ElbowL","ElbowR","KneeL","KneeR"]
const ALWAYS=["UpperArmL","UpperArmR","ThighL","ThighR"]
var failures=0
var levels=0

func _initialize():
	for actor in ACTORS:
		for variant in ["","Multi"]+SWAPS:
			var path="res://art/"+actor+("_"+variant if variant else "")+".glb"
			var model=load(path).instantiate()
			var skeleton=model.find_children("*","Skeleton3D",true,false)[0]
			var body=model.find_children("*","MeshInstance3D",true,false)[0]
			var cuts=ALWAYS+(SWAPS+["Head"] if variant=="Multi" else [variant])
			var groups=[]
			for i in body.skin.get_bind_count():
				var bone=skeleton.find_bone(body.skin.get_bind_name(i))
				while bone>=0 and String(skeleton.get_bone_name(bone)) not in cuts:
					bone=skeleton.get_bone_parent(bone)
				groups.append(bone)
			for s in body.mesh.get_surface_count():
				check_surface(path,body.mesh,s,groups)
			model.free()
	if not failures: print("SEAMS OK ",ACTORS.size()*(SWAPS.size()+2)," skins, ",levels," mesh levels")
	quit(1 if failures else 0)

func fail(path,reason):
	failures+=1
	printerr("FAIL ",path," ",reason)

func check_surface(path,mesh,s,groups):
	var arrays=mesh.surface_get_arrays(s)
	var bones=arrays[Mesh.ARRAY_BONES]
	var weights=arrays[Mesh.ARRAY_WEIGHTS]
	var count=arrays[Mesh.ARRAY_VERTEX].size()
	var slots=weights.size()/count
	var owners=PackedInt32Array()
	for i in count:
		var owner=-2
		for j in range(i*slots,(i+1)*slots):
			if weights[j]<=0.: continue
			var group=groups[bones[j]]
			if owner!=-2 and group!=owner:
				fail(path,"weights cross a seam at vertex "+str(i))
				return
			owner=group
		owners.append(owner)
	check_triangles(path,owners,arrays[Mesh.ARRAY_INDEX],0)
	# ArrayMesh stores each LOD as a distance and a packed index buffer.
	var lods=mesh.get("_surfaces")[s].get("lods",[])
	for j in range(1,lods.size(),2):
		var data:PackedByteArray=lods[j]
		var indices=PackedInt32Array()
		if count<=65535:
			for k in range(0,data.size(),2): indices.append(data.decode_u16(k))
		else: indices=data.to_int32_array()
		check_triangles(path,owners,indices,(j+1)/2)

func check_triangles(path,owners,indices,level):
	levels+=1
	for i in range(0,indices.size(),3):
		var a=owners[indices[i]]
		if a!=owners[indices[i+1]] or a!=owners[indices[i+2]]:
			fail(path,"LOD %d joins separated pieces at triangle %d"%[level,i/3])
			return
