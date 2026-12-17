# Pick individual props only. Never run archive project scripts.
from pathlib import Path
import zipfile,os
os.chdir(Path(__file__).resolve().parent)
base=Path("F:/Chrome下载")
for archive, names in [('URBAN',['busstop_graffiti','busstop_bench','metaltrashcan_beaten_filled','street_light','traffic_light']),('all_fences',['wooden_fence_broken','wooden_fence_closed','metalfence_both_sides_topbar'])]:
    with zipfile.ZipFile(base/(archive+'.zip')) as z:
        for key in names:
            f=next(n for n in z.namelist() if n.endswith('/'+key+'.glb'))
            Path('art',key+'.glb').write_bytes(z.read(f))
with zipfile.ZipFile(base/'PSX-Style-Camera-Shader.zip') as z:
    for name,path in [('LICENSE.txt','psx_LICENSE.txt'),('psx_camera_shader.gdshader','camera.txt')]:
        txt=z.read(next(n for n in z.namelist() if n.endswith('/'+name))).decode('utf8')
        if name.endswith('.gdshader'):
            # Keep this pass behind the HUD. Forward+ uses reverse Z. Work in display-like values
            # for the palette to avoid crushing the shadows under the canopy.
            txt=txt.replace("cull_disabled, unshaded","cull_disabled, unshaded, depth_test_disabled, depth_draw_never")
            txt=txt.replace('vec4(VERTEX, 1.0)','vec4(VERTEX.xy, 1.0, 1.0)')
            txt=txt.replace('quantize_color(final_color, color_levels)','pow(quantize_color(sqrt(max(final_color, vec3(0.0))), color_levels),vec3(2.0))')
            txt=txt.replace('texture(screen_texture, SCREEN_UV)','texture(screen_texture, (floor(FRAGCOORD.xy/2.0)*2.0+1.0)/VIEWPORT_SIZE)')
        Path("art",path).write_text(txt,encoding='utf8')

with zipfile.ZipFile(base/'PSX_Animals_Free_3.zip') as z:
    for animal in ['Dog','Rat','Crow']:
        key='Animal_'+animal+'.glb'
        Path('art',key).write_bytes(z.read('glb/'+key))
    Path('art','animal_license.txt').write_bytes(z.read('LICENCE.txt'))

for archive,keys in [('retro_nature_pack',['bush01_winter','bush03_winter','bush02','tree04_winter','tree03']),('nature',['rock','small_rock','pine_tree_snow'])]:
    with zipfile.ZipFile(base/(archive+'.zip')) as z:
        for key in keys:
            path=next(p for p in z.namelist() if Path(p).name==key+'.glb')
            Path('art',key+'.glb').write_bytes(z.read(path))

with zipfile.ZipFile(base/'DEMO_HealingItems_3Dexter.zip') as z:
    for key in ['MedKit_Gdt','PillBottle_Gdt','Pill_Gdt']:
        name=next(p for p in z.namelist() if Path(p).name==key+'.glb')
        Path('art',key+'.glb').write_bytes(z.read(name))

with zipfile.ZipFile(base/'retro-crt-tv.zip') as z:
    Path('art','crt.glb').write_bytes(z.read(next(p for p in z.namelist() if p.endswith('.glb'))))
with zipfile.ZipFile(base/'retro_nature_pack.zip') as z:
    for name in ['bush1_winter','bush3_winter','bush2_fall','tree04_winter','tree03_fall']:
        f=next(k for k in z.namelist() if k.endswith('/'+name+'.png'))
        Path('art',name+'.png').write_bytes(z.read(f))
