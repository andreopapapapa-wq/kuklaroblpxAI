extends Node3D

const MASS = {"Pelvis": 9, "Chest": 15, "Head": 6, "UpperArm": 3, "Forearm": 2, "Palm": 1, "Thigh": 7, "Shin": 4, "Foot": 2}
var bodies = {}
var npc
var status = Label.new()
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
	preload("res://terrain.gd").build(self)
	add_child(rig)
	setup_player()
	switch_view()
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
	count.text = ""
	var model = preload("res://Doll.glb").instantiate()
	rig.add_child(model)
	for key in ["Nosebleed","Bruises","Impact","Impact_001"]:
		marks[key] = model.find_child(key,true,false)
		marks[key].hide()
	assemble(model.get_node("Pelvis"),null)
	model.free()
	npc = preload("res://dummy.gd").new()
	npc.setup(bodies)
	npc.anchor = Vector3(-19,-.6,0)
	for b in bodies.values(): b.position += npc.anchor
	drops.clear()
	embedded.clear()
	fire_id = -1
	pending = false
	pitch = -.15
	hud.queue_redraw()
	player.position = Vector3(-19,-.56,6.8)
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
	count.text = ""
	if body == bodies.Head:
		marks.Bruises.show()
		marks.Nosebleed.show()
	elif body == bodies.UpperArm_R or body == bodies.Forearm_R:
		marks.Impact_001.show()
	else:
		marks.Impact.show()
	var force = Vector3.FORWARD.rotated(Vector3.UP,yaw)
	npc.strike(body,mode,force)
	body.apply_central_impulse((force * [28,42,55,14,34,48,0,12,38][mode] + Vector3.UP * [9,15,7,2,4,12,0,1,8][mode]) * minf(1,body.mass/4))
	kickback = .025 if mode==3 else .065
	audio.punch.play()
	Input.vibrate_handheld(32)

var player = CharacterBody3D.new()
var avatar = preload("res://Doll.glb").instantiate()
var hud = Control.new()
var yaw = 0.0
var pitch = -.18
var first = false
var mode = 3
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
var weapon = Node3D.new()
var drops = []
var fire_id = -1
var drop_time = 0.0
var confirmed = 0.0
var embedded = []
const TOOLS = ["Джеб","Кросс","Толчок","Гвозди","Пистолет","Удар ногой","Бинт","Звезда","Бита"]

func setup_player():
	camera.add_child(weapon)
	for key in ["step","punch","swing","shot"]:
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
			if key=="shot": sample = (sample*.65+noise*1.6)*exp(-25*t)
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
	boot = parts.Foot_R.duplicate()
	camera.add_child(boot)
	boot.hide()
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.draw.connect(draw_controls)
	hud.add_child(status)
	status.position = Vector2(30,65)
	status.add_theme_constant_override("outline_size",5)
	status.add_theme_font_size_override("font_size",22)
	hud.add_child(count)
	count.position = Vector2(30,26)
	count.add_theme_font_size_override("font_size",24)
	count.add_theme_constant_override("outline_size",6)

func centers():
	var s = hud.size
	return [Vector2(156,s.y-156),s-Vector2(155,146),s-Vector2(79,288),
		Vector2(s.x-90,54),Vector2(s.x-254,54),Vector2(s.x-418,54),Vector2(s.x-582,54)]

func label_at(p,text,size):
	hud.draw_string(ThemeDB.fallback_font,p+Vector2(-74,size*.34),text,HORIZONTAL_ALIGNMENT_CENTER,148,size,Color.WHITE)

