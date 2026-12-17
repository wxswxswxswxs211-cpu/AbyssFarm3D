from pathlib import Path as P
import os,bpy,json,math,sys,traceback
from mathutils import Vector as V, Matrix as M
import numpy as np
os.chdir(P(__file__).resolve().parent)
src=P("../tools/north_lab/art").resolve()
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
import shutil
shutil.copyfile(files(16)[0],src/'ref_romero.glb')
clear()
model(files(17)[0])
for m in bpy.data.materials:
    file=next(p for p in P('17').iterdir() if p.stem.replace('.','_')==m.name)
    img=bpy.data.images.load(str(file.resolve()))
    if max(img.size)>1024:img.scale(1024,1024)
    n=m.node_tree.nodes;n.clear()
    out=n.new('ShaderNodeOutputMaterial');bs=n.new('ShaderNodeBsdfPrincipled')
    tex=n.new('ShaderNodeTexImage');tex.image=img
    m.node_tree.links.new(tex.outputs[0],bs.inputs[0]);m.node_tree.links.new(bs.outputs[0],out.inputs[0])
for obj in bpy.context.scene.objects:
    if obj.type not in ['ARMATURE','MESH']:continue
    print(obj.name, obj.parent.name if obj.parent else '-',[s.material.name for s in obj.material_slots])
print(bpy.context.scene.render.fps)
bpy.ops.export_scene.gltf(filepath=str(src/'ref_m4.glb'),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_range=False,export_yup=True,export_image_format='AUTO',export_def_bones=False)