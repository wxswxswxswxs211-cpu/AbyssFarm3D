from pathlib import Path
import zipfile,io,sys,os,bpy,bmesh,json,math
from mathutils import Vector as V,Matrix as M, Quaternion as Q
from math import sqrt,pi,cos,sin,radians as rad
os.chdir(Path(__file__).resolve().parent)
base=Path('F:/Chrome下载')
files=dict(man='psx-style-male-character-rigged-for-ue5',home='psxprop-ps1psx-house',tin='canned-food-psx',road='road-section',car='psx-sedan-car-jonniemadeit',fridge='vending-fridge-pack-lowpoly',dog='french-bulldog-psx',tree='low-poly-vegetation-for-games',barrier='psx-style-jersey-barrier')
def pack(a,folder,depth=0):
    for f in a.infolist():
        if f.is_dir():continue
        assert 0<f.file_size<60000000
        name=Path(f.filename).name
        if name.lower().endswith('.zip') and not depth:
            with zipfile.ZipFile(io.BytesIO(a.read(f))) as z:pack(z,folder,1)
        elif Path(name).suffix.lower() in ('.png','.jpeg','.jpg','.fbx','.blend'):
            assert ':' not in name
            (folder/name).write_bytes(a.read(f))
def read(k):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    folder=Path('source',k).resolve(); folder.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(base/(files[k]+'.zip')) as a:pack(a,folder)
    if k=='barrier':
        with bpy.data.libraries.load(str(next(folder.glob('*.blend'))),link=False) as (src,out):out.objects=src.objects
        for ob in out.objects:
            if ob and ob.type=='MESH':bpy.context.collection.objects.link(ob)
    else:bpy.ops.import_scene.fbx(filepath=str(next(folder.glob('*.fbx'))),use_image_search=False,use_anim=False)
    bpy.context.view_layer.update()
    return [o for o in bpy.context.scene.objects if o.type=='MESH']
def rnd(v):return tuple(round(x,3) for x in v)
def bounds(o):
    pts=[o.matrix_world@V(q) for q in o.bound_box]
    return [V(fn(p[i] for p in pts) for i in range(3)) for fn in (min,max)]
if 'inspect' in sys.argv:
    for key in files:
        objs=read(key)
        print('ASSET',key,len(objs),[i.name for i in bpy.data.images if i.type=='IMAGE'][:14])
        for o in objs[:17]:print('ME',o.name,*map(rnd,bounds(o)),[m.name if m else None for m in o.data.materials][:9])
        if key=='man':
            rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
            print('RIG',rig.matrix_world)
            for b in rig.data.bones:
                if any(k in b.name.lower() for k in ['finger','thumb','index','ring','middle','pinky']):continue
                print('BN',b.name,rnd(rig.matrix_world@b.head_local),rnd(rig.matrix_world@b.tail_local))