func draw_controls():
	var c = centers()
	var dark = Color("102239d9")
	var mint = Color("34dec4")
	hud.draw_circle(c[0],100,dark)
	hud.draw_arc(c[0],93,0,TAU,64,Color("ffffff55"),2,true)
	hud.draw_circle(c[0]+stick*61,35,mint)
	for i in range(1,7):
		var r = [0,80,54,0,0,0,0][i]
		if r:
			hud.draw_circle(c[i],r,Color("d65039") if i==1 else dark)
		else:
			panel(c[i],Vector2(150,56),dark,false)
		label_at(c[i],["",("ОГОНЬ" if mode in [3,4,7] else ("БИНТ" if mode==6 else "УДАР")),"Прыжок","Вид  "+("1" if first else "3"),"Заново","Время ×1" if Engine.time_scale==1 else "Время ×¼","Скан ВКЛ" if npc.scan.active else "Рентген"][i],21)
	for i in TOOLS.size():
		var p = slot(i)
		panel(p,Vector2(78,75),dark,i==mode)
		draw_slot(p,i)
	var center = hud.size/2
	var col = Color("ff5448") if confirmed>0 else Color.WHITE
	for width in [4,2]:
		var color = Color("141a23") if width==4 else col
		hud.draw_arc(center,7,0,TAU,32,color,width,true)
		for d in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
			hud.draw_line(center+d*9,center+d*15,color,width)
	hud.draw_circle(center,2,col)
	var origin = slot(0)-Vector2(39,51)
	hud.draw_rect(Rect2(origin,Vector2(734,6)),dark)
	hud.draw_rect(Rect2(origin,Vector2(7.34*npc.blood,6)),Color("e44343"))

func panel(p,s,color,selected):
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(15)
	if selected:
		style.set_border_width_all(3)
		style.border_color = Color("34dec4")
	hud.draw_style_box(style,Rect2(p-s/2,s))

func slot(i):
	return Vector2(hud.size.x/2+(i-4)*82,hud.size.y-59)

func switch_view():
	first = not first
	avatar.visible = not first
	for hand in hands: hand.visible = first
	pitch = -.17 if first else -.24

func pointer(id,p,pressed):
	if not pressed:
		if id == fire_id: fire_id = -1
		if id == move_id:
			move_id = -1
			stick = Vector2.ZERO
		if id == look_id: look_id = -1
		return
	for i in TOOLS.size():
		if Rect2(slot(i)-Vector2(39,38),Vector2(130,76)).has_point(p):
			if timer<=0: mode=i
			return
	var c = centers()
	for i in 7:
		var d = p-c[i]
		if (i<3 and d.length() <= [122,85,58][i]) or (i>=3 and abs(d.x)<76 and abs(d.y)<30):
			match i:
				0:
					move_id = id
					stick = (d/66).limit_length()
				1:
					fire_id = id
					attack()
				2: jump = true
				3: switch_view()
				4: reset()
				6: toggle_scan()
				5: Engine.time_scale = .25 if Engine.time_scale==1 else 1.0
			return
	look_id = id

func drag(id,p,relative):
	if id==move_id:
		stick = ((p-centers()[0])/66).limit_length()
	elif id==look_id:
		yaw -= relative.x*.005
		pitch = clampf(pitch-relative.y*.004,-1.54,.85 if first else .12)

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
			KEY_X: toggle_scan()
			KEY_R: reset()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
				if timer<=0: mode=e.keycode-KEY_1
	hud.queue_redraw()

func attack():
	if timer>0: return
	duration = [.38,.6,.75,.34,.48,.72,1.1,.55,.72][mode]
	timer = duration
	if mode in [3,4,7]:
		pending = true
	else: audio.swing.play()

func contact():
	if mode in [3,4,7]: return
	if mode==6:
		if player.position.distance_to(bodies.Pelvis.position)<5 and npc.state!="Мёртв":
			npc.bleed = 0
			npc.blood = minf(100,npc.blood+20)
		return
	var origin = player.position+Vector3.UP*(4.62 if first else 4.15)
	var forward = -(Basis.from_euler(Vector3(pitch,yaw,0))).z
	var best = 0.0
	var target = null
	for body in bodies.values():
		var diff = body.position-origin
		var distance = diff.length()
		var alignment = forward.dot(diff.normalized())
		if distance > ([3.15,3.55,3.3,0,0,4.1,0,0,4.7][mode]+maxf(0,-forward.y)*2.1) or alignment<.62: continue
		var score = alignment-distance*.055
		if score>best:
			best = score
			target = body
	if target: hit(target)
	else: count.text = "ИМПУЛЬС   /   Промах"

func toggle_scan():
	npc.scan.active = not npc.scan.active
	npc.scan.refresh(npc.damage)
	hud.queue_redraw()

