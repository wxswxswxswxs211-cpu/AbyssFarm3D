from pathlib import Path
exec(Path('bakery.py').read_text('utf8'))
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(str(base/'Stump_Packed.blend'),link=False) as (src,out):out.objects=src.objects
items=[]
for obj in out.objects:
    if obj and obj.type=='MESH':
        bpy.context.collection.objects.link(obj)
        print('STUMP',obj.name,len(obj.data.polygons))
        if len(obj.data.polygons)>3500:
            mod=obj.modifiers.new("PSX","DECIMATE")
            mod.ratio=2600./len(obj.data.polygons)
        items.append(obj)
bpy.context.view_layer.update()
if items:emit('stump',items)
