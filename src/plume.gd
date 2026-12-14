extends RefCounted
# GLB profile: flash length, vapor travel, puff diameter, light.
const PROFILES=[
	Vector4(.24,.23,.070,3.2),Vector4.ZERO,Vector4(.20,.20,.058,2.4),
	Vector4(.48,.44,.15,7.6),Vector4(.31,.32,.086,4.),Vector4(.28,.26,.079,4.2),
	Vector4(.36,.34,.103,5.6),Vector4(.43,.39,.134,6.4),Vector4.ZERO,Vector4.ZERO,
	Vector4(.42,.42,.122,6.7),Vector4(.35,.36,.101,5.4),Vector4(.30,.31,.073,4.4)]
var pool=[]
var material=ShaderMaterial.new()
var quad=QuadMesh.new()
var cursor=0

func _init():
	material.shader=preload("res://shaders/vent.gdshader")
	material.set_shader_parameter("cloud",preload("res://art/pumice.tres"))

func intensity(model):
	return PROFILES[model].w

func emit(player,tip,model,serial,side):
	var profile=PROFILES[model]
	var sight=player.aim
	tip.scale=Vector3.ONE*profile.x*(.97+.1*sin(serial*5.2))*(1.-sight*.27)
	player.flash.light_color=Color("ffcc63") if model==5 else Color("ffae59")
	var forward=tip.global_basis.z.normalized()
	var travel=forward*profile.y
	var density=.23 if model in [2,11,12] else .49
	puff_at(player,tip.global_position,travel,profile.z,density,serial)
	# Titan alone has an offset ribbed housing. Keep its small wisp on
	# the outside of the active hand and suppress it in the sight view.
	if model==11 and sight<.1:
		var outer=player.view.global_basis.x*side
		puff_at(player,tip.global_position+outer*.026,travel*.63+outer*.162,.055,.20,serial+.5)

func puff_at(player,origin,travel,width,density,serial):
	if cursor==pool.size():
		var node=MeshInstance3D.new()
		node.layers=8
		node.mesh=quad
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(node)
		pool.append({"node":node,"life":0.})
	var puff=pool[cursor]
	cursor=(cursor+1)%36
	puff.life=1.
	puff.span=.155+width*.88
	puff.origin=origin
	puff.travel=travel
	puff.width=width*(1.-.4*player.aim)
	puff.node.set_instance_shader_parameter("seed_value",serial*.31)
	puff.node.set_instance_shader_parameter("density",density*(1.-.57*player.aim))
	puff.node.show()
	place(puff)

func place(puff):
	var age=1.-puff.life
	var rush=1.-exp(-4.2*age)
	puff.node.global_position=puff.origin+puff.travel*rush+Vector3.UP*.024*age*age
	puff.node.scale=Vector3.ONE*puff.width*(.21+.53*rush+.26*age)
	puff.node.set_instance_shader_parameter("age",age)

func advance(dt):
	for puff in pool:
		if puff.life<=0.: continue
		puff.life-=dt/puff.span
		if puff.life<=0.: puff.node.hide()
		else: place(puff)