func _physics_process(dt):
	npc.tick(dt,player.position)
	if fire_id>=0 and mode==3: attack()
	if pending:
		pending = false
		shoot()
	update_bleeding(dt)
	status.text = npc.state + ("   •   Жёлтый — урон, красный — перелом" if npc.scan.active else "")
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
		player.position[axis_name] = clampf(player.position[axis_name],-48,48)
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
		var punch = blend if mode==2 or i==mode or (i==1 and mode in [7,8]) else 0.0
		if mode in [3,4] and i==1: punch=.82
		parts["Thigh_"+side].rotation.x = -.62*stride if player.is_on_floor() else -.45*sign_x
		if mode==5 and i==1: parts["Thigh_"+side].rotation.x -= blend*1.55
		parts["Shin_"+side].rotation.x = maxf(0,cos(phase)*sign_x)*gait*.74
		parts["UpperArm_"+side].rotation.x = lerpf(.34*stride-.32,-1.55,punch)
		parts["Forearm_"+side].rotation.x = lerpf(-1.35,-.05,punch)
		hands[i].visible = first and (mode<3 or mode==5)
		hands[i].position = Vector3(-sign_x*(.49-punch*.32),-.43+.22*punch+.03*stride,-.48-punch*.88)
	boot.visible = first and mode==5 and blend>.08
	boot.position = Vector3(.21,-1.28+blend*.87,-.8-blend*.87)
	boot.rotation.x = PI/2
	parts.Chest.rotation.y = blend*[.35,-.44,0,0,0,.32,0,-.32,-.6][mode]

func _process(dt):
	update_weapon()
	kickback = move_toward(kickback,0,dt*.45)
	camera.rotation = Vector3(pitch+kickback,yaw,0)
	var eye = player.position+Vector3.UP*(4.62+avatar.position.y*.5)
	if first:
		camera.position = eye
	else:
		camera.position = player.position+Vector3.UP*3.1+camera.basis*Vector3(1.75,0,8.4)

var pending = false
var previous_tool = -1
var boot

func block(parent,pos,size,color):
	var node = MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = size
	node.material_override = StandardMaterial3D.new()
	node.material_override.albedo_color = Color(color)
	parent.add_child(node)
	node.position = pos
	return node

func update_weapon():
	if previous_tool!=mode:
		previous_tool = mode
		for child in weapon.get_children(): child.free()
		if mode in [3,4]:
			block(weapon,Vector3.ZERO,Vector3(.19,.21,.65),"202738")
			block(weapon,Vector3(0,-.2,.16),Vector3(.14,.37,.16),"111622")
			block(weapon,Vector3(0,.12,-.22),Vector3(.034,.06,.045),"b1bbc0")
			block(weapon,Vector3(0,0,-.38),Vector3(.115,.12,.17),"393f4b")
			if mode==3:
				block(weapon,Vector3(0,-.025,.06),Vector3(.255,.286,.39),"293f72")
				block(weapon,Vector3(0,-.24,-.26),Vector3(.115,.42,.18),"59606c").rotation.x=-.24
		elif mode==8:
			block(weapon,Vector3.UP*.28,Vector3(.13,1.08,.13),"875336")
			block(weapon,Vector3.DOWN*.43,Vector3(.09,.4,.09),"302828")
		elif mode==7:
			for i in 4:
				block(weapon,Vector3.ZERO,Vector3(.055,.4,.025),"98a2b3").rotation.z=i*PI/4
		elif mode==6:
			block(weapon,Vector3.ZERO,Vector3(.26,.26,.26),"eee6da")
			for i in 2:
				block(weapon,Vector3(0,0,.131),Vector3(.17,.05,.01),"ba2727").rotation.z=i*PI/2
	var parent = camera if first else parts.Palm_R
	if weapon.get_parent()!=parent: weapon.reparent(parent,false)
	weapon.position = Vector3(.56,-.34+.018*sin(phase),-.94+kickback*2) if first else Vector3(0,-.13,.25)
	weapon.rotation = Vector3(kickback*3,.16,0) if first else Vector3(0,PI,0)
	var swing = maxf(0,1-abs(timer/duration-.58)*2.5)
	if first and mode in [7,8]:
		weapon.rotation.z = .2+swing*1.1
		weapon.position.x -= swing*.5

