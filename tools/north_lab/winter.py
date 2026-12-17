"""NorthLab survival props. Import supplied finished prop meshes, no archive scripts."""
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parent)
exec(Path('bakery.py').read_text('utf8'))
for key,archive,texture in [('sling1','ak47-psx',None),('sling2','sks-psx',None),('utility','psx-rusted-knife','Texture.jpg'),('hatchet','axe-stylized-psxps1','AxeTexture.png')]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    folder=Path('source',key)
    folder.mkdir(exist_ok=True)
    with zipfile.ZipFile(base/(archive+'.zip')) as z:
        if texture:
            pack(z,folder)
            bpy.ops.import_scene.fbx(filepath=str(next(folder.glob("*.fbx")).resolve()),use_anim=False)
        else:
            src=folder/(key+'.glb')
            src.write_bytes(z.read(next(n for n in z.namelist() if n.endswith('.glb'))))
            bpy.ops.import_scene.gltf(filepath=str(src.resolve()))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if texture:
        mat=material(folder/texture)
        for ob in meshes:paint(ob,mat)
    bpy.context.view_layer.update()
    for obj in meshes:
        mat=obj.matrix_world.copy()
        obj.parent=None
        obj.matrix_world=mat
    bpy.ops.object.select_all(action='DESELECT')
    for obj in meshes:obj.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    if len(meshes)>1:bpy.ops.object.join()
    obj=bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    dims=obj.dimensions
    order=sorted(range(3),key=lambda a:dims[a])
    axes=[order[1],order[0],order[2]]
    rot=M([V(tuple(int(i==j) for i in range(3))) for j in axes])
    if rot.determinant()<0:rot[0]*=-1
    obj.data.transform(rot.to_4x4())
    obj.data.transform(M.Translation(-bottom([obj])))
    emit(key,[obj])

