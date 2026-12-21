extends Node3D

const MASS = {"Pelvis": 9, "Chest": 15, "Head": 6, "UpperArm": 3, "Forearm": 2, "Palm": 1, "Thigh": 7, "Shin": 4, "Foot": 2}
var bodies = {}
var marks = {}
var camera = Camera3D.new()
var rig = Node3D.new()
var hits = 0
var count = Label.new()

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dae7ff")
	env.ambient_light_energy = 0.6
	camera.environment = env
	camera.fov = 61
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
	setup_player()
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
	count.text = "ИМПУЛЬС   /   Подойди к кукле"
	var model = preload("res://Doll.glb").instantiate()
	rig.add_child(model)
	for key in ["Nosebleed","Bruises","Impact","Impact_001"]:
		marks[key] = model.find_child(key,true,false)
		marks[key].hide()
	assemble(model.get_node("Pelvis"),null)
	model.free()
	player.position = Vector3(0,.05,5.6)
	player.velocity = Vector3.ZERO
	yaw = 0
	avatar.rotation.y = PI
	timer = 0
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
	var force = Vector3.FORWARD.rotated(Vector3.UP,yaw)
	body.apply_central_impulse((force * [28,42,55][mode] + Vector3.UP * [9,15,7][mode]) * minf(1,body.mass/4))
	kickback = .065
	audio.punch.play()
	Input.vibrate_handheld(32)

var player = CharacterBody3D.new()
var avatar = preload("res://Doll.glb").instantiate()
var hud = Control.new()
var yaw = 0.0
var pitch = -.18
var first = false
var mode = 0
var timer = 0.0
var duration = .42
var phase = 0.0
var kickback = 0.0
var stick = Vector2.ZERO
var move_id = -1
var look_id = -1
var jump = false
var parts = {}
var hands = []
var audio = {}
const TOOLS = ["Джеб","Кросс","Толчок"]

func setup_player():
	for key in ["step","punch","swing"]:
		var sound = AudioStreamPlayer.new()
		add_child(sound)
		audio[key] = sound
		var wave = AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var data = PackedByteArray()
		data.resize(11024)
		var noise = 0.0
		for i in 5512:
			var t = float(i)/22050
			noise = lerpf(noise,randf_range(-1,1),.18)
			var sample = (sin(TAU*(95-140*t)*t)*.62+noise)*exp(-23*t)
			if key=="step": sample *= .27
			if key=="swing": sample = noise*.44*sin(PI*t*4)
			data.encode_s16(i*2,int(clampf(sample,-1,1)*30000))
		wave.data = data
		sound.stream = wave
	add_child(player)
	player.collision_layer = 4
	player.collision_mask = 3
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = .94
	shape.shape.height = 5.2
	shape.position.y = 2.61
	player.add_child(shape)
	player.add_child(avatar)
	for mesh in avatar.find_children("*","MeshInstance3D",true,false):
		parts[str(mesh.name)] = mesh
		if mesh.name in ["Bruises","Nosebleed","Impact","Impact_001"]:
			mesh.hide()
		elif mesh.name in ["Chest","Pelvis"]:
			var fabric = StandardMaterial3D.new()
			fabric.albedo_color = Color("147b83")
			mesh.material_override = fabric
	for side in ["L","R"]:
		for n in 4:
			var curl = -1.15 if side=="L" else 1.15
			parts["Finger"+str(n)+"_"+side].rotation.z = curl
			parts["Tip"+str(n)+"_"+side].rotation.z = curl
		var hand = parts["Forearm_"+side].duplicate()
		camera.add_child(hand)
		hand.rotation = Vector3(PI/2,0,0)
		hand.scale = Vector3.ONE*.65
		hand.hide()
		hands.append(hand)
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.draw.connect(draw_controls)
	hud.add_child(count)
	count.position = Vector2(30,26)
	count.add_theme_font_size_override("font_size",24)
	count.add_theme_constant_override("outline_size",6)

func centers():
	var s = hud.size
	return [Vector2(156,s.y-156),s-Vector2(155,146),s-Vector2(79,288),
		Vector2(s.x-90,54),Vector2(s.x-254,54),Vector2(s.x-418,54)]

func label_at(p,text,size):
	hud.draw_string(ThemeDB.fallback_font,p+Vector2(-74,size*.34),text,HORIZONTAL_ALIGNMENT_CENTER,148,size,Color.WHITE)

func draw_controls():
	var c = centers()
	var dark = Color("102239d9")
	var mint = Color("34dec4")
	hud.draw_circle(c[0],100,dark)
	hud.draw_arc(c[0],93,0,TAU,64,Color("ffffff55"),2,true)
	hud.draw_circle(c[0]+stick*61,35,mint)
	for i in range(1,6):
		var r = [0,80,54,0,0,0][i]
		if r:
			hud.draw_circle(c[i],r,Color("d65039") if i==1 else dark)
		else:
			panel(c[i],Vector2(150,56),dark,false)
		label_at(c[i],["","УДАР","Прыжок","Вид  "+("1" if first else "3"),"Заново","Время ×1" if Engine.time_scale==1 else "Время ×¼"][i],21)
	for i in 3:
		var p = slot(i)
		panel(p,Vector2(130,75),dark,i==mode)
		label_at(p,str(i+1)+"  "+TOOLS[i],19)
	if not first: return
	hud.draw_circle(hud.size/2,5,Color.BLACK)
	hud.draw_circle(hud.size/2,3,Color.WHITE)

