"""TISHINA. Offline botanical plate maker for the north_lab foliage shaders.

Run Blender 5 --background --factory-startup --disable-autoexec --python
pipeline/botanical_study.py -- birch spruce hazel apple. NORTH_QA_PROOF is
a disposable folder. 'draft' selects small proof plates. 'cpu' skips Optix.
Real ribs, bark, folded leaves, petioles, needles and blossom are separate
geometry. A second exposure of the dormant stem keeps winter silhouettes.
All colours here are data in linear space, never display-referred artwork.
"""
from array import array
from math import sin, cos, sqrt, pi
from mathutils import Vector as V
from pathlib import Path
from random import Random
import sys
import os
import bpy

out = Path(os.environ['NORTH_QA_PROOF'])
assert out.is_dir()
args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
draft = 'draft' in args
names = ['birch','spruce','hazel','apple']
targets = [x for x in args if x in names] or names
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 2 if draft else 7
scene.cycles.max_bounces = 0
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = False
scene.cycles.use_animated_seed = False
scene.cycles.pixel_filter_type = 'BOX'
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.color_depth = '8'
scene.render.resolution_percentage = 100
scene.render.resolution_x = 768 if draft else 2048
scene.render.resolution_y = scene.render.resolution_x
scene.render.film_transparent = True
scene.render.dither_intensity = 0
scene.view_settings.view_transform = 'Raw'
scene.view_settings.look = 'None'

prefs = bpy.context.preferences.addons['cycles'].preferences
if 'cpu' not in args:
    for backend in ('OPTIX','CUDA'):
        try:
            prefs.compute_device_type = backend
            gpu = [d for d in prefs.get_devices_for_type(backend) if d.type == backend]
            if gpu:
                for d in prefs.devices:
                    d.use = d.type == backend
                scene.cycles.device = 'GPU'
                print("Engine", backend, gpu[0].name, flush=True)
                break
        except (ValueError, RuntimeError):
            pass

for obj in list(scene.objects):
    bpy.data.objects.remove(obj, do_unlink=True)
cam = bpy.data.cameras.new('Contact printer')
cam.type = 'ORTHO'
cam.ortho_scale = 2.
scene.camera = bpy.data.objects.new('Lens',cam)
scene.collection.objects.link(scene.camera)
scene.camera.location=(1.,1.,3.)
scene.camera.rotation_euler=(0.,0.,0.)

ink = bpy.data.materials.new("Directional encoding")
ink.use_nodes = True
tree = ink.node_tree
tree.nodes.clear()
paint=tree.nodes.new("ShaderNodeAttribute")
paint.attribute_name='sap'
emit=tree.nodes.new('ShaderNodeEmission')
terminal=tree.nodes.new('ShaderNodeOutputMaterial')
tree.links.new(paint.outputs['Color'],emit.inputs['Color'])
tree.links.new(emit.outputs[0],terminal.inputs['Surface'])

Z=V((0.,0.,1.))
X=V((1.,0.,0.))
Y=V((0.,1.,0.))

def part(name):
    vertices=[]
    faces=[]
    shading=array('f')
    def point(p,colour):
        vertices.append(tuple(p))
        shading.extend((*colour,1.))
        return len(vertices)-1
    def finish():
        if not faces:
            return None
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(vertices,[],faces)
        att=mesh.color_attributes.new('sap',type='FLOAT_COLOR',domain='POINT')
        att.data.foreach_set('color',shading)
        mesh.update()
        obj=bpy.data.objects.new(name,mesh)
        obj.data.materials.append(ink)
        scene.collection.objects.link(obj)
        print("FORM",name,len(vertices),len(faces),flush=True)
        return obj
    return point,faces.append,finish,vertices

def clamp(a,lo,hi):
    return min(hi,max(lo,a))

def planar(a):
    return V((cos(a),sin(a),0.))

def grain(normal,tone):
    d=normal.normalized()
    if d.z<0: d=-d
    # The top of the rendered frame corresponds to decreasing texture v.
    return (.5+.487*d.x,.5-.487*d.y,clamp(tone,.036,.985))

def curve(a,b,lift,t):
    return a.lerp(b,t)+lift*(4*t*(1-t))