# Reuse the same geometry helpers, palettes and metre convention as the first kit.
exec(Path('kit.py').read_text('utf8').split('def finish(')[0])
index=0
def done(name):
    global index
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    if len(parts)>1:bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active
    o.name=name
    emit(name,[o])
    o.location=(index%5*2.1,index//5*1.8,0)
    parts.clear()
    index+=1
def bevel(k,p,s,b=.015):
    cube(k,p,s)
    o=parts[-1]
    m=o.modifiers.new('worn','BEVEL')
    m.width=b;m.segments=1
    bpy.context.view_layer.objects.active=o
    bpy.ops.object.modifier_apply(modifier=m.name)
def blob(k,p,s,n=9):
    q=ring(k,[(-.89,.36),(-.42,.87),(.27,1.),(.83,.68),(1.,.32)],n=n)
    q.data.transform(M.Translation(V(p))@M.Diagonal((*s,1.)))
bevel('army',(0,0,.23),(.343,.181,.455),.04)
bevel('wool',(0,.088,.213),(.31,.036,.398),.017)
bevel('army',(0,-.105,.127),(.26,.086,.192),.026)
bevel('army',(0,-.102,.33),(.276,.061,.167),.026)
bevel('dark',(0,-.122,.418),(.26,.032,.019),.006)
for side in [-1,1]:
    x=side*.093
    for z in [.103,.144,.324]:
        cube('wool',(0,-.149,z),(.252,.009,.017))
    bevel('wool',(x,-.147,.259),(.029,.017,.392),.006)
    bevel('dark',(x,-.16,.227),(.047,.022,.056),.006)
    cube('brass',(x,-.173,.228),(.03,.006,.021))
    bevel('army',(side*.175,-.009,.155),(.078,.151,.207))
    bevel('rubber',(side*.176,-.009,.241),(.085,.151,.041))
    stick('wool',(x,.09,.06),(side*.147,.21,.398),.025)
    stick('wool',(side*.147,.21,.398),(x,.015,.44),.025)
cube('linen',(0,-.142,.361),(.087,.017,.035))
cube('red',(0,-.153,.361),(.058,.007,.014))
done('ruck')
for name,k in [('fold_red','red'),('fold_blue','blue'),('fold_green','paint'),('fold_pants','iron')]:
    for j in range(3):bevel(k,(.007*j,.009*j,.015+j*.021),(.276-j*.009,.21,.036))
    if name!='fold_pants':
        ring('rubber',[(.071,.058),(.078,.051)],0,.064,10,.68)
        for side in [-1,1]:
            bevel(k,(.131*side,.017,.071),(.076,.18,.05))
            cube('linen',(.131*side,-.056,.096),(.07,.014,.004))
        cube('linen',(-.055,-.02,.079),(.044,.021,.006))
    else:
        cube('wool',(0,.076,.083),(.264,.046,.011))
        cube('edge',(0,.076,.091),(.041,.035,.01))
    done(name)
for name,k in [('sneakers','chrome'),('boots','wool'),('wraps','linen')]:
    for s in [-1,1]:
        x=.069*s
        bevel('rubber',(x,0,.016),(.119,.26,.033))
        bevel(k,(x,0,.057),(.111,.248,.08),.032)
        ring(k,[(.078,.061),(.151 if k=='wool' else .117,.057)],x,.054,8,1.16)
        for j in range(3):stick('dark' if k!='linen' else 'wool',(x-.036,-.046+.024*j,.098),(x+.036,-.046+.024*j,.098),.005)
    done(name)
for i in range(3):
    ring('chrome' if i!=1 else 'linen',[(.013*i,.045),(.013*(i+1),.044)])
ring('edge',[(.039,.016),(.041,.015)])
cube('chrome',(.057,.01,.011),(.09,.067,.012))
done('gauze')
for name,k in [('venison','red'),('roast','wool')]:
    blob(k,(0,0,.033),(.101,.066,.037))
    for j in range(3):stick('rubber' if k=='wool' else 'linen',(-.058+.041*j,-.039,.059),(-.031+.041*j,.034,.059),.005)
    done(name)
for name in ['pole','skewer','spit','supper']:
    ring('wool',[(0,.017),(.52,.024),(1.04,.017),(1.13,.015 if name=='pole' else .001)],n=7)
    if name in ['spit','supper']:
        for i in range(3):blob('red' if name=='spit' else 'wool',(0,0,.823+.088*i),(.065,.055,.043))
    done(name)
ring('wool',[(0,.107),(.43,.104)],n=9)
ring('linen',[(.43,.09),(.433,.09)],n=9)
ring('amber',[(.433,.057),(.435,.057)],n=9)
done('logpiece')
# Folding road atlas and knitted cap.
for j in range(3):
    cube('linen',(-.081+j*.082,0,.005+j*.003),(.083,.167,.01))
    cube('paint',(-.081+j*.082,-.016,.012+j*.003),(.083,.014,.004))
    cube('wool',(-.081+j*.082,.037,.012+j*.003),(.014,.103,.004))
    cube('red',(-.081+j*.082,.058,.013+j*.003),(.021,.021,.006))
done('chart')
ring('iron',[(0,.114),(.048,.12),(.095,.105),(.133,.074),(.144,.032),(.146,.008)],n=14,ratio=1.17)
ring('dark',[(-.005,.118),(.004,.122),(.046,.124),(.053,.118)],n=14,ratio=1.17)
for i in range(26):
    t=i*pi/13
    stick('iron',(.118*cos(t),.14*sin(t),.004),(.119*cos(t),.141*sin(t),.046),.004,5)
bevel('wool',(0,-.143,.023),(.048,.008,.03),.004)
cube('linen',(0,-.148,.024),(.023,.004,.004))
done('knit')
# Low stone hearth, firebox, grate, pull, and a raised iron stovetop.
bevel('iron',(0,0,.13),(1.29,.78,.26),.046)
bevel('dark',(0,.303,.65),(1.134,.11,1.04))
for j in range(6):
    for s in [-1,1]:
        bevel(['iron','wool','iron','edge'][(j+(1 if s<0 else 0))%4],(.519*s,0,.334+.146*j),(.24,.687,.143),.021)
for j in range(9):
    stick('iron',(-.407+.101*j,-.39,.675),(-.407+.101*j,.227,.675),.013)
for z in [.294,.687,1.013]:
    bevel('dark',(0,-.352,z),(.93,.068,.053))
for s in [-1,1]:
    bevel('dark',(.44*s,-.352,.664),(.067,.058,.78))
    for j in range(4):stick('brass',(.444*s,-.391,.355+.218*j),(.444*s,-.406,.355+.218*j),.018)
bevel('iron',(0,0,1.173),(1.386,.848,.152),.028)
bevel('dark',(0,-.415,1.17),(1.25,.039,.087))
for s in [-1,1]:
    ring('dark',[(1.246,.214),(1.261,.212)],s*.307,-.072,12)
    ring('iron',[(1.262,.168),(1.264,.166)],s*.307,-.072,12)
    stick('brass',(.494*s,-.431,1.171),(.494*s,-.469,1.171),.037)
for x in [-.255,.255]:stick('chrome',(x,-.432,1.17),(x,-.51,1.17),.018)
stick('chrome',(-.255,-.51,1.17),(.255,-.51,1.17),.019)
done('hearth')
# Small winter hare.
blob('edge',(0,.034,.191),(.132,.209,.143))
blob('chrome',(0,-.142,.303),(.101,.1,.094))
blob('linen',(0,.229,.207),(.064,.056,.06))
for s in [-1,1]:
    blob('edge',(.048*s,-.111,.44),(.033,.028,.129))
    blob('wool',(.048*s,-.137,.453),(.016,.008,.088))
    blob('dark',(.061*s,-.219,.323),(.019,.016,.018))
    blob('edge',(.104*s,.057,.107),(.065,.116,.09))
    for y in [-.14,.044]:blob('chrome',(.085*s,y,.047),(.04,.081,.049))
blob('rubber',(0,-.241,.292),(.013,.014,.012))
done('hare')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(Path('source/SurvivalKit.blend').resolve()),compress=True)
