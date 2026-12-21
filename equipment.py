# Gameplay props in Blender coordinates. The long axis points along +Y.
for obj in sc.objects:obj.select_set(False)
for compact in (False,True):
    name="Pulse" if compact else "Driver"
    housing=[
        B((0,.02,0),(.222,.57,.204),.032,'rubber'),
        B((0,.158,.018),(.235,.37,.186),.036,'ivory'),
        B((0,-.17,.012),(.244,.19,.207),.031,'amber'),
        B((0,-.266,.019),(.187,.021,.142),.01,'rubber'),
        B((0,-.282,.015),(.121,.014,.052),.005,'lens'),
        B((0,-.03,-.20),(.118,.17,.328),.023,'seam',(radians(-14),0,0)),
        B((0,.021,.124),(.12,.502,.031),.012,'seam'),
        D((0,.371,0),.074,.12,'seam',1),
        D((0,.434,0),.054,.02,'lens',1),
        B((0,.303,.155),(.032,.025,.076),.005,'lens'),
        B((0,.289,.174),(.014,.006,.02),.002,'brass')]
    for x in [-1,0,1]:
        housing.append(B((x*.032,-.291,.015),(.018,.006,.029),.002,'ice'))
    for i in range(5):
        housing.append(B((0,.08+i*.043,.146),(.164,.019,.017),.004,'lens'))
        for s in [-1,1]:
            housing.append(B((s*.118,.082+.043*i,0),(.012,.019,.082),.004,'seam',(radians(-20),0,0)))
    for s in [-1,1]:
        housing.extend([B((.122*s,-.072,-.015),(.016,.09,.112),.007,'seam'),
                        D((.133*s,-.072,-.015),.018,.01,'ivory',2)])
        if compact:
            housing.append(B((.059*s,-.172,.163),(.033,.07,.06),.008,'rubber'))
        else:
            housing.extend([B((s*.076,-.155,.217),(.025,.079,.157),.01,'rubber',(0,-s*.125,0)),
                            B((s*.076,-.196,.201),(.012,.006,.048),.002,'brass')])
    if not compact:
        housing.extend([B((0,-.155,.289),(.161,.078,.026),.009,'rubber'),
                        B((0,-.155,.15),(.205,.118,.053),.009,'rubber'),
                        B((0,.205,-.211),(.16,.19,.297),.018,'seam'),
                        B((0,.205,-.345),(.18,.21,.062),.014,'amber'),
                        B((0,.465,.025),(.203,.237,.16),.026,'amber'),
                        D((0,.61,.038),.064,.09,'rubber',1)])
    obj=mesh(name,[],[])
    finish(obj,'seam',housing)
    b.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    b.ops.export_scene.gltf(filepath=os.path.abspath('arena/gear/'+name+'.glb'),export_apply=True,use_selection=True)
    b.data.objects.remove(obj,do_unlink=True)