func panel(p,s,color,selected):
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(15)
	if selected:
		style.set_border_width_all(3)
		style.border_color = Color("34dec4")
	hud.draw_style_box(style,Rect2(p-s/2,s))

func slot(i):
	return Vector2(hud.size.x/2+(i-1)*142,hud.size.y-59)

func switch_view():
	first = not first
	avatar.visible = not first
	for hand in hands: hand.visible = first
	pitch = -.17 if first else -.24

func pointer(id,p,pressed):
	if not pressed:
		if id == move_id:
			move_id = -1
			stick = Vector2.ZERO
		if id == look_id: look_id = -1
		return
	for i in 3:
		if Rect2(slot(i)-Vector2(65,38),Vector2(130,76)).has_point(p):
			if timer<=0: mode=i
			return
	var c = centers()
	for i in 6:
		var d = p-c[i]
		if (i<3 and d.length() <= [122,85,58][i]) or (i>=3 and abs(d.x)<76 and abs(d.y)<30):
			match i:
				0:
					move_id = id
					stick = (d/66).limit_length()
				1: attack()
				2: jump = true
				3: switch_view()
				4: reset()
				5: Engine.time_scale = .25 if Engine.time_scale==1 else 1.0
			return
	look_id = id

func drag(id,p,relative):
	if id==move_id:
		stick = ((p-centers()[0])/66).limit_length()
	elif id==look_id:
		yaw -= relative.x*.005
		pitch = clampf(pitch-relative.y*.004,-1.15,.85 if first else .12)

func _input(e):
	if e is InputEventScreenTouch: pointer(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag: drag(e.index,e.position,e.relative)
	elif e is InputEventMouseButton and e.button_index==1: pointer(100,e.position,e.pressed)
	elif e is InputEventMouseMotion: drag(100,e.position,e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE: jump=true
			KEY_F: attack()
			KEY_V: switch_view()
			KEY_R: reset()
			KEY_1,KEY_2,KEY_3:
				if timer<=0: mode=e.keycode-KEY_1
	hud.queue_redraw()

func attack():
	if timer>0: return
	duration = [.38,.6,.75][mode]
	timer = duration
	audio.swing.play()

func contact():
	var origin = player.position+Vector3.UP*(4.62 if first else 4.15)
	var forward = -(Basis.from_euler(Vector3(pitch,yaw,0))).z
	var best = 0.0
	var target = null
	for body in bodies.values():
		var diff = body.position-origin
		var distance = diff.length()
		var alignment = forward.dot(diff.normalized())
		if distance > [3.15,3.55,3.3][mode] or alignment<.62: continue
		var score = alignment-distance*.055
		if score>best:
			best = score
			target = body
	if target: hit(target)
	else: count.text = "ИМПУЛЬС   /   Промах"

func _physics_process(dt):
	var keys = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var axis = (stick+keys).limit_length()
	var wish = Basis(Vector3.UP,yaw)*Vector3(axis.x,0,axis.y)
	var velocity = player.velocity
	var accel = 42 if player.is_on_floor() else 12
	velocity.x = move_toward(velocity.x,wish.x*8,accel*dt)
	velocity.z = move_toward(velocity.z,wish.z*8,accel*dt)
	velocity.y -= 27*dt
	if jump and player.is_on_floor(): velocity.y = 11
	jump = false
	player.velocity = velocity
	player.move_and_slide()
	for axis_name in ["x","z"]:
		player.position[axis_name] = clampf(player.position[axis_name],-6.95,6.95)
	var angle = yaw+PI
	if not first and timer<=0 and wish.length()>.1:
		angle = atan2(wish.x,wish.z)
	avatar.rotation.y = lerp_angle(avatar.rotation.y,angle,1-exp(-20*dt))
	if timer>0:
		var old = timer
		timer = maxf(0,timer-dt)
		if old>duration*.58 and timer<=duration*.58: contact()
	var blend = clampf(1-abs(timer/duration-.58)*2.5,0,1)
	var speed = velocity.slide(Vector3.UP).length()/8
	var last_step = floor(phase/PI)
	phase += speed*dt*10
	if player.is_on_floor() and floor(phase/PI)!=last_step:
		audio.step.pitch_scale = randf_range(.85,1.08)
		audio.step.play()
	var gait = speed if player.is_on_floor() else 0.0
	avatar.position.y = abs(sin(phase))*.09*gait
	for i in 2:
		var side = ["L","R"][i]
		var sign_x = 1-i*2
		var stride = sin(phase)*gait*sign_x
		var punch = blend if mode==2 or i==mode else 0.0
		parts["Thigh_"+side].rotation.x = -.62*stride if player.is_on_floor() else -.45*sign_x
		parts["Shin_"+side].rotation.x = maxf(0,cos(phase)*sign_x)*gait*.74
		parts["UpperArm_"+side].rotation.x = lerpf(.34*stride-.32,-1.55,punch)
		parts["Forearm_"+side].rotation.x = lerpf(-1.35,-.05,punch)
		hands[i].position = Vector3(-sign_x*(.49-punch*.32),-.43+.22*punch+.03*stride,-.48-punch*.88)
	parts.Chest.rotation.y = blend*[.35,-.44,0][mode]

func _process(dt):
	kickback = move_toward(kickback,0,dt*.45)
	camera.rotation = Vector3(pitch+kickback,yaw,0)
	var eye = player.position+Vector3.UP*(4.62+avatar.position.y*.5)
	if first:
		camera.position = eye
	else:
		camera.position = player.position+Vector3.UP*3.1+camera.basis*Vector3(1.75,0,8.4)
