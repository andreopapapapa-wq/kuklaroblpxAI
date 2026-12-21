# Blender helper executed from build.py in mobile mode. Bake equipment into
# a single vertex-coloured mesh per rigid part, retaining the original pivots.
from mathutils import Vector
C={"ivory":"e6dfcd","rubber":"202634","seam":"394054","amber":"fa5b1d","brass":"ffae46","lens":"0b1422","ice":"68ffff","white":"f8ffff","slate":"546279"}
def linear(c):return tuple((int(C[c][j:j+2],16)/255)**2.2 for j in (0,2,4))+(1,)
def bevel(pos,size,r,c,angle=(0,0,0)):
    b.ops.mesh.primitive_cube_add(size=1,location=pos)
    q=b.context.object
    for v in q.data.vertices:
        for i in range(3):v.co[i]*=size[i]
    q.rotation_euler=angle
    mod=q.modifiers.new('Round','BEVEL')
    mod.width=r
    mod.segments=2 if r>.018 else 1
    return q,c
def drum(pos,r,h,c,ax=0):
    b.ops.mesh.primitive_cylinder_add(vertices=16,radius=r,depth=h,location=pos)
    q=b.context.object
    if ax:q.rotation_euler[ax-1]=pi/2
    for p in q.data.polygons:p.use_smooth=len(p.vertices)==4
    return q,c
def finish(o,c,gear,scale=(1,1,1)):
    b.context.view_layer.update()
    deps=b.context.evaluated_depsgraph_get()
    verts=[];faces=[];colors=[];smooth=[]
    for q,tone in [(o,c)]+gear:
        m=q.evaluated_get(deps).data
        start=len(verts)
        for v in m.vertices:
            p=v.co
            verts.append(tuple(p[j]*scale[j] for j in range(3)) if q==o else tuple(q.matrix_world@p))
            colors.append(linear(tone))
        for poly in m.polygons:
            faces.append(tuple(start+i for i in poly.vertices))
            smooth.append(poly.use_smooth)
    o.modifiers.clear()
    d=b.data.meshes.new(o.name+' Suit')
    d.from_pydata(verts,[],faces)
    for p,val in zip(d.polygons,smooth): p.use_smooth=val
    layer=d.color_attributes.new(name='Color',type='BYTE_COLOR',domain='POINT')
    for cell,color in zip(layer.data,colors):cell.color=color
    d.materials.append(suit)
    o.data=d
    for q,_ in gear:b.data.objects.remove(q,do_unlink=True)
suit=mat('Enamel')
nodes=suit.node_tree.nodes
nodes.get('Principled BSDF').inputs['Roughness'].default_value=.44
attr=nodes.new('ShaderNodeVertexColor')
attr.layer_name="Color"
suit.node_tree.links.new(attr.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
B=bevel
D=drum
b.data.objects.remove(b.data.objects['Expression'],do_unlink=True)
gear=[B((0,-.427,.772),(1.2,.37,.53),.18,'rubber'),
      B((0,-.465,.775),(1.14,.36,.45),.17,'lens'),
      B((0,-.548,.294),(.47,.062,.105),.03,'seam'),
      B((0,0,1.31),(.16,.68,.064),.031,'amber')]
for s in [-1,1]:
    gear.extend([B((.218*s,-.65,.78),(.104,.025,.19),.012,'ice'),
                 D((s*.596,0,.72),.224,.102,'rubber',2),
                 D((s*.656,0,.72),.157,.034,'amber',2),
                 D((s*.68,0,.72),.083,.022,'seam',2),
                 B((s*.366,-.536,.409),(.122,.032,.039),.01,'amber')])
finish(head,'ivory',gear)
gear=[B((0,0,1.13),(1.89,1.019,.817),.294,'ivory'),
      B((0,.365,1.083),(1.23,.38,.79),.147,'seam'),
      B((0,.565,1.15),(.16,.04,.48),.02,'amber'),
      B((0,-.47,.74),(.79,.12,.099),.039,'amber'),
      D((0,-.526,1.119),.274,.053,'rubber',1),
      D((0,-.56,1.119),.209,.033,'amber',1),
      D((0,-.58,1.119),.142,.022,'lens',1),
      D((0,-.60,1.119),.07,.028,'brass',1)]
for z in [.13,.34,.55]:gear.append(B((0,0,z),(1.308,.819,.18),.088,'seam'))
finish(body,'rubber',gear,(.88,.89,1))
finish(hips,'rubber',[B((0,-.4,-.14),(.48,.1,.208),.04,'slate'),B((0,-.456,-.14),(.26,.018,.065),.005,'brass')])
for s,side in [(-1,'.R'),(1,'.L')]:
    def part(n):return b.data.objects[n+side]
    finish(part("UpperArm"),'rubber',[B((0,0,-.036),(.633,.655,.59),.205,'amber'),D((0,0,-.321),.277,.112,'ivory')],(.88,.88,1))
    finish(part("Forearm"),'rubber',[B((0,0,-.27),(.51,.542,.43),.126,'ivory'),D((0,0,-.483),.245,.08,'amber')],(.87,.87,1))
    finish(part('Thigh'),'rubber',[B((0,0,-.397),(.68,.704,.631),.173,'ivory'),B((s*.333,0,-.41),(.041,.19,.41),.018,'amber')],(.86,.86,1))
    finish(part('Shin'),'rubber',[B((0,0,-.466),(.63,.673,.615),.17,'ivory'),B((0,-.251,-.018),(.475,.23,.414),.113,'seam'),B((0,-.373,-.018),(.28,.023,.056),.01,'amber')],(.88,.88,1))
    finish(part('Foot'),'rubber',[B((0,0,-.222),(.755,1.059,.16),.075,'amber'),B((0,-.281,-.042),(.71,.527,.29),.142,'seam')])
    for q in list(sc.objects):
        if q.name.endswith(side) and q.name.startswith(('Finger','Thumb','Tip','Palm')):finish(q,'rubber',[])
