extends SceneTree

var failed = false

func _initialize():
	call_deferred("test")

func wait_for(n):
	for i in n:
		await physics_frame

func check(condition,description):
	if not condition:
		push_error(description)
		failed = true

func test():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await wait_for(110)
	check(a.bodies.Head.position.y>4,"Standing balance")
	a.toggle_scan()
	check(a.npc.scan.bones.Head.visible,"Scan")
	a.mode = 0
	a.hit(a.bodies.Shin_L)
	await wait_for(65)
	check(a.npc.state=="Хромает" and a.npc.damage.Shin_R==0,"Local damage")
	a.mode = 1
	a.hit(a.bodies.Shin_L)
	await wait_for(200)
	check(a.npc.state=="Ползёт" and a.bodies.Pelvis.position.y<1.2,"Crawl")
	check(a.npc.scan.tint.Shin_L.albedo_color.r>.95,"Fracture")
	a.reset()
	a.hit(a.bodies.Head)
	await wait_for(165)
	check(a.npc.state=="Нокаут" and a.bodies.Head.position.y<2,"Knockout")
	await wait_for(270)
	check(a.npc.state=="В сознании" and a.bodies.Head.position.y>4,"Recovery")
	for i in 3:
		a.hit(a.bodies.Head)
	await wait_for(350)
	check(a.npc.state=="Мёртв" and a.bodies.Head.position.y<2,"Permanent collapse")
	quit(1 if failed else 0)