def tube(a,b,lift,r0,r1,pieces=5):
    """Lignified segment with a variable radius and a continuous centre."""
    point,face,_,_=winter
    prior=None
    for i in range(pieces+1):
        t=i/pieces
        centre=curve(a,b,lift,t)
        tangent=(b-a+lift*(4.-8*t)).normalized()
        perpendicular=Z.cross(tangent).normalized()
        span=r0*(1-t)+r1*t
        for k in (-1,1):
            key=point(centre+perpendicular*(k*span),(.68+.19*k,1.,1.))
        if prior is not None:
            face((prior-1,prior,key,key-1))
        prior=key

def strip(geo,a,b,width,colour):
    point,face,_,_=geo
    side=width*Z.cross(b-a).normalized()
    k=point(a+side,colour)
    point(a-side,colour)
    point(b-side*.27,colour)
    point(b+side*.27,colour)
    face((k,k+1,k+2,k+3))

def blade(place,angle,length,gain):
    point,face,_,_=summer
    axis=(planar(angle)+Z*rng.uniform(-.74,.58)).normalized()
    transverse=Z.cross(axis).normalized()
    normal=axis.cross(transverse).normalized()
    roll=rng.uniform(-1.14,1.14)
    if species=='apple':roll*=.71
    normal=(normal*cos(roll)+transverse*sin(roll)).normalized()
    side=normal.cross(axis).normalized()
    sway=rng.uniform(-.27,.27)
    taper=rng.uniform(.72,1.16)
    fold=rng.uniform(.142,.376)
    cup=rng.uniform(-.087,.068)
    rib=place+axis*length*.156
    tone=clamp(gain+rng.uniform(-.184,.184)+.077*normal.x+.08*normal.z+.312*place.z,.183,.79)
    strip(summer,place,rib,length*.013,grain(normal,tone+.12))
    prior=None
    oldrib=None
    for j in range(15):
        t=j/14.
        base=rib+(axis*t+normal*cup*sin(pi*t)+side*sway*t*t*.54)*length
        local=(normal-axis*cup*pi*cos(pi*t)).normalized()
        if species=='birch':
            # pointed, tapering, serrate lamina with broad basal shoulders
            w=.414*pow(max(0.,sin(pi*pow(t,.678))),.746)*(1.105-.417*t)
        elif species=='hazel':
            w=.459*pow(max(0.,sin(pi*pow(t,.774))),.473)*(1.-.138*t)
        else:
            w=.311*pow(max(0.,sin(pi*t)),.76)
        w=length*max(.012,w*(.832 if j%2 else 1.))
        left=base-side*w*taper+local*(fold+.044*cos(t*13.))*w
        right=base+side*w+local*(fold-.032*cos(t*11.))*w
        core=tone+.096*t+.039*(j%2)
        point(left,grain(local+side*fold,core*.78))
        point(base,grain(local,core))
        k=point(right,grain(local-side*fold,core*.891))
        if prior is not None:
            face((prior-2,k-2,k-1,prior-1))
            face((prior-1,k-1,k,prior))
            strip(summer,oldrib+Z*.00012,base+Z*.00012,length*.011,grain(local,core+.117))
            if j in (4,7,10) and length>.051:
                for wing in (left,right):
                    strip(summer,oldrib+Z*.00016,wing.lerp(base,.22)+axis*.0022+Z*.00016,length*.006,grain(local,core+.07))
        prior=k
        oldrib=base

def blossom(pos,radius):
    point,face,_,_=flowers
    q=rng.uniform(.0,pi)
    for petal in range(5):
        a=q+petal*2.*pi/5.
        d=planar(a)
        v=Z.cross(d)
        ctr=pos+d*radius*.538
        k=point(ctr+Z*.001,(.895,1.,.9))
        for j in range(10):
            ang=j*.2*pi
            p=ctr+radius*(.52*d*cos(ang)+.361*v*sin(ang))
            point(p,(.798+.154*cos(ang),1.,.9))
        for j in range(10):face((k,k+j+1,k+(j+1)%10+1))
    k=point(pos+Z*.004,(.32,1.,.9))
    for j in range(9):point(pos+Z*.003+planar(j*2.*pi/9.)*radius*.217,(.428,1.,.9))
    for j in range(9):face((k,k+j+1,k+(j+1)%9+1))