func shoot():
	audio.shot.pitch_scale = 1.35 if mode==3 else .85
	audio.shot.play()
	var axis = -camera.basis.z
	var ray = PhysicsRayQueryParameters3D.create(camera.position,camera.position+axis*110,3)
	var result = get_world_3d().direct_space_state.intersect_ray(ray)
	kickback = .03
	if not result or not bodies.values().has(result.collider): return
	var target = result.collider
	var eye = player.position+Vector3.UP*4.55
	var cover = PhysicsRayQueryParameters3D.create(eye,result.position,1)
	if get_world_3d().direct_space_state.intersect_ray(cover): return
	confirmed = .15
	var mark = Node3D.new()
	target.add_child(mark)
	embedded.append(mark)
	if embedded.size()>48: embedded.pop_front().queue_free()
	mark.global_position = result.position
	mark.look_at(mark.global_position+axis,Vector3.RIGHT if abs(axis.y)>.96 else Vector3.UP)
	block(mark,Vector3.ZERO,Vector3(.082,.082,.09),"481011")
	if mode==3:
		block(mark,Vector3(0,0,.19),Vector3(.026,.026,.44),"50505a")
		block(mark,Vector3(0,0,.41),Vector3(.075,.075,.025),"c9ced6")
	if mode==7:
		for i in 4:
			block(mark,Vector3.ZERO,Vector3(.05,.4,.03),"818995").rotation.z=i*PI/4
	hit(target)

func update_bleeding(dt):
	confirmed = maxf(0,confirmed-dt)
	drop_time -= dt
	if npc.bleed>0 and npc.state!="Мёртв" and drop_time<=0:
		drop_time = .34
		var p = bodies.Pelvis.position
		p.y = -.588
		var spot = MeshInstance3D.new()
		spot.mesh = CylinderMesh.new()
		spot.mesh.radial_segments = 12
		spot.mesh.height = .01
		spot.material_override = StandardMaterial3D.new()
		spot.material_override.albedo_color = Color("a00916")
		rig.add_child(spot)
		spot.position = p+Vector3(randf_range(-.34,.34),0,randf_range(-.34,.34))
		spot.rotation.y = randf()*TAU
		spot.scale = Vector3(randf_range(.15,.55),1,randf_range(.15,.42))*(1.9 if npc.prone else 1.0)
		drops.append(spot)
		if drops.size()>64: drops.pop_front().queue_free()
	hud.queue_redraw()

func draw_slot(p,i):
	var ink = Color("eee9dd")
	var metal = Color("99acbf")
	match i:
		0,1:
			for n in 4:
				hud.draw_rect(Rect2(p+Vector2(-19+n*10,-13),Vector2(9,18)),ink)
			hud.draw_rect(Rect2(p+Vector2(-17,5),Vector2(34,12)),ink)
			if i==1: hud.draw_line(p+Vector2(-16,20),p+Vector2(16,20),Color.CORAL,5)
		2: label_at(p,"⇉",38)
		3,4:
			hud.draw_rect(Rect2(p+Vector2(-23,-13),Vector2(46,14)),metal)
			hud.draw_line(p+Vector2(-10,0),p+Vector2(-15,19),ink,10)
			if i==3:
				hud.draw_rect(Rect2(p+Vector2(-25,-17),Vector2(27,21)),Color("5179bf"))
				hud.draw_line(p+Vector2(14,0),p+Vector2(9,20),metal,7)
		5:
			hud.draw_circle(p+Vector2(0,-17),5,ink)
			for v in [Vector2(-14,21),Vector2(22,-12),Vector2(2,-11),Vector2(-17,-6)]:
				hud.draw_line(p,p+v,ink,5,true)
		6:
			hud.draw_rect(Rect2(p-Vector2(17,17),Vector2(34,34)),ink)
			for d in [Vector2.RIGHT,Vector2.DOWN]: hud.draw_line(p-d*11,p+d*11,Color.CRIMSON,6)
		7:
			for n in 4:
				var d = Vector2.RIGHT.rotated(n*PI/4)*24
				hud.draw_line(p-d,p+d,metal,5,true)
			hud.draw_circle(p,5,Color.BLACK)
		8:
			hud.draw_line(p+Vector2(-18,20),p+Vector2(17,-19),Color("c49667"),7,true)
			hud.draw_line(p,p+Vector2(17,-19),Color("c49667"),12,true)
