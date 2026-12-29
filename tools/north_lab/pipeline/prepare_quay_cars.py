"""Blender 5, run with --background --factory-startup --disable-autoexec
--python-exit-code 1 --python prepare_quay_cars.py -- INPUT_ZIPS REVIEW_ART
Only the player-supplied archives are used. Never write back to their contents.
"""
import io
import sys
from collections import defaultdict
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

import bpy
from mathutils import Matrix, Vector

MODELS = {
    'estate': ('psx-sedan-car-jonniemadeit', 'car.fbx'),
    'renault': ('psx-low-poly-car-renault', 'Car.fbx'),
    'bmw': ('bmw-m3-gtr-psx-style-mw-2012-java', 'BMW M3 but PS1_.obj'),
    'porsche': ('porsche-911-carrera-993-gt2psx-style', 'p93c.fbx'),
}


def unpack(z, directory):
    for item in z.infolist():
        name = Path(item.filename).name
        if item.is_dir():
            continue
        if name.lower().endswith('.zip'):
            with ZipFile(io.BytesIO(z.read(item))) as child:
                unpack(child, directory)
        elif name.lower().endswith(('.obj', '.fbx', '.png')):
            (directory / name).write_bytes(z.read(item))


def paint(path):
    mat = bpy.data.materials.new('Quay_' + path.stem)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    tex = nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(str(path))
    tex.interpolation = 'Closest'
    mat.node_tree.links.new(tex.outputs['Color'], nodes['Principled BSDF'].inputs['Base Color'])
    return mat


def parked(kind, folder):
    objects = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name != 'Cube']
    mats = {}
    for ob in objects:
        ob.data.transform(ob.matrix_world)
        ob.parent = None
        ob.matrix_world = Matrix.Identity(4)
        for index, old in enumerate(ob.data.materials):
            if kind == 'renault':
                name = 'Car_-_RegularWhite' if ob.name == 'Car' else ('Tire' if 'Tire' in ob.name else 'LicensePlate')
            elif kind == 'porsche':
                name = 'tire' if 'tire' in old.name else 'p93c'
            else:
                name = 'm3'
            if name not in mats:
                mats[name] = paint(folder / (name + '.png'))
            ob.data.materials[index] = mats[name]
        for v in ob.data.vertices:
            x, y, z = v.co
            # +Y faces forward in Blender. Bake the source scale, offset and wheel contacts.
            if kind == 'renault':
                v.co = (-(y + .079) * .88, (x - .0384) * .785, (z - .0098) * .787)
            elif kind == 'porsche':
                v.co = (x, y + .00735, z + .5125)
            else:
                v.co = (1.45335 - x, -.7972 - y, z + .0746)
        if kind == 'bmw' and ob.name.startswith('mesh_3'):
            lift = min(v.co.z for v in ob.data.vertices)
            for v in ob.data.vertices:
                v.co.z -= lift
        ob.data.update()
    return objects


def clip(poly, axis, limit, sign):
    """Half-space clipping with UV interpolation. Each vertex is (X, Y, Z, U, V) in game axes."""
    result = []
    for i, b in enumerate(poly):
        a = poly[i-1]
        d, e = (a[axis]-limit)*sign, (b[axis]-limit)*sign
        if d * e < 0:
            result.append(a.lerp(b, d/(d-e)))
        if e >= 0:
            result.append(b)
    return result


