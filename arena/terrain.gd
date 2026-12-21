extends RefCounted

static func build(world):
	var lawn = world.box(Vector3(0,-.8,0),Vector3(160,.4,160),"ffffff",true)
	lawn.material_override = ShaderMaterial.new()
	lawn.material_override.shader = preload("res://lawn.gdshader")
	lawn.material_override.set_shader_parameter("grass",preload("res://leafy_grass.jpg"))
	lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var court = MeshInstance3D.new()
	court.mesh = CylinderMesh.new()
	court.mesh.top_radius = 12
	court.mesh.bottom_radius = 12
	court.mesh.height = .12
	court.position = Vector3(20,-.61,18)
	court.material_override = StandardMaterial3D.new()
	court.material_override.albedo_color = Color("e6decc")
	world.add_child(court)
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		for i in range(-10,6):
			if abs(i)<2: continue
			var p = Vector3(20,-.63,18)+axis*(i*6)
			world.box(p,Vector3(5.96,.14,5.96),"dcd5c6",false)
	world.box(Vector3(0,-.34,0),Vector3(18,.52,18),"222b3c",true)
	world.box(Vector3(0,-.06,0),Vector3(18,.12,18),"f1eadc",true)
	for i in [-1,1]:
		for j in [-1,1]:
			world.box(Vector3(i*8.5,2,j*8.5),Vector3(.52,4,.52),"252937",true)
			world.box(Vector3(i*8.5,2.4,j*8.5),Vector3(.73,2.85,.73),"b33838" if i<0 else "284477",false)
		for y in [1,1.8,2.6,3.4]:
			world.box(Vector3(0,y,i*8.5),Vector3(17,.105,.105),"28262a",true)
			if i<0:
				world.box(Vector3(-8.5,y,0),Vector3(.105,.105,17),"28262a",true)
			else:
				for j in [-1,1]:
					world.box(Vector3(8.5,y,j*5.25),Vector3(.105,.105,6.5),"28262a",true)
		for t in [-4,0,4]:
			world.box(Vector3(t,2.2,i*8.5),Vector3(.13,2.5,.14),"eee8de",false)
			if i<0 or t!=0:
				world.box(Vector3(i*8.5,2.2,t),Vector3(.14,2.5,.13),"eee8de",false)

	# Batch boxes of the same finish while keeping individual colliders.
	var groups = {}
	for obj in world.get_children():
		if obj is MeshInstance3D and obj.mesh is BoxMesh and obj!=lawn:
			var color = obj.material_override.albedo_color
			if not groups.has(color): groups[color] = []
			groups[color].append(obj)
	for group in groups.values():
		if group.size()<2: continue
		var batch = MultiMeshInstance3D.new()
		batch.multimesh = MultiMesh.new()
		batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		batch.multimesh.mesh = BoxMesh.new()
		batch.multimesh.instance_count = group.size()
		batch.material_override = group[0].material_override
		world.add_child(batch)
		for index in group.size():
			var item = group[index]
			batch.multimesh.set_instance_transform(index,Transform3D(Basis.from_scale(item.mesh.size),item.position))
			for child in item.get_children(): child.reparent(world)
			item.free()
	# A low grass ridge masks the far edge of the playable lawn.
	var strip = SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 129:
		var theta = TAU*i/128
		var height = 7+sin(5*theta)*3+sin(11*theta)*1.6+cos(18*theta)*.6
		var radial = Vector3(sin(theta),0,cos(theta))
		strip.set_normal(Vector3.UP)
		strip.set_color(Color("75964b"))
		strip.add_vertex(radial*68+Vector3.DOWN)
		strip.set_normal(Vector3.UP)
		strip.set_color(Color("95ad6e"))
		strip.add_vertex(radial*94+Vector3.UP*height)
	var ridge = MeshInstance3D.new()
	ridge.mesh = strip.commit()
	ridge.material_override = StandardMaterial3D.new()
	ridge.material_override.vertex_color_use_as_albedo = true
	ridge.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ridge)