def needles(a,b,lift,fatness,gain,count):
    point,face,_,_=summer
    for j in range(count):
        t=(j+rng.uniform(.0,.93))/count
        base=curve(a,b,lift,t)
        shaft=(b-a+lift*(4.-8.*t)).normalized()
        offset=Z.cross(shaft).normalized()
        up=shaft.cross(offset)
        angle=j*2.39996+rng.uniform(-.436,.436)
        spur=up*sin(angle)+offset*cos(angle)
        direction=(shaft*(.442+t*t*.842+rng.uniform(.0,.337))+spur).normalized()
        normal=Z.cross(direction).normalized()
        reach=rng.uniform(.71,1.3)*fatness*(1.-.17*t)
        side=normal*reach*rng.uniform(.038,.069)
        centre=base+direction*reach*.66
        tone=clamp(gain+rng.uniform(-.143,.15)+.093*t+.091*spur.z+.168*base.z,.149,.889)
        hue=grain((spur+Z*.684).normalized(),tone*.63)
        k=point(base+side*.567,hue)
        point(base-side*.559,hue)
        point(centre+side,grain(spur+Z*.94+normal*.1,tone+.061))
        point(centre-side,grain(spur+Z*.94-normal*.1,tone-.029))
        point(base+direction*reach+shaft*.001,grain(spur+Z*.66,tone+.137))
        face((k,k+1,k+3,k+2))
        face((k+2,k+3,k+4))

def deciduous(a,b,lift,spec):
    """Alternating shoots with separate basal and terminal buds."""
    tube(a,b,lift,.0088,.0015,14)
    count=[17,14,19,15][spec]
    scale={'birch':.056,'hazel':.095,'apple':.082}[species]
    fans={'birch':5,'hazel':3,'apple':4}[species]
    for j in range(count):
        t=.144+.813*(j+rng.random()*.56)/count
        root=curve(a,b,lift,t)
        flank=-1. if j%2 else 1.
        angle=flank*(1.426-.847*t+rng.uniform(-.21,.221))
        if spec==2:angle+=.251
        if spec==3:angle-=.247
        if spec==0 and j%5 in (1,2):angle*=.61
        span=clamp((.25+.219*sin(pi*t))*(1.-.417*t),.0,.93*(1.-root.x)+.061)
        if spec==1 and flank<0:span*=.483
        if spec==2 and j%4==2:span*=.529
        if spec==3 and j%3==1:span*=.627
        if spec==0 and j%7 in (2,4): span*=.537
        if spec==3:span*=1.14 if j<5 else .92
        spread=planar(angle)*rng.uniform(.85,1.19)*span
        head=root+spread+Z*rng.uniform(-.094,.094)
        bow=planar(angle+pi*.5)*(flank*span*rng.uniform(-.156,.175))+Z*rng.uniform(-.029,.029)
        tube(root,head,bow,.0039-.00166*t,.00086,7)
        for k in range(fans):
            u=.179+.787*(k+rng.uniform(.1,.87))/fans
            twig=curve(root,head,bow,u)
            outward=angle+(-1. if k%2 else 1.)*rng.uniform(.539,1.297)
            tip=twig+planar(outward)*rng.uniform(.067,.138)+Z*rng.uniform(-.058,.065)
            flex=Y*rng.uniform(-.016,.016)
            tube(twig,tip,flex,.00186,.00058,4)
            for r in range(5 if species=='birch' else 4):
                s=rng.uniform(.217,.313)+.17*r
                a2=outward+(-1. if (r+k)%2 else 1.)*rng.uniform(.473,1.528)*(1.-.647*s)
                loc=curve(twig,tip,flex,s)
                blade(loc,a2,scale*rng.uniform(.754,1.274),.293+.152*u+.098*t+.026*s)
            if species=='apple' and rng.random()<.26:
                for r in range(rng.randint(2,5)):
                    blossom(tip+planar(r*2.4)*rng.uniform(.013,.027),rng.uniform(.014,.022))
        for k in range(3):
            blade(head, angle+(k-1)*1.46,scale*rng.uniform(.86,1.08),.587)
    # Short racemes and new growth on the illuminated side.
    for k in range([3,7,5,4][spec]):
        t=rng.uniform(.234,.774)
        start=curve(a,b,lift,t)
        angle=rng.uniform(-.937,1.261)
        apex=start+planar(angle)*rng.uniform(.129,.223)+Z*rng.uniform(.019,.148)
        bow=Z*.017
        tube(start,apex,bow,.0027,.00091,4)
        for j in range(8):
            s=.32+j*.091
            blade(curve(start,apex,bow,s),angle+(-1 if j%2 else 1)*rng.uniform(.31,1.33),scale*.83,.433+.174*s)
    for k in range(5):blade(b,.436*(k-2),scale*.719,.627)

