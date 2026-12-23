"""Blender -b --factory-startup -P bake_watchcap.py -- path/to/north_lab/art

Author the cuff, crown, pixel knit atlas, and a transparent item thumbnail.
Godot +Z is the face. The exported mesh is centered on the skull in plan.
"""
import bpy
import math
import numpy as np
import sys
from mathutils import Vector
from pathlib import Path

dest = Path(sys.argv[sys.argv.index('--')+1]).resolve()
if not dest.is_dir():
    raise ValueError(dest)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
# Knitted ribs run vertically over the turnover. The crown's finer stitches
# pull together at four reductions in the last two rows of geometry.
w, h = 128, 64
y, x = np.indices((h, w))
seed = np.random.default_rng(731)
stitch = np.where((x+y//2)%2, 2, -2)
relief = np.array([0, 6, 3, -10])[x%4]
shade = (np.where(y < 28, relief + 5, relief * .48)
         + stitch + seed.integers(-4, 5, size=(h, w))
         + np.array([-2, 2, 0, 4, -2, 1, 0, 2])[x//16])
shade += np.interp(y, [0, 6, 8, 11, 22, 25, 27, 28, 31, 36, 54, 63],
                   [-34, -22, -10, 1, 0, 6, -11, -21, -7, 2, 6, -5])
shade += np.where((y > 31) & ((x+np.rint(1.1*np.sin(y*.35)))%32 == 4), -10, 0)
rgb = np.clip(np.array([62, 70, 70]) + shade[...,None], 0, 255)
# Worn undyed canvas tab, short runs of ochre thread, two dark chevrons.
rgb[10:23, 67:77] = [36, 37, 35]
rgb[11:22, 68:76] = [164, 128, 88]
rgb[12:22:2, [68,75]] = [212, 172, 119]
rgb[11, 69:75] = [94, 74, 58]
for row in (14, 17):
    for col in range(6):
        rgb[row + min(col, 5-col), 69+col] = [62, 54, 44]
rgba = np.ones((h,w,4), np.float32)
rgba[..., :3] = rgb / 255.
atlas = bpy.data.images.new("Watchcap_Ribs", width=w, height=h, alpha=False)
atlas.pixels.foreach_set(rgba.ravel())
atlas.pack()
mat = bpy.data.materials.new("Watchcap_Graphite")
mat.use_nodes = True
nodes = mat.node_tree.nodes
tex = nodes.new("ShaderNodeTexImage")
tex.interpolation = 'Closest'
tex.image = atlas
bs = nodes.get("Principled BSDF")
bs.inputs["Roughness"].default_value = .97
mat.node_tree.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
# Elliptical rings in millimetres. The front rim arches over the eyebrows.
# x-radius, depth, rear height, front rise, UV row, rearward seam drift
profile = [( 77,  93,   6, 22,  1, 0),
           ( 93, 117,   0, 22,  5, 0),
           (103, 127,   3, 22,  8, 0),
           (106, 130,  13, 22, 11, 0),
           (104, 128,  49, 20, 24, 0),
           (100, 123,  55, 19, 26, 0),
           ( 95, 116,  55, 19, 28, 0),
           ( 94, 115,  67, 16, 32, 1),
           ( 88, 106,  91, 12, 40, 4),
           ( 74,  87, 116,  7, 49, 9),
           ( 52,  62, 135,  3, 56, 14),
           ( 29,  34, 145,  1, 60, 18),
           ( 11,  12, 149,  0, 62, 21)]
N = 16
verts, faces, coords = [], [], []
for j,(rx,ry,z,rise,_,drift) in enumerate(profile):
    for i in range(N):
        a = (i - N/2 - .5) * 2*math.pi/N
        seam = (0.08 if i%4==1 else 0.) * max(0.,min(1.,(z-60)/72))
        wave = math.sin(a*3 + .018*z) * 1.5 if j>=7 else 0
        verts.append((.001*rx*math.sin(a)*(1-seam),
                      .001*(drift-ry*math.cos(a)*(1-seam)),
                      .001*(z+rise*(1+math.cos(a))*.5 + wave)))
for j in range(len(profile)-1):
    for i in range(N):
        l, r = j*N+i, j*N+(i+1)%N
        faces.append((l,r,r+N,l+N))
        u, u2 = (i-.5)/N, (i+.5)/N
        v, v2 = profile[j][4]/h, profile[j+1][4]/h
        coords.append(((u,v),(u2,v),(u2,v2),(u,v2)))
faces.extend([tuple(reversed(range(N))), tuple(range(len(verts)-N,len(verts)))])
coords.extend([[(.03,.02)]*N, [(.25,.98)]*N])
mesh = bpy.data.meshes.new('Watchcap')
mesh.from_pydata(verts, [], faces)
mesh.update()
uv = mesh.uv_layers.new(name='Knit')
for f, mapping in zip(mesh.polygons, coords):
    for li, point in zip(f.loop_indices, mapping):
        uv.data[li].uv = point
obj = bpy.data.objects.new('Watchcap', mesh)
scene.collection.objects.link(obj)
mesh.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=str(dest/'watchcap.glb'), export_format='GLB',
                          export_animations=False, export_yup=True, export_materials="EXPORT")
print("watchcap", tuple(round(v, 5) for v in obj.dimensions), "m")
target = Vector((0, 0, .075))
def place(name, data, pos):
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.location = pos
    ob.rotation_euler = (target-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    return ob

scene.camera = place("Icon", bpy.data.cameras.new("Icon"), (-.39,-.82,.41))
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = .32
for pos, energy in [((.55,-.56,.8),24.), ((-.68,-.45,.23),9.), ((-.15,.62,.57),28.)]:
    light = bpy.data.lights.new("Softbox", 'AREA')
    light.energy, light.size = energy, .55
    place("Softbox", light, pos)
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = False
scene.render.resolution_x = scene.render.resolution_y = 128
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.filepath = str(dest/"thumb_watchcap.png")
bpy.ops.render.render(write_still=True)
