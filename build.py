import bpy as b, os, sys
mobile = "--mobile" in sys.argv
from math import *
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
def mat(name,img=False):
    m=b.data.materials.new(name)
    m.use_nodes=True
    n=m.node_tree.nodes
    p=n.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(.79,.81,.87,1)
    p.inputs['Roughness'].default_value=.38
    if img:
        t=n.new('ShaderNodeTexImage')
        t.image=b.data.images.load(os.path.abspath(name+'.png'))
        t.image.pack()
        t.location=(-430,0)
        for out,inp in [('Color','Base Color'),('Alpha','Alpha')]:
            m.node_tree.links.new(t.outputs[out],p.inputs[inp])
        m.use_backface_culling=True
    return m
white=mat('Porcelain')
marks={k:mat(k,True) for k in ['Expression','Nosebleed','Bruises','Impact']}
def mesh(name,v,f,parent=None,m=white):
    data=b.data.meshes.new(name)
    data.from_pydata(v,[],f)
    o=b.data.objects.new(name,data)
    sc.collection.objects.link(o)
    o.parent=parent
    data.materials.append(m)
    for p in data.polygons:p.use_smooth=True
    return o
def form(name,parent,pos,profiles,e=1):
    v=[];f=[];N=32 if name=='Head' else (10 if 'Finger' in name or 'Tip' in name else 20)
    if mobile: N = {32:24,20:12,10:6}[N]
    def power(x):return copysign(abs(x)**e,x)
    for j,(z,w,h) in enumerate(profiles):
        for i in range(N):
            t=tau*i/N
            v.append((w*power(sin(t)),-h*power(cos(t)),z))
            k=j*N+i;l=j*N+(i+1)%N
            if j:f.append((k-N,l-N,l,k))
    f.extend([tuple(reversed(range(N))),tuple(range(len(v)-N,len(v)))])
    o=mesh(name,v,f,parent)
    o.location=pos
    mod=o.modifiers.new('Contour','SUBSURF')
    mod.levels=mod.render_levels=1
    return o
def decal(o,key,w,h,z,offset):
    b.context.view_layer.update()
    data=o.evaluated_get(b.context.evaluated_depsgraph_get()).data
    v=[tuple(a.co+a.normal*offset) for a in data.vertices]
    f=[tuple(p.vertices) for p in data.polygons if p.normal.y<-.12]
    d=mesh(key,v,f,o,marks[key])
    uv=d.data.uv_layers.new()
    for l in d.data.loops:
        x,y,a=v[l.vertex_index]
        uv.data[l.index].uv=tuple(max(.001,min(.999,c)) for c in (.5+x/w,.5+(a-z)/h))
    return d
origin=(0,0,0)
hips=form('Pelvis',None,(0,0,2.38),[(-.41,.63,.36),(-.39,.79,.43),(-.34,.8,.44),(.02,.735,.42),(.06,.68,.39)],.77)
body=form('Chest',hips,origin,[(-.07,.59,.35),(-.04,.71,.415),(.05,.73,.43),(.62,.705,.43),(.88,.81,.49),(1.04,.96,.53),(1.35,1.05,.51),(1.49,.94,.46),(1.62,.59,.385),(1.7,.32,.31),(1.71,.25,.24)],.84)
head=form('Head',body,(0,0,1.62),[(0,.33,.31),(.02,.47,.43),(.11,.585,.54),(.24,.633,.585),(.36,.64,.59),(.99,.64,.59),(1.13,.625,.573),(1.25,.56,.52),(1.32,.44,.4),(1.34,.29,.26)],.69)
for i,k in enumerate(['Bruises','Expression','Nosebleed']):decal(head,k,1.28,1.34,.67,.002+i*.002)
decal(body,'Impact',.86,.78,1.12,.003)
def segment(name,parent,pos,L,r,angle=0):
    o=form(name,parent,pos,[(z,r*a,r*a) for z,a in [(-L-r*.78,.32),(-L-r*.54,.86),(-L,.98),(-L*.47,1.06),(-.04,1.07),(r*.55,.95),(r*.96,.49),(r,.19)]],.91)
    o.rotation_euler.y=radians(angle)
    return o
for s,side in [(-1,'.R'),(1,'.L')]:
    leg=segment('Thigh'+side,hips,(s*.424,0,-.29),.9,.348,s*-4)
    calf=segment('Shin'+side,leg,(0,0,-.9),.87,.34,s*3)
    boot=form('Foot'+side,calf,(0,-.105,-.87),[(-.306,.29,.41),(-.29,.37,.53),(-.18,.39,.56),(.01,.38,.54),(.14,.32,.4),(.2,.2,.3)],.78)
    arm=segment('UpperArm'+side,body,(s*.982,0,1.24),.605,.27,-s*22)
    fore=segment('Forearm'+side,arm,(0,0,-.605),.565,.247,s*5)
    fore.rotation_euler.x=.21
    hand=form('Palm'+side,fore,(0,0,-.565),[(-.385,.145,.2),(-.34,.19,.28),(-.14,.203,.27),(.02,.19,.212),(.13,.135,.17)])
    hand.rotation_euler.y=s*.15
    for j in range(4):
        finger=segment('Finger'+str(j)+side,hand,(s*.069,(j-1.5)*.136,-.31),.205,.083,s*9)
        segment('Tip'+str(j)+side,finger,(0,0,-.205),.147,.078,s*34)
    thumb=segment('Thumb'+side,hand,(-s*.126,-.13,-.156),.192,.101,s*44)
    segment('ThumbTip'+side,thumb,(0,0,-.192),.119,.084,-s*25)
    if s<0:decal(arm,'Impact',.64,.77,-.23,.003)
if mobile:
    exec(open("sport.py").read())
    exec(open("equipment.py").read())
    white.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.53,.575,.66,1)
    white.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.52
    b.ops.export_scene.gltf(filepath=os.path.abspath('arena/Doll.glb'),export_apply=True)
    sys.exit(0)
for clean in [False,True]:
    for o in sc.objects:o.select_set(not clean or o.name.split('.')[0] not in ['Bruises','Impact','Nosebleed'])
    b.ops.export_scene.gltf(filepath=os.path.abspath('Clean.glb' if clean else 'Doll.glb'),use_selection=True,export_apply=True)
sc.world=b.data.worlds.new('Studio')
sc.world.color=(.36,.41,.53)
def aim(o,pos,target):
    o.location=pos
    o.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
for pos,power,size in [((-4,-5,8),650,5),((4,-3,5),270,4),((2,2,7),850,3)]:
    b.ops.object.light_add(type='AREA')
    o=b.context.object
    o.data.energy=power;o.data.shape='DISK';o.data.size=size
    aim(o,pos,(0,0,3))
b.ops.mesh.primitive_plane_add(size=200)
floor=mat('Slate')
floor.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.09,.16,.245,1)
b.context.object.data.materials.append(floor)
b.ops.object.camera_add()
sc.camera=cam=b.context.object
aim(cam,(2,-13,5.25),(0,0,2.69))
cam.data.lens=67
sc.render.engine='CYCLES'
sc.cycles.use_denoising=False;sc.cycles.samples=24
sc.render.resolution_x=960;sc.render.resolution_y=1200
sc.render.resolution_percentage=100
sc.render.filepath=os.path.abspath('Preview.png')
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Doll.blend'))
b.ops.render.render(write_still=True)
