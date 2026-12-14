extends SceneTree
func _initialize():
	var a=load("res://art/hollow.glb").instantiate()
	root.add_child(a)
	a.print_tree_pretty()
	var s=a.find_children("*","Skeleton3D",true,false)[0]
	for b in s.get_bone_count(): print(s.get_bone_name(b),s.get_bone_global_rest(b))
	var m=a.find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
	print("MAT ",m.albedo_texture," ",m.normal_texture," ",m.roughness_texture)
	quit()
