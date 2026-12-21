extends RefCounted

var bodies
var rest = {}
var damage = {}
var total = 0
var blood = 100.0
var bleed = 0.0
var panic = 0.0
var prone = false
var escape = Vector3.FORWARD
var state = "В сознании"
var down = 0.0
var stumble = 0.0
var balance = 0.0
var step = Vector3.ZERO
var anchor = Vector3.ZERO
var phase = 0.0
var facing = 0.0
var scan = preload("res://scan.gd").new()

func setup(parts):
	bodies = parts
	for key in bodies:
		var b = bodies[key]
		rest[key] = b.transform
		damage[key] = 0
		b.freeze = false
		b.can_sleep = false
	scan.setup(parts)
	scan.refresh(damage)

func strike(body,mode,dir):
	if state=="Мёртв": return
	var key = bodies.find_key(body)
	var power = [21,42,16,24,44,32,0,20,36][mode]
	if mode in [3,4,7]:
		panic = 6.0
		escape = dir
		bleed = minf(4.0,bleed+1.15)
		blood = maxf(0,blood-2)
		if key=="Chest" and (total>=24 or mode==4):
			prone = true
	var old = damage[key]
	damage[key] += power
	total += power
	scan.refresh(damage)
	var leg = is_leg(key)
	balance += [24,56,105,23,52,84,0,20,72][mode]*(1.5 if leg else 1.0)
	stumble = .72
	step = dir*[1.8,3.8,5.6,2.1,3.3,4.2,0,1.3,3.5][mode]
	if total>=240 or damage.Head>=135 or damage.Chest>=160:
		state = "Мёртв"
	elif state=="Нокаут" or (key=="Head" and (power>=40 or damage.Head>=60)):
		state = "Нокаут"
		down = 5
	elif prone or balance>=90 or (old<60 and damage[key]>=60):
		state = "Падение"
		down = 1.65
	else:
		state = "Спотыкается"

func is_leg(key):
	return key.get_slice("_",0) in ["Thigh","Shin","Foot"]

func tick(dt,player):
	if state=="Мёртв": return
	blood = maxf(0,blood-bleed*dt)
	bleed = maxf(0,bleed-.29*dt)
	panic = maxf(0,panic-dt)
	if blood<=0:
		state = "Мёртв"
		return
	if blood<25 and state!="Нокаут":
		state = "Нокаут"
		down = 5
	balance = maxf(0,balance-32*dt)
	if down>0:
		down -= dt
		if down>0: return
		anchor = bodies.Pelvis.position.slide(Vector3.UP)
		stumble = 0
		balance = 0
	var worst = 0
	var side = ""
	for k in damage:
		if is_leg(k) and damage[k]>worst:
			worst = damage[k]
			side = k.right(1)
	var crawl = prone or worst>=60 or total>=165 or blood<42
	var to_player = (player-anchor).slide(Vector3.UP)
	var distance = to_player.length()
	var direction = to_player.normalized()
	if panic>0 or prone:
		direction = -direction if distance>.4 else escape
	if distance>.2:
		facing = lerp_angle(facing,atan2(direction.x,direction.z),minf(1,dt*4))
	var speed = 0.0
	if stumble>0:
		stumble -= dt
		anchor += step*dt*maxf(stumble,0)*2
		speed = 1.5
		state = "Спотыкается"
	else:
		state = "Ползёт" if crawl else ("Хромает" if worst>0 else "В сознании")
		if panic>0 and not crawl:
			speed = 3.8 if worst else 5.2
			anchor += direction*dt*speed
		elif prone:
			speed = .0
		elif distance>4:
			speed = .7 if crawl else (1.15 if worst else 2.15)
			anchor += direction*dt*minf(speed,distance-4)
	anchor = anchor.clamp(Vector3(-44,-.6,-44),Vector3(-11,-.6,44))
	if prone and stumble<=0: state = "На земле"
	var gait = minf(1,speed)
	phase += dt*(5 if crawl else 7)*gait
	var rotation = Basis(Vector3.UP,facing)
	var tilt = Basis(Vector3.RIGHT,PI*.49 if crawl else -minf(.42,stumble*.42))
	var hip = Vector3.UP*2.15
	var height = .57 if crawl else 2.15+.07*gait*abs(sin(phase))
	if worst>0 and not crawl: height -= .22*gait*maxf(0,sin(phase))
	for k in bodies:
		var b = bodies[k]
		var pose = rest[k]
		var offset = pose.origin-hip
		var wave = sin(phase)*gait*(1 if k.ends_with("L") else -1)
		var limb = is_leg(k)
		if limb and k.ends_with(side): wave *= .22
		var angle = 0.0
		if limb or k.contains("_"):
			angle = wave*(-.34 if limb else .42)
			var joint = 0.0 if limb else 1.47
			if crawl and not limb: angle = -.76+.52*wave if not prone else -.23
			if damage[k]>=60: angle *= .12
			offset = (offset-Vector3.UP*joint).rotated(Vector3.RIGHT,angle)+Vector3.UP*joint
			if limb: offset.y += .14*maxf(0,wave)
		var target = anchor+Vector3.UP*height+rotation*tilt*offset
		var desired = rotation*tilt*Basis(Vector3.RIGHT,angle)*pose.basis
		var error = (desired*b.basis.inverse()).get_rotation_quaternion()
		var torque = error.get_axis()*wrapf(error.get_angle(),-PI,PI)
		var strength = .25 if damage[k]>=60 and k.contains("_") else 1.0
		var accel = (target-b.position)*85*strength-b.linear_velocity*12+Vector3.UP*9.8
		b.apply_central_force(accel.limit_length(64)*b.mass)
		b.angular_velocity = b.angular_velocity.lerp((torque*8*strength).limit_length(7),minf(dt*11,1))
