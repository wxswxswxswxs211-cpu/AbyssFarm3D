from pathlib import Path as P
import os,bpy,json,math,sys,traceback
from mathutils import Vector as V, Matrix as M
import numpy as np
os.chdir(P(__file__).resolve().parent)
src=P(sys.argv[sys.argv.index("--")+1]).resolve()
only=set(sys.argv[sys.argv.index("--")+2:])
import struct,bmesh
def without_animation(src):
    raw=src.read_bytes()
    size=struct.unpack_from("<I",raw,12)[0]
    data=json.loads(raw[20:20+size])
    data.pop("animations",None)
    js=json.dumps(data,separators=(',',':')).encode()
    js+=b" "*(-len(js)%4)
    output=raw[:8]+struct.pack("<II",len(raw)-size+len(js),len(js))+raw[16:20]+js+raw[20+size:]
    P("rig.glb").write_bytes(output)
without_animation(src/'ilya.glb')
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def model(path):
    p=str(path.resolve())
    ext=path.suffix.lower()
    if ext=='.fbx':bpy.ops.import_scene.fbx(filepath=p,use_image_search=False,use_anim=True)
    elif ext=='.blend':
        with bpy.data.libraries.load(p,link=False) as (s,t):t.objects=s.objects
        for ob in t.objects:
            if ob and ob.type in ['MESH','ARMATURE']:bpy.context.collection.objects.link(ob)
    elif ext=='.obj':bpy.ops.wm.obj_import(filepath=p)
    else:bpy.ops.import_scene.gltf(filepath=p)
    bpy.context.view_layer.update()
def files(i):
    return [x for x in sorted(P(str(i)).iterdir()) if x.suffix.lower() in ['.fbx','.blend','.obj','.glb'] and not x.name.startswith(('alt_','Characters_')) and (i!=1 or 'RIGGED' in x.stem) and (i!=14 or x.suffix.lower()=='.fbx')]
def meshes():
    return [o for o in bpy.context.scene.objects if o.type=="MESH" and len(o.data.vertices)]
def bb(objs):
    a=np.array([list(o.matrix_world@V(pt)) for o in objs for pt in o.bound_box])
    return a.min(axis=0),a.max(axis=0)
def prepare(i,ms):
    keep=[o for o in ms if not o.name.startswith(('Icosphere','Claymore','pCube1','M-CAP','M-SHEMAGH','Platform','UV'))]
    ang={12:-90,6:-90,14:90,4:180,9:180,10:52,11:228}.get(i,0)
    for o in keep:
        mat=M.Rotation(math.radians(ang),4,'Z')@o.matrix_world
        o.parent=None
        o.modifiers.clear()
        o.animation_data_clear()
        o.data=o.data.copy()
        o.data.transform(mat)
        o.matrix_world=M.Identity(4)
    bpy.context.view_layer.update()
    return keep
def points(ms):return np.array([(q.co.x,q.co.y,q.co.z) for m in ms for q in m.data.vertices])

def fit_materials(i,path,ms):
    for mat in {s.material for o in ms for s in o.material_slots if s.material}:
        if i in (9,11):continue
        stem={0:'redneck_tex',1:mat.name,2:'Ghost_Face.tga',3:'man_t256',4:'Character_Female_01',5:'secretary_tex',6:'Chicken1.TGA',7:'trooper',8:'Skin.001 Color' if 'Head' in mat.name else 'PSX_Body_Color',10:mat.name,12:path.stem,13:'Knight_Texture',14:'cow',15:('Machete' if mat.name.startswith('Machete') else mat.name)}.get(i)
        tex=next((p for p in path.parent.iterdir() if p.stem.lower()==stem.lower() and p.suffix.lower() in ('.png','.jpg','.jpeg')),None)
        if not tex:raise ValueError((i,stem))
        image=bpy.data.images.load(str(tex.resolve()))
        if max(image.size)>768:image.scale(512,512)
        mat.use_nodes=True
        nodes=mat.node_tree.nodes;nodes.clear()
        out=nodes.new("ShaderNodeOutputMaterial");bs=nodes.new("ShaderNodeBsdfPrincipled")
        sam=nodes.new("ShaderNodeTexImage");sam.image=image;sam.interpolation="Closest"
        mat.node_tree.links.new(sam.outputs[0],bs.inputs[0]);mat.node_tree.links.new(bs.outputs[0],out.inputs[0])
        bs.inputs["Roughness"].default_value=.93
        mat.use_backface_culling=False
