extends RefCounted
var shells = {}
var bones = {}
var tint = {}
var active = false

func setup(bodies):
	for key in bodies:
		var b = bodies[key]
		shells[key] = b.find_children("*","MeshInstance3D",true,false)
		var root = Node3D.new()
		b.add_child(root)
		bones[key] = root
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tint[key] = m
		var zero = Vector3.ZERO
		match key.get_slice("_",0):
			"Head":
				ellipsoid(root,m,Vector3(0,.1,0),Vector3(.47,.47,.42))
				ellipsoid(root,m,Vector3(0,-.27,.14),Vector3(.31,.24,.25))
				var dark = m.duplicate()
				dark.albedo_color = Color("122441")
				for s in [-1,1]:
					ellipsoid(root,dark,Vector3(.18*s,.02,.38),Vector3(.118,.115,.07))
				ellipsoid(root,dark,Vector3(0,-.13,.37),Vector3(.055,.078,.04))
			"Chest":
				for i in 12:
					ellipsoid(root,m,Vector3(0,i*.144-.8,-.17),Vector3(.127,.065,.115))
				for i in 6:
					var rib = MeshInstance3D.new()
					rib.mesh = TorusMesh.new()
					rib.mesh.inner_radius = .59+i*.025
					rib.mesh.outer_radius = .66+i*.025
					rib.mesh.rings = 20
					rib.mesh.ring_segments = 6
					rib.scale.z = .53
					rib.position.y = i*.137-.17
					rib.material_override = m
					root.add_child(rib)
				ellipsoid(root,m,Vector3(0,.52,0),Vector3(.99,.074,.1))
			"Pelvis":
				for s in [-1,1]:
					ellipsoid(root,m,Vector3(.32*s,0,0),Vector3(.32,.23,.21))
			"Foot": ellipsoid(root,m,zero,Vector3(.19,.12,.44))
			"Palm":
				for i in 4:
					ellipsoid(root,m,Vector3(0,0,(i-1.5)*.11),Vector3(.047,.38,.045))
			_:
				var h = .46 if key.begins_with("Thigh") or key.begins_with("Shin") else .31
				ellipsoid(root,m,zero,Vector3(.093,h*1.14,.093))
				for s in [-1,1]:
					ellipsoid(root,m,Vector3(0,s*h,0),Vector3.ONE*.135)

func ellipsoid(root,m,pos,radii):
	var obj = MeshInstance3D.new()
	obj.mesh = SphereMesh.new()
	obj.mesh.radial_segments = 12
	obj.mesh.rings = 7
	obj.scale = radii*2
	obj.position = pos
	obj.material_override = m
	root.add_child(obj)

func refresh(damage):
	for k in bones:
		var color = Color("ff3838") if damage[k]>=60 else (Color("ffb53b") if damage[k]>0 else Color("baffff"))
		tint[k].albedo_color = color
		bones[k].visible = active
		var skin = StandardMaterial3D.new()
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skin.albedo_color = Color(color,.21)
		for item in shells[k]:
			item.material_override = skin if active else null
