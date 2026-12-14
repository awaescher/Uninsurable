extends MultiMesh
## Godot's dummy renderer discards MultiMesh transforms. The isolated
## simulation build redirects writes here before loading any scenes.
## Keep the transform slots in CPU memory, with a dirty list for deltas.
var poses:Array[Transform3D]=[]
var dirty:Dictionary[int,bool]={}

func set_pose(i:int,pose:Transform3D):
	if poses.size()!=instance_count:
		poses.resize(instance_count)
	if poses[i]==pose: return
	poses[i]=pose
	dirty[i]=true

func get_pose(i:int)->Transform3D:
	return poses[i] if i<poses.size() else Transform3D.IDENTITY
