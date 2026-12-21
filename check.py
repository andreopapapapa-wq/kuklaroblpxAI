import json,struct
for name in ['Clean','Doll']:
    data=open(name+'.glb','rb').read()
    assert data[:4]==b'glTF' and len(data)==struct.unpack_from('<I',data,8)[0]
    g=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    print(name,len(g['nodes']),sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives']),[m['name'] for m in g['materials']])
    assert len(g['images'])==(1 if name=='Clean' else 4)