def conifer(a,b,lift,spec):
    tube(a,b,lift,.008,.0009,16)
    count=[29,25,33,24][spec]
    needles(a,b,lift,.028,.332,295)
    for j in range(count):
        t=.11+.86*(j+rng.random()*.895)/count
        root=curve(a,b,lift,t)
        flank=(-1. if j%2 else 1.)
        angle=flank*(1.376-.792*t+rng.uniform(-.162,.174))
        amp=(.437-.26*t**1.3)*rng.uniform(.723,1.19)
        if spec==1 and flank<0.:amp*=.73
        if spec==2:amp*=.52+.53*sin(t*pi)
        if spec==3:amp*=.64+.31*t
        if spec==0:angle+=.11
        if spec==3:angle-=.194
        end=root+planar(angle)*amp+Z*rng.uniform(-.084,.084)
        bend=Y*(flank*amp*rng.uniform(-.074,.173))+Z*rng.uniform(-.023,.042)
        tube(root,end,bend,.00384,.00095)
        needles(root,end,bend,.026,.384+.12*t,int(459*amp))
        for j2 in range(10):
            u=.11+.086*j2+rng.random()*.042
            toe=curve(root,end,bend,u)
            angle2=angle+(1 if j2%2 else -1)*rng.uniform(.501,1.031)
            tip=toe+planar(angle2)*rng.uniform(.038,.117)*(1.-.447*u)+Z*rng.uniform(-.048,.036)
            curve2=Y*(.0082*flank)
            tube(toe,tip,curve2,.00137,.00058,3)
            needles(toe,tip,curve2,.0241+.0057*t,.379+.159*u+.115*t,34)
        for side in (-1.,1.):
            top=end+planar(angle+side*.372)*rng.uniform(.049,.088)
            tube(end,top,Z*.0,.00118,.00056,1)
            needles(end,top,Z*.0,.023,.609+.048*t,36)

def tile(j):
    piles=[o[3] for o in (summer,winter,flowers)]
    indices=[len(v) for v in piles]
    k=[.061,-.073,.022,-.119][j]
    stem=V((.0,.0,.0))
    head=V((.927,k,.036))
    lift=Y*[.016,.056,-.043,.084][j]+Z*.034
    if species=='spruce':conifer(stem,head,lift,j)
    else:deciduous(stem,head,lift,j)
    # One common frame for all exposures. Keep the first cross-section
    # of every spray rooted halfway up the left side of its quadrant.
    verts=[xyz for table,n in zip(piles,indices) for xyz in table[n:]]
    left=min(v[0] for v in verts)
    right=max(v[0] for v in verts)
    size=max(abs(v[1]) for v in verts)
    print("BOUNDS",species,j,round(left,4),round(right,4),round(size,4),flush=True)
    bend=max(.0,-left+.003)
    sx=.983/(right+bend)
    sy=.482/size
    for table,n in zip(piles,indices):
        for idx in range(n,len(table)):
            x,y,z=table[idx]
            table[idx]=(j%2+.003+max(0.,x+bend*min(1.,abs(y)*21.+max(0.,x)*4.))*sx,1.5-(j//2)+y*sy,z)

def expose(tag):
    scene.render.filepath=str(out/(species+'_'+tag+'.png'))
    bpy.ops.render.render(write_still=True)
    print('PASS',species,tag,flush=True)

for species in targets:
    summer=part('Deciduous leaves' if species!='spruce' else 'Needle pairs')
    winter=part('Lignified stem')
    flowers=part('Blossom')
    rng=Random(89521+127*names.index(species))
    for j in range(4):
        tile(j)
    lush,wintering,spring=[p[2]() for p in (summer,winter,flowers)]
    if spring:spring.hide_render=True
    wintering.hide_render=True
    expose('blade')
    lush.hide_render=True
    wintering.hide_render=False
    expose('bare')
    if spring:
        wintering.hide_render=True
        spring.hide_render=False
        expose('bloom')
    for obj in [lush,wintering,spring]:
        if obj:
            mesh=obj.data
            bpy.data.objects.remove(obj,do_unlink=True)
            bpy.data.meshes.remove(mesh)