def split_estate(folder):
    # The FBX has one 23-face shell. Register the shell to the simulation's
    # four hubs, belt line and moving hinges. Replace the opaque photo glass
    # with the game's clear panes, interior trim and independent wheel modules.
    car = bpy.data.objects['Car']
    mesh = car.data
    assert len(mesh.polygons) == 23 and len(mesh.vertices) == 25
    mat = paint(folder/'cartexture.png')
    parts = defaultdict(list)

    def land(v):
        f, s, h = car.matrix_world @ v.co
        if h > .4:
            return (-s * 1.14, 1.502 + (h-.461)*2.1, 1.971 if f < 0 else -.436)
        x = -s * (.907 / .8503)
        if f < -1:
            z = 2.151
        elif f < .5:
            z = .098
        elif f < 1:
            z = -.968
        elif f < 1.5:
            z = -1.39
        else:
            z = -2.214 if abs(s) < .1 else -2.145
        if h < -.4:
            y = .265
        elif h <= 0:
            y = .897
        else:
            y = .954 + (h-.085) * .51
        return x, y, z

    def face(i):
        poly = mesh.polygons[i]
        return [Vector((*land(mesh.vertices[mesh.loops[j].vertex_index]),
                        *mesh.uv_layers.active.data[j].uv)) for j in poly.loop_indices]

    # Preserve the roof, both halves of the nose, and the complete fenders.
    # Clip original bonnet triangles into two fixed rails and a separate lid.
    for i in (7, 10, 16):
        parts['Shell'].append(face(i))
    for i in (2, 11, 12, 14, 15, 22):
        f = face(i)
        parts['Bonnet'].append(clip(clip(f, 0, -.739, 1), 0, .739, -1))
        for s in (-1, 1):
            parts['Shell'].append(clip(f, 0, s*.739, s))
    tail = face(9)
    for s in (-1, 1):
        parts['Shell'].append(clip(tail, 0, s*.651, s))
    parts['Hatch'].append(clip(clip(clip(tail, 0, -.648, 1), 0, .648, -1), 1, .474, 1))
    parts['Shell'].append(clip(tail, 1, .47, -1))

    def paint_side(poly, kind):
        # The texture is a photograph with its own wheelbase. Reproject
        # after cutting it so no photographed wheel moves with a door.
        for v in poly:
            z = v[2]
            if kind.startswith('Front'):
                u = 173.5 - 45.5 * (z+.951) / 1.013
            elif kind.startswith('Back'):
                u = 125.0 - 32.0 * (z-.144) / .874
            elif z < -1.77:
                u = 234.0 + 9.0 * (-z-1.77) / .38
            elif z > 1.77:
                u = 31.0 - 18.0 * (z-1.77) / .39
            else:
                u = 104.0 - 5.4*z
            v[3] = u / 256
            v[4] = 1.0 - (116.0 + 35.0*(.897-v[1])/.632) / 256
        return poly

    for i, side in ((6, 'R'), (8, 'L')):
        f = face(i)
        for name, lo, hi in [('Front'+side, -.951, .062), ('Back'+side, .144, 1.018),
                             ('Shell', .062, .144)]:
            cut = clip(clip(clip(f, 2, lo, 1), 2, hi, -1), 1, .344, 1)
            parts[name].append(paint_side([v.copy() for v in cut], name))
        middle = clip(clip(f, 2, -.951, 1), 2, 1.018, -1)
        parts['Shell'].append(paint_side(clip(middle, 1, .34, -1), 'Shell'))
        for s, edge in [(-1, -.951), (1, 1.018)]:
            # Cut the two baked wheels away. Keep the arch liner and moving tyres in-engine.
            wing = clip(f, 2, edge, s)
            parts['Shell'].append(paint_side(clip(wing, 1, .735, 1), 'Shell'))
            for k in (-1, 1):
                low = clip(clip(wing, 1, .735, -1), 2, s*1.39+k*.385, k)
                parts['Shell'].append(paint_side(low, 'Shell'))

    objects = []
    for name, polys in parts.items():
        vs, faces, uvs = [], [], []
        for poly in polys:
            if len(poly) < 3:
                continue
            faces.append(list(range(len(vs), len(vs)+len(poly))))
            for x, y, z, u, v in poly:
                vs.append((x, -z, y))
                uvs.append((u, v))
        data = bpy.data.meshes.new(name)
        data.from_pydata(vs, [], faces)
        uv = data.uv_layers.new(name='UVMap')
        for j, loop in enumerate(data.loops):
            uv.data[j].uv = uvs[loop.vertex_index]
        data.materials.append(mat)
        ob = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(ob)
        objects.append(ob)
    assert len(objects) == 7
    return objects


def convert(src, target):
    target.mkdir(parents=True, exist_ok=True)
    for kind, (archive, geometry) in MODELS.items():
        with TemporaryDirectory() as temp:
            folder = Path(temp)
            with ZipFile(src/(archive+'.zip')) as z:
                unpack(z, folder)
            bpy.ops.wm.read_factory_settings(use_empty=True)
            path = str(folder/geometry)
            if geometry.endswith('.obj'):
                bpy.ops.wm.obj_import(filepath=path)
            else:
                bpy.ops.import_scene.fbx(filepath=path, use_image_search=False, use_anim=False)
            bpy.context.view_layer.update()
            objects = split_estate(folder) if kind == 'estate' else parked(kind, folder)
            bpy.ops.object.select_all(action='DESELECT')
            for ob in objects:
                ob.select_set(True)
            bpy.context.view_layer.update()
            output = target/('quay_'+kind+'.glb')
            status = bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB',
                use_selection=True, export_cameras=False, export_lights=False, export_yup=True,
                export_texcoords=True, export_normals=True, export_materials='EXPORT')
            assert 'FINISHED' in status
            print(kind, output.stat().st_size, [ob.name for ob in objects])


if __name__ == '__main__':
    convert(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--')+1:]))