def emit(key,ms):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in ms:ob.select_set(True)
    bpy.context.view_layer.objects.active=ms[0]
    bpy.ops.export_scene.gltf(filepath=str(src/(key+".glb")),export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_image_format="AUTO",export_def_bones=False,export_rest_position_armature=True,export_materials="EXPORT",export_vertex_color="NONE")
    print('WROTE',key,flush=True)
def norm(ms,h):
    pts=points(ms);a,b=pts.min(axis=0),pts.max(axis=0)
    c=V((*((a[:2]+b[:2])*.5),a[2]))
    for o in ms:o.data.transform(M.Scale(h/(b[2]-a[2]),4)@M.Translation(-c))
def one(i,j,path):
    key="cast_%02d_%02d"%(i,j)
    clear();model(path)
    ms=prepare(i,meshes())
    fit_materials(i,path,ms)
    if i==9:
        # This pack supplies UV calibration grids only. Keep its segmented mesh as a work suit.
        for obj in ms:
            label=obj.name.lower()
            color=(.063,.088,.095) if any(k in label for k in ['foot','hand','neck','base','calf']) else (.36,.159,.062) if 'arm' in label or 'chest' in label else (.124,.17,.18)
            mat=bpy.data.materials.new(name="Rescue_"+obj.name)
            mat.diffuse_color=(*color,1)
            obj.data.materials.clear();obj.data.materials.append(mat)
            if label=='head':
                face=bpy.data.materials.new(name="Visor")
                face.diffuse_color=(.032,.042,.046,1);obj.data.materials.append(face)
                for f in obj.data.polygons:
                    if f.center.y< -4.85 and 2.53<f.center.z<3.07:f.material_index=1
    if i==15:
        for o in ms:
            norm([o],1.68)
            emit("tool_"+o.name.lower().replace(" ","_"),[o])
        return
    if i==14:
        for o in ms:
            if len(o.data.vertices)>5500:
                mod=o.modifiers.new("LOD","DECIMATE");mod.ratio=.026
                bpy.context.view_layer.objects.active=o
                bpy.ops.object.modifier_apply(modifier=mod.name)
    if i in [6,14]:
        norm(ms,1.14 if i==14 else 1.23)
        emit(key,ms);return
    if i==10:
        for o in ms:
            bm=bmesh.new();bm.from_mesh(o.data)
            bmesh.ops.delete(bm,geom=[p for p in bm.faces if o.material_slots[p.material_index].name=='Axe'],context='FACES')
            bmesh.ops.delete(bm,geom=[p for p in bm.verts if not len(p.link_faces)],context='VERTS')
            bm.to_mesh(o.data);bm.free()
    norm(ms,1.8)
    model(P("rig.glb"))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE' and o.data.bones.get('spine_03'))
    rig.data.pose_position='REST'
    # map from each source's shoulder, elbow, wrist and fingertips onto the arm chain.
    path2={
    0:[(.199,1.45),(.246,1.19),(.276,.94),(.30,.76)],
    1:[(.197,1.46),(.37,1.27),(.47,1.08),(.541,.94)],
    2:[(.2,1.43),(.259,1.14),(.255,1.02),(.309,1.)],
    3:[(.198,1.46),(.274,1.20),(.31,.94),(.33,.76)],
    4:[(.168,1.51),(.239,1.26),(.27,1.04),(.28,.86)],
    5:[(.174,1.45),(.331,1.18),(.44,.975),(.493,.829)],
    7:[(.2,1.47),(.431,1.32),(.60,1.10),(.724,.967)],
    8:[(.173,1.434),(.436,1.382),(.627,1.36),(.78,1.345)],
    9:[(.168,1.466),(.309,1.272),(.419,1.074),(.555,.955)],
    10:[(.22,1.425),(.5,1.425),(.735,1.426),(.91,1.425)],
    11:[(.171,1.45),(.236,1.20),(.236,1.015),(.25,.89)],
    12:[(.197,1.45),(.365,1.22),(.456,1.025),(.51,.84)],
    13:[(.22,1.41),(.409,1.235),(.617,1.076),(.773,.93)]
    }[i]
    target=[(.21,1.425),(.377,1.257),(.54,1.119),(.648,1.018)]
    pts=points(ms)
    mid=np.median(pts[(pts[:,2]>.94)&(pts[:,2]<1.42)&(np.abs(pts[:,0])<.16)],axis=0)
    dx,dy=mid[0],mid[1]
    if not np.isfinite(dx+dy):dx=dy=0.
    if abs(dx)>.06:dx=0.
    for o in ms:
        chain={v.index:v.name.lower() for v in o.vertex_groups}
        mapping=[]
        for v in o.data.vertices:
            x,y,z=v.co
            side=1 if x-dx>0 else -1
            suf='_l' if side>0 else '_r'
            a=abs(x-dx)
            name=chain[max(v.groups,key=lambda q:q.weight).group] if v.groups else ''
            arm=any(w in name for w in ['arm','hand','palm','thumb','finger','middle','index','pinky','ring','fore','wrist']) and 'shoulder' not in name
            if not name or i in [1,2,7,9,11,12]:
                edge=.192 if i not in [4,9,12,11,2] else .16
                arm=a>edge and z>.767 and z<1.53 and (a>.22 or z>1.12 or i==2)
            x-=dx;y+=.073-dy
            if arm:
                best=100.
                for k in range(3):
                    p=V(path2[k]);u=V(path2[k+1])-p
                    t=max(0.,min(1.,(V((a,z))-p).dot(u)/u.length_squared))
                    rel=V((a,z))-p-u*t
                    if rel.length<best:
                        best=rel.length
                        d=k+t
                        other=V(target[k+1])-V(target[k])
                        theta=math.atan2(other.y,other.x)-math.atan2(u.y,u.x)
                        c=math.cos(theta);s=math.sin(theta)
                        result=V(target[k])+t*other+V((rel.x*c-rel.y*s,rel.x*s+rel.y*c))
                x=side*result.x;z=result.y
                y+=.038-.09*max(0.,min(1.,d-1.))
                weights=transition(d,[.13,1.,2.],['clavicle'+suf,'upperarm'+suf,'lowerarm'+suf,'hand'+suf],.16)
            elif z<.97:
                weights=transition(z,[.143,.51,.882],['foot'+suf,'calf'+suf,'thigh'+suf,'pelvis'],.058)
                x+=side*(.153-(.142 if i in [0,1,7,10,13] else .107))*min(1.,max(0.,(.899-z)*2.4))
            else:
                weights=transition(z,[1.056,1.219,1.365,1.494,1.524],['pelvis','spine_01','spine_02','spine_03','neck_01','head'],.028)
            v.co=(x,y,z);mapping.append(weights)
        o.vertex_groups.clear()
        if o.data.shape_keys:o.shape_key_clear()
        o.shape_key_add(name="Basis")
        for keyname in ("Jaw","Brow","Nose","Chest"):
            blend=o.shape_key_add(name=keyname)
            blend.slider_min=-1.
            def band(v,a,b):
                return max(0.,1.-abs(v-a)/b)
            for vertex in blend.data:
                x,y,z=vertex.co
                front=max(0.,min(1.,(.11-y)*11.))
                if keyname=="Jaw":vertex.co.x+=.20*x*band(z,1.58,.093)*front
                if keyname=="Brow":vertex.co.z+=.025*front*band(z,1.675,.082)*band(x,0,.211)
                if keyname=="Nose":vertex.co.y-=.029*front*band(z,1.636,.075)*band(x,0,.115)
                if keyname=="Chest":
                    amount=band(z,1.322,.238)*band(x,0,.314)
                    vertex.co.y-=.067*front*amount
                    vertex.co.x+=x*.126*amount

        groups={}
        for k,weights in enumerate(mapping):
            for n,w in weights:
                if w<.001:continue
                if n not in groups:groups[n]=o.vertex_groups.new(name=n)
                groups[n].add([k],w,'REPLACE')
        o.parent=rig;o.matrix_parent_inverse=rig.matrix_world.inverted()
        o.modifiers.new("Deform","ARMATURE").object=rig
    bpy.context.view_layer.update()
    emit(key,ms+[rig])
def transition(t,thresholds,names,w):
    for j,q in enumerate(thresholds):
        if t<q-w:return [(names[j],1)]
        if t<q+w:
            a=.5+.5*(t-q)/w
            return [(names[j],1-a),(names[j+1],a)]
    return [(names[-1],1)]
failed=[]
for i in range(16):
    if only and str(i) not in only:continue
    for j,path in enumerate(files(i)):
        try:one(i,j,path)
        except Exception as e:
            traceback.print_exc();failed.append((i,j,str(e)))
            break
print("FAILURES",failed)
if failed:raise RuntimeError("see above")
