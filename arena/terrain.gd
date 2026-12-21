extends RefCounted

static func build(world):
	var lawn = world.box(Vector3(0,-.8,0),Vector3(160,.4,160),"ffffff",true)
	var tex = NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = FastNoiseLite.new()
	tex.noise.frequency = .081
	tex.noise.fractal_octaves = 5
	tex.color_ramp = Gradient.new()
	tex.color_ramp.offsets = PackedFloat32Array([0,.27,.39,.56,.73,1])
	tex.color_ramp.colors = PackedColorArray([Color("795f42"),Color("958451"),Color("718844"),Color("91a956"),Color("adc075"),Color("eae1b2")])
	lawn.material_override.albedo_texture = tex
	lawn.material_override.uv1_scale = Vector3.ONE*11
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
