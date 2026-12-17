"""Import selected user assets to the offline review project. Blender 5.3, no external downloads."""
from pathlib import Path
import os,sys,shutil
os.chdir(Path(__file__).resolve().parent)
exec(Path("parse.py").read_text('utf8'))
def material(im,cut=False):
    m=bpy.data.materials.new(im.stem);m.use_nodes=True
    n=m.node_tree.nodes;bs=n.get('Principled BSDF')
    tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(im.resolve()),check_existing=True)
    if not tex.image.packed_file:tex.image.pack()
    tex.interpolation='Closest';tex.location=(-410,210)
    m.node_tree.links.new(tex.outputs[0],bs.inputs[0])
    bs.inputs['Roughness'].default_value=.94
    if cut:m.node_tree.links.new(tex.outputs[1],bs.inputs['Alpha'])
    return m
def paint(o,m):
    o.data.materials.clear();o.data.materials.append(m)
    for f in o.data.polygons:f.material_index=0
def emit(name,objs,anim=False):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:ob.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.export_scene.gltf(filepath=str(Path('art',name+'.glb').resolve()),use_selection=True,export_format='GLB',export_yup=True,export_animations=anim,export_animation_mode='ACTIONS',export_force_sampling=True,export_image_format='AUTO',export_materials='EXPORT',export_def_bones=False)
    print('PACKED',name)
def bottom(objs):
    b=[bounds(o) for o in objs]
    low,high=[V(f(row[j][i] for row in b) for i in range(3)) for j,f in enumerate((min,max))]
    return V(((low.x+high.x)/2,(low.y+high.y)/2,low.z))
def pivot(o):
    world=o.matrix_world.copy()
    o.parent=None
    o.data.transform(M.Translation(-bottom([o]))@world)
    o.matrix_world=M.Identity(4);bpy.context.view_layer.update()
def office():
    with zipfile.ZipFile(base/'OFFICE.zip') as z:
        for name in ['couch_green','armchair_red','book_case','books','desk1_weathered','conference_chair','desk_phone','computer_monitor','computer_keyboard','file_cabinet_large_open','paper_stack','mug','wall_clock','circular_desklamp','water_cooler','TV']:
            item=next(i for i in z.namelist() if i.endswith('/'+name+'.glb'))
            Path('art/'+name+'.glb').write_bytes(z.read(item))
    for archive,first,kind in [('40 Free PSX Footsteps',None,'step'),('Free PSX Wind Ambience','Wind 1.wav','wind'),('PSX Ambient Pack','Distant.wav','score')]:
        with zipfile.ZipFile(base/(archive+'.zip')) as a:
            for f in a.infolist():
                name=Path(f.filename).name
                if first and name==first:Path('art',kind+'.wav').write_bytes(a.read(f))
                if name=='license.txt':Path('art',kind+'_license.txt').write_bytes(a.read(f))
                if kind=='step' and name.endswith('.ogg'):
                    path,idx=name[:-4].split()[-2:];Path('art',path+idx+'.ogg').write_bytes(a.read(f))
    with zipfile.ZipFile(base/'Street Furniture.zip') as a:
        for key in ['GarbageBag','TrashCan','Box','Barrel','Bottles','Conditioner','GasMask','Flashlight']:
            d=Path('source',key);d.mkdir(exist_ok=True)
            for n in a.namelist():
                if n.startswith(key+'/') and n.lower().endswith(('.fbx','.png')):(d/Path(n).name).write_bytes(a.read(n))
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bpy.ops.import_scene.fbx(filepath=str(next(d.glob('*.fbx')).resolve()),use_image_search=False)
            obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
            m=material(next(d.glob('*.png')))
            for o in obs:paint(o,m)
            emit(key,obs)
    for tile in ['snow','steel','concrete','wood','cloth','plaster','tile','brick']:
        shutil.copyfile('../BlenderPSX/tiles/'+tile+'.png','art/'+tile+'.png')
