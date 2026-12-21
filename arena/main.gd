extends Node3D

const MASS = {"Pelvis": 9, "Chest": 15, "Head": 6, "UpperArm": 3, "Forearm": 2, "Palm": 1, "Thigh": 7, "Shin": 4, "Foot": 2}
var bodies = {}
var marks = {}
var camera = Camera3D.new()
var rig = Node3D.new()
var hits = 0
var count = Label.new()
var focus = Vector3(0,2.65,0)

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dae7ff")
	env.ambient_light_energy = 0.6
	camera.environment = env
	camera.fov = 48
	add_child(camera)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35
	add_child(sun)
	box(Vector3(0,-0.26,0),Vector3(70,.5,70),"89bba3",true)
	box(Vector3(0,-.16,0),Vector3(17,.32,17),"344967",true)
	for i in [-1,1]:
		for j in [-1,1]:
			box(Vector3(i*8,2,j*8),Vector3(.58,4,.58),"ff784f",true)
		for y in [1,2.1,3.2]:
			box(Vector3(i*8,y,0),Vector3(.1,.1,16),"b6fff1",true)
			box(Vector3(0,y,i*8),Vector3(16,.1,.1),"b6fff1",true)
		for x in [3,6,9,12]:
			box(Vector3(i*x,0,-15),Vector3(2.94,x*.85,4),"657da0",false)
		for z in [-11,-17,-23]:
			box(Vector3(i*12,2,z),Vector3(.75,4,.75),"865c42",false)
			box(Vector3(i*12,5,z),Vector3(3.7,3.5,3.7),"3b9875",false)
	for radius in [3.6,3.78]:
		for i in 64:
			var a = TAU*i/64
			var line = box(Vector3(sin(a)*radius,.006,cos(a)*radius),Vector3(.39,.01,.065),"75e6d0",false)
			line.rotation.y = a
	add_child(rig)
	var hud = CanvasLayer.new()
	add_child(hud)
	count.position = Vector2(36,28)
	count.add_theme_font_size_override("font_size",26)
	count.add_theme_constant_override("outline_size",6)
	hud.add_child(count)
	var row = HBoxContainer.new()
	hud.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.position.y -= 24
	row.add_theme_constant_override("separation",16)
	for title in ["УДАР","ЗАМЕДЛИТЬ","ЗАНОВО"]:
		var button = Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(186,66)
		button.add_theme_font_size_override("font_size",21)
		var style = StyleBoxFlat.new()
		style.bg_color = Color("ce452d" if title=="УДАР" else "16243e")
		style.set_corner_radius_all(18)
		button.add_theme_stylebox_override("normal",style)
		row.add_child(button)
		match title:
			"УДАР": button.pressed.connect(func(): hit(bodies.Head))
			"ЗАНОВО": button.pressed.connect(reset)
			_: button.pressed.connect(func():
				Engine.time_scale = .28 if Engine.time_scale==1 else 1.0
				button.text = "ОБЫЧНО" if Engine.time_scale<1 else "ЗАМЕДЛИТЬ")
	reset()

func box(at,size,color,solid):
	var obj = MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.mesh.size = size
	obj.material_override = StandardMaterial3D.new()
	obj.material_override.albedo_color = Color(color)
	add_child(obj)
	obj.position = at
	if solid:
		var wall = StaticBody3D.new()
		obj.add_child(wall)
		collider(wall,size)
	return obj

func collider(body,size):
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)

func reset():
	for child in rig.get_children():
		child.free()
	bodies.clear()
	marks.clear()
	hits = 0
	count.text = "ИМПУЛЬС   /   Коснись куклы"
	var model = preload("res://Doll.glb").instantiate()
	rig.add_child(model)
	for key in ["Nosebleed","Bruises","Impact","Impact_001"]:
		marks[key] = model.find_child(key,true,false)
		marks[key].hide()
	assemble(model.get_node("Pelvis"),null)
	model.free()
	focus = Vector3(0,2.65,0)
	_process(0)

func assemble(part,parent):
	var kind = part.name.get_slice("_",0)
	if not MASS.has(kind): return
	var pivot = part.global_position
	var bounds = part.get_aabb()
	var body = RigidBody3D.new()
	rig.add_child(body)
	body.mass = MASS[kind]
	body.freeze = true
	body.angular_damp = 1.5
	body.collision_layer = 2
	body.collision_mask = 1
	body.global_transform = part.global_transform * Transform3D(Basis.IDENTITY,bounds.get_center())
	collider(body,bounds.size*.95)
	part.reparent(body)
	bodies[str(part.name)] = body
	if parent:
		var joint
		if kind in ["Shin","Forearm"]:
			joint = HingeJoint3D.new()
			joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
			joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-.12 if kind=="Shin" else -2.2)
			joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,2.2 if kind=="Shin" else .12)
			joint.basis = body.basis * Basis(Vector3.UP,PI/2)
		else:
			joint = ConeTwistJoint3D.new()
			joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN,{"Head":.7,"UpperArm":1.8,"Thigh":1.1}.get(kind,.45))
			joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN,.52)
			joint.basis = body.basis * Basis(Vector3.BACK,PI/2)
		rig.add_child(joint)
		joint.position = pivot
		joint.node_a = joint.get_path_to(parent)
		joint.node_b = joint.get_path_to(body)
	for child in part.get_children():
		assemble(child,body)

func hit(body):
	for piece in bodies.values():
		piece.freeze = false
	hits += 1
	count.text = "ИМПУЛЬС   /   Удары  %02d" % hits
	if body == bodies.Head:
		marks.Bruises.show()
		marks.Nosebleed.show()
	elif body == bodies.UpperArm_R or body == bodies.Forearm_R:
		marks.Impact_001.show()
	else:
		marks.Impact.show()
	var impulse = Vector3(randf_range(-10,10),22,-32)
	if body.position.z < -5: impulse.z *= -1
	body.apply_central_impulse(impulse*min(1.0,body.mass/4.0))

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==1:
		var ray = camera.project_ray_normal(event.position)
		var query = PhysicsRayQueryParameters3D.create(camera.position,camera.position+ray*50,2)
		var result = get_world_3d().direct_space_state.intersect_ray(query)
		if result: hit(result.collider)

func _process(delta):
	if bodies.is_empty(): return
	var target = bodies.Chest.position
	target.y = clampf(target.y-.4,1.05,2.65)
	focus = focus.lerp(target,1-exp(-delta*5))
	camera.position = focus + Vector3(0,5.4-focus.y,7.65)
	camera.look_at(focus)
