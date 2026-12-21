extends RefCounted

static func band(parent,y,height,top,bottom,color):
	var body = MeshInstance3D.new()
	body.mesh = CylinderMesh.new()
	body.mesh.radial_segments = 16
	body.mesh.height = height
	body.mesh.top_radius = top
	body.mesh.bottom_radius = bottom
	body.material_override = StandardMaterial3D.new()
	body.material_override.albedo_color = Color(color)
	body.position.y = y
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)

static func bat(parent):
	band(parent,-.58,.045,.066,.074,"212534")
	band(parent,-.395,.34,.049,.048,"283341")
	for i in 6:
		band(parent,-.54+.054*i,.012,.05,.05,"586170")
	band(parent,-.21,.04,.05,.05,"df5533")
	band(parent,.03,.44,.092,.047,"be7a41")
	band(parent,.49,.48,.103,.092,"e1ac69")
	band(parent,.75,.04,.076,.103,"eabb7d")
	band(parent,.35,.06,.097,.097,"3d2833")
	band(parent,.409,.021,.098,.098,"b6302e")

static func star(parent):
	var blade = SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var rot = Basis(Vector3.BACK,i*PI/2)
		var points = [Vector3(.028,.028,.012),Vector3(-.028,.028,.012),Vector3(-.096,.055,0),Vector3(.043,.235,0),Vector3(.055,.096,0)]
		for j in [0,1,2,0,2,3,0,3,4]:
			blade.add_vertex(rot*points[j])
	blade.generate_normals()
	var obj = MeshInstance3D.new()
	obj.mesh = blade.commit()
	obj.material_override = StandardMaterial3D.new()
	obj.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	obj.material_override.albedo_color = Color("98abbf")
	obj.material_override.metallic = .62
	obj.material_override.roughness = .28
	parent.add_child(obj)