def world():
    office()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(base/'Industrial_exterior_v2.glb'))
    for obj in list(bpy.context.scene.objects):
        if obj.type=='MESH' and obj.data.name in ['Building_1','Building_2','Building_5','Building_11','Cooling_tower','Pipes_arch','Barrel_1','Bags_1','Ventilation_2','Cargo_1_close','Box_wood','Palet_stack','Metal_cabinet_1','Liquid_reservoir_1']:
            emit(obj.data.name,[obj])
    for k,t in [('car','cartexture.png'),('barrier','20-Jersey-Barrier-1-1.jpeg'),('tin','Canned Food.png'),('road','Road_Diff.png'),('fridge','FoodBev_Atlas.jpeg')]:
        obs=read(k);m=material(Path('source',k,t))
        for o in obs:paint(o,m)
        if k in ['tin','fridge']:
            for j,o in enumerate(obs):
                pivot(o);emit(k+str(j),[o])
        else:emit(k,obs)
    trees=read('tree')
    for o in trees:
        if o.name not in ['3','4','5','7','10','12']:continue
        for s in o.material_slots:
            stem=s.material.name.split('.')[0]
            img=next(Path('source/tree').glob(stem[:26]+'*'))
            s.material=material(img,not stem.startswith('bark'))
        emit('tree'+o.name,[o])
def house():
    obs=read('home')
    wall=material(Path('source/home/lowHouseB.png'));bars=material(Path('source/home/lowHouse01.png'),True)
    for o in obs:
        paint(o,bars if o.data.materials[0].name=='lowPHouse01' else wall)
        if o.name=='lowPHouse01':
            bm=bmesh.new();bm.from_mesh(o.data)
            remove=[]
            for f in bm.faces:
                pts=[o.matrix_world@v.co for v in f.verts]
                # Replace the original painted shutter by real jambs and a hinged panel.
                if any(abs(v.x)<3.8 and abs(v.y)<3.8 and v.z<2.4 for v in pts):
                    remove.append(f);continue
                if all(v.y<-3.94 for v in pts) and max(v.z for v in pts)<2.61 and min(v.x for v in pts)>-.01:remove.append(f)
            bmesh.ops.delete(bm,geom=remove,context='FACES')
            bm.to_mesh(o.data);bm.free();o.data.update()
    def plank(name,x0,x1,z0,z1,y,depth,uv):
        me=bpy.data.meshes.new(name)
        vs=[(x,yy,z) for yy in [y-depth,y] for x,z in [(x0,z0),(x1,z0),(x1,z1),(x0,z1)]]
        me.from_pydata(vs,[],[(0,1,2,3),(5,4,7,6),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)])
        me.materials.append(wall);o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
        u=me.uv_layers.new()
        for i,loop in enumerate(u.data):
            l,r,b,t=uv if i<8 else (.066,.227,.75,.77)
            loop.uv=((l,b),(r,b),(r,t),(l,t))[i%4]
        return o
    for i,row in enumerate([(0,1.355,0,2.603),(2.735,4.125,0,2.603),(1.355,2.735,2.264,2.603)]):
        obs.append(plank('Facade'+str(i),*row,-3.882,.131,(.02,.302,.003,.325) if i<2 else (.18,.401,.185,.225)))
    emit('home',obs)
    door=plank('Hinge',0,1.37,0,2.257,.043,.086,(.809,.994,.449,.677))
    emit('leaf',[door]);door.location=(1.36,-3.996,0)
    bpy.data.orphans_purge(do_recursive=True);bpy.ops.wm.save_as_mainfile(filepath=str(Path('source/Store.blend').resolve()),compress=True)
if 'kit' in sys.argv:exec(Path('kit.py').read_text('utf8'))
if 'world' in sys.argv:world();house()
if 'house' in sys.argv:house()
if 'actor' in sys.argv:exec(Path('move.py').read_text('utf8'))
