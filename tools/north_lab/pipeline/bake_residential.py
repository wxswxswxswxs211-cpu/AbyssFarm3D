"""Original flats for the sealed windows and communal entrance recesses.

Run in an isolated north_lab with Blender 5 in background, factory startup
and auto-exec disabled. Requires NORTH_GRAIN (registered CC0 scans) and
NORTH_QA_PROOF (writable directory). Pass 0..15 after -- to rebuild just
one view. The artist source stays offline, ship only the resulting atlas.
"""
import sys
import os
import math
import hashlib
import json
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

src = Path(os.environ['NORTH_GRAIN'])
out = Path(os.environ['NORTH_QA_PROOF'])
assert src.is_dir() and out.is_dir()
register = json.loads((Path(__file__).resolve().parents[1]/'finishes'/'surface_sources.txt').read_text('utf-8'))
args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
ids = [int(x) for x in args if x.isdecimal()] or list(range(16))
assert all(0 <= k <= 15 for k in ids)
draft = 'study' in args
pi, sin, cos = math.pi, math.sin, math.cos
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 7 if draft else 36
scene.cycles.max_bounces = 5
scene.cycles.diffuse_bounces = 4
scene.cycles.glossy_bounces = 2
scene.cycles.use_denoising = True
scene.cycles.denoiser = 'OPENIMAGEDENOISE'
scene.cycles.denoising_use_gpu = False
scene.cycles.use_adaptive_sampling = True
scene.cycles.adaptive_threshold = .045 if draft else .018
scene.cycles.use_animated_seed = False
scene.cycles.sample_clamp_indirect = 3.5
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGB'
scene.render.resolution_percentage = 100
scene.render.resolution_x = 256 if draft else 512
scene.render.resolution_y = scene.render.resolution_x * 2
scene.render.use_persistent_data = True
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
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

def rgb(token):
    co = [int(token[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v / 12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in co) + (1.,)

cache = {}
loaded = {}
def scan(name):
    if name not in loaded:
        item = register[name]['files'][0]
        f = src/item['file']
        assert hashlib.sha256(f.read_bytes()).hexdigest() == item['checksum']
        loaded[name] = bpy.data.images.load(str(f), check_existing=True)
    return loaded[name]

def surface(col, grain='', rough=.61, metal=0., scale=1., patina=.48):
    if isinstance(col, bpy.types.Material):
        return col
    key = col, grain, rough, metal, scale, patina
    if key in cache:
        return cache[key]
    mat = bpy.data.materials.new(col + '_' + grain)
    if mat.node_tree is None:
        mat.use_nodes = True
    cache[key] = mat
    nod, link = mat.node_tree.nodes, mat.node_tree.links
    shader = nod.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = rgb(col)
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Metallic'].default_value = metal
    if grain:
        pos = nod.new('ShaderNodeTexCoord')
        mult = nod.new('ShaderNodeVectorMath')
        mult.operation = 'SCALE'
        mult.inputs['Scale'].default_value = scale
        link.new(pos.outputs['Object'],mult.inputs[0])
        tex = nod.new('ShaderNodeTexImage')
        tex.image = scan(grain)
        tex.projection = 'BOX'
        tex.projection_blend = .21
        link.new(mult.outputs[0], tex.inputs[0])
        dye = nod.new('ShaderNodeMixRGB')
        dye.blend_type = 'MULTIPLY'
        dye.inputs[0].default_value = patina
        dye.inputs[1].default_value = rgb(col)
        link.new(tex.outputs[0], dye.inputs[2])
        link.new(dye.outputs[0], shader.inputs['Base Color'])
        bump = nod.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = .30
        bump.inputs['Distance'].default_value = .0037
        link.new(tex.outputs[0],bump.inputs['Height'])
        link.new(bump.outputs[0],shader.inputs['Normal'])
    return mat

def object_for(kind,data,pos):
    ob = bpy.data.objects.new(kind,data)
    scene.collection.objects.link(ob)
    ob.location = pos
    return ob

def mesh(kind,pos,points,faces,mat,smooth=False):
    geo = bpy.data.meshes.new(kind)
    geo.from_pydata(points, [], faces)
    if smooth:
        for f in geo.polygons:
            f.use_smooth = True
    geo.materials.append(surface(mat))
    ob = object_for(kind,geo,pos)
    return ob

def box(x,y,z,w,d,h,mat,b=.002,ry=0.,rx=0.,rz=0.):
    pts=[(i*w/2,j*d/2,k*h/2) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    faces=[(1,0,2,3),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]
    ob=mesh('joinery',(x,y,z),pts,faces,mat)
    ob.rotation_euler=(rx,ry,rz)
    if b:
        bevel=ob.modifiers.new('Rounded edge','BEVEL')
        bevel.width=min(b,w*.34,d*.34,h*.34)
        bevel.segments=2
        bevel.harden_normals=True
    return ob

def lathe(x,y,z,sections,col,n=24):
    pts=[(r*cos(2*pi*j/n),r*sin(2*pi*j/n),h) for r,h in sections for j in range(n)]
    faces=[]
    for i in range(len(sections)-1):
        for j in range(n):
            a=i*n+j
            b=i*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
    return mesh('turned',(x,y,z),pts,faces,col,True)

def rod(p,q,r,col):
    a,b=Vector(p),Vector(q)
    axis=b-a
    s=lathe(*a,[(.00001,0),(r,0),(r,axis.length),(.00001,axis.length)],col,12)
    s.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
    return s

def fill(pos,aim,w,h,power,colour):
    bulb=bpy.data.lights.new('window','AREA')
    bulb.energy=power
    bulb.shape='RECTANGLE'
    bulb.size=w
    bulb.size_y=h
    bulb.color=colour
    ob=object_for('window',bulb,pos)
    ob.rotation_euler=(Vector(aim)-Vector(pos)).to_track_quat('-Z','Y').to_euler()

def lens(door,width):
    cam=bpy.data.cameras.new('survey')
    scene.camera=object_for('survey',cam,(0.,-3.82,1.2 if door else 1.02))
    scene.camera.rotation_euler=(pi*.5,0,0)
    cam.sensor_fit='VERTICAL'
    cam.sensor_height=32
    if door:
        cam.type='ORTHO'
        cam.ortho_scale=2.4
        scene.render.pixel_aspect_x=width/1.2
    else:
        cam.lens=32*3.82/2.49
        scene.render.pixel_aspect_x=1.38/1.245
    scene.render.pixel_aspect_y=1.

oak=surface('97654b','plywood',.46,.0,1.85,.58)
pine=surface('d0af88','brown_planks_03',.69,.0,.63,.71)
iron=surface('384045','blue_metal_plate',.46,.43,1.15)
brass=surface('aa8662','blue_metal_plate',.34,.69,1.53,.37)
alum=surface('b9c4c3','blue_metal_plate',.34,.75,.91,.29)
cord=surface('bcb3a5','rough_linen',.76,0.,3.)


def drape(side,top,bottom,width,fabric,tie=.0,phase=0.,front=.085):
    cloth=surface(fabric,'rough_linen',.79,.0,2.7,.55)
    seam=surface(fabric,'denim_fabric_06',.68,.0,2.1,.41)
    nx,nz=99,65
    def cloth_at(u,v):
        z=bottom+(top-bottom)*v
        pinch=math.exp(-((v-.447)/.093)**2)*tie
        shape=(1.-.21*v+.082*cos(v*pi*2.))*(1.-.41*pinch)
        if tie:
            shape+=tie*.103*min(1.,abs(v-.447)*6.)-.38*tie*math.exp(-((v-.447)/.28)**2)
        x=(.672-.16*pinch-width*u*shape)+.011*sin(5.*v+phase)
        a=2*pi*(u*(width*12.6)+.08*sin(phase+u*6.+v*3.)+.23*u*(1.-v)**3)
        folds=sin(a)+.15*sin(2*a+.9)+.085*sin(a*3.-.77)+.053*cos(a*.36-v*6.)
        y=front+(.051+.019*(1.-v)-.056*pinch)*folds+.013*sin(v*8.-u*3.+phase)
        z+=.023*(.6*sin(u*11.+phase)+.44*sin(a-.8))*(1.-v)**5
        z+=.01*u*sin(2.*pi*v)*sin(a*.5)+.011*u*sin(v*3.+phase)
        return (side*x,y,z)
    def sheet(u0,v0,u1,v1,m,nx,nz,lift):
        pts=[]
        for j in range(nz+1):
            for i in range(nx+1):
                x,y,z=cloth_at(u0+(u1-u0)*i/nx,v0+(v1-v0)*j/nz)
                pts.append((x,y-lift,z))
        face=[]
        for j in range(nz):
            for i in range(nx):
                a=j*(nx+1)+i
                loop=(a,a+1,a+nx+2,a+nx+1)
                face.append(loop if side==-1 else loop[::-1])
        mesh('drapery',(0,0,0),pts,face,m,True)
    sheet(0.,0.,1.,1.,cloth,nx,nz,.0)
    sheet(.964,.0,1.,1.,seam,5,nz,.0028)
    sheet(.0,.0,1.,.022,seam,nx,4,.0028)
    if tie:
        for strand in range(3):
            last=None
            for j in range(18):
                p=Vector(cloth_at(.12+.88*j/17,.446+strand*.003))
                p.y=front-.06-.019*sin(pi*j/17.)
                p.z-=.031*sin(pi*j/17.)
                if last:rod(last,p,.005,cord if strand!=1 else brass)
                last=p
        last.x+=side*.026
        rod(last,last+Vector((side*.014,0,-.083)),.007,cord)
        lathe(last.x+side*.014,last.y,last.z-.177,[(.009,0),(.016,.003),(.008,.061),(.015,.077),(.004,.096)],brass)

def blind(top,fall,colour):
    slat=surface(colour,'plywood',.48,.08,1.2,.36)
    n=int(fall/.046)
    for j in range(n):
        box(0.,.24,top-j*.046,1.49,.064,.006,slat,rx=.52+.04*sin(j*1.687),ry=.003*sin(j*3.14))
    for x in [-.397,.399]:
        box(x,.205,top-fall*.5,.013,.004,fall,cord)
    box(0.,.208,top-fall,1.45,.052,.026,iron)
    rod((.27,.192,top),(.24,.162,top-fall-.282),.002,cord)
    lathe(.24,.162,top-fall-.343,[(.008,0),(.012,.004),(.009,.044),(.003,.064)],oak)

def plant(x,y,z,s,variant=0):
    pot=surface(['a36348','9d906d','bdcac3','294545'][variant%4],'plastered_wall_04',.52,.0,2.42,.38)
    def profile(p,c):
        lathe(x,y,z,[(r*s,h*s) for r,h in p],c)
    profile([(.001,0.),(.114,.0),(.135,.034),(.131,.039),(.119,.039),(.107,.021)],pot)
    profile([(.078,.013),(.085,.016),(.117,.174),(.128,.179),(.129,.208),(.125,.212),(.11,.212),(.104,.171)],pot)
    profile([(.112,.183),(.001,.188)],'271d1a')
    green=[surface(c,'rough_linen',.44,.0,.67,.32) for c in ('435533','667949','667342','2d4930')]
    for i in range(6):
        a=pi*.76393*i+.3
        root=Vector((x,y,z+.156*s))
        tip=root+Vector((.146*cos(a),.131*sin(a),.188+.069*i))*s
        rod(root,tip,.0039*s,'405333')
        for j in range(4):
            start=root.lerp(tip,.36+j*.204)
            b=a+j*2.4
            direction=Vector((cos(b),sin(b),.0))
            lateral=Vector((-sin(b),cos(b),.248*cos(a)))*s
            points=[]
            for p in range(13):
                t=p/12
                pos=start+direction*(s*t*(.129+.049*sin(i)))
                pos.z+=s*(.248*t-(.28+.076*sin(j+i))*t*t+.021*j*t)
                radius=.043*max(.0,sin(t*pi))**.913
                points.extend([pos+lateral*radius,pos+Vector((0,0,radius*s*.28)),pos-lateral*radius])
            faces=[(k,k+1,k+4,k+3) for k in range(36) if k%3<2]
            mesh('leaves',(0,0,0),points,faces,green[(j+i)%4],True)

def shelf(x,y,width):
    box(x,y+.177,1.174,width,.045,2.34,'382e28')
    for side in [-1,1]:
        box(x+side*width*.5,y,1.175,.041,.403,2.35,oak,.007)
    ink=['715047','8a877a','465e57','8b6351','584b41','5f4b3c','ae946d','384552']
    for i in range(7):
        z=.111+i*.368
        box(x,y,z,width,.392,.027,oak,.006)
        start=x-width*.5+.027+.158*rng.random()
        for j in range(rng.randrange(8,22)):
            dx=rng.uniform(.021,.093)
            h=rng.uniform(.168,.293)
            dy=rng.uniform(-.044,.019)
            if start+dx>=x+width*.49:
                break
            mat=rng.choice(ink)
            box(start+dx*.5,y+dy,z+.017+h*.5,dx,.245,h,mat)
            if j%5==0:
                box(start+dx*.5,y+dy-.124,z+.047+h*.47,dx*.65,.008,h*.43,'927853')
            elif j%2:
                box(start+dx*.5,y+dy-.125,z+.014+h*.83,dx*.73,.009,h*.124,'aa9677')
            if j%3:
                for zz in [.042,.06]:
                    box(start+dx*.5,y+dy-.124,z+zz,dx*.91,.002,.004,brass,0)
            start+=dx+.005

def lantern(x,y,z,shade):
    rod((x,y,z),(x,y,3.08),.008,iron)
    lathe(x,y,z,[(.041,.042),(.059,.039),(.07,.006),(.068,-.022),(.03,-.046)],brass)
    lathe(x,y,z,[(.294,-.19),(.298,-.181),(.134,-.029),(.131,.007),(.06,.029)],shade,48)
    lathe(x,y,z,[(.008,-.27),(.043,-.261),(.061,-.225),(.052,-.165),(.024,-.099),(.021,-.058)],'ded6c4')


def surrounds(i):
    if i==1:
        # An old circular wall clock, stopped at ten past seven.
        pos=Vector((.197,2.164,1.338))
        for dz,r,col in [(0.,.346,oak),(-.012,.309,brass),(-.018,.295,'c8b693')]:
            face=lathe(*pos,[(.001,dz), (r,dz),(r,dz+.05),(.001,dz+.05)],col,48)
            face.rotation_euler.x=-.5*pi
        for j in range(12):
            a=j*pi/6.
            box(pos.x+.25*sin(a),2.141,pos.z+.25*cos(a),.018,.014,.061,iron,ry=a)
        for j,h in [(7.2,.149),(2.,.236)]:
            a=j*pi/6.
            rod((pos.x,2.127,pos.z),(pos.x+h*sin(a),2.127,pos.z+h*cos(a)),.014,iron)
        rod((pos.x,2.119,pos.z),(pos.x,2.082,pos.z),.029,brass)
    if i==2:
        box(.336,2.188,1.194,.727,.194,.763,'463935',.017)
        box(.336,2.075,1.194,.671,.067,.702,oak,.016)
        for j in [-1,1]:
            box(.336+j*.267,2.014,1.194,.029,.079,.522,brass)
        for j in range(11):
            box(.336,2.028,1.194+(j-5)*.042,.45,.034,.014,iron,rx=.317)
    if i in (4,5):
        # A shaded recess with the door ajar, and an empty coat rail.
        box(.437,2.305,.458,1.17,.076,2.55,oak,.008)
        box(.437,2.236,.436,1.086,.064,2.495,'141712')
        box(.771,2.015,.443,.62,.056,2.452,'4c4741',.009,rz=.52)
        box(-.335,2.225,1.118,1.013,.051,.138,pine)
        for j in range(5):
            x=-.707+j*.174
            rod((x,2.19,1.121),(x,2.072,1.157),.019,iron)
    if i==6:
        # Three small mounted prints, stacked rather than tiled.
        for x,z,w,h in [(-.438,1.53,.39,.55),(-.278,.939,.287,.364),(-.743,.811,.28,.413)]:
            box(x,2.376,z,w,.067,h,oak,.009)
            box(x,2.33,z,w-.048,.038,h-.048,'c6af8c')
            box(x,2.303,z,w-.113,.031,h-.129,iron)
    for k in [-1,1]:
        box(.0,2.418,.396+k*.072,4.37,.035,.019,oak)

def room(i):
    lens(False,1.)
    wall=surface(['8d8671','7a795f','8f856d','616d6b','676751','606d73','86745c','6c756f'][i],'plastered_wall_04',.88,0.,.39,.57)
    box(.0,2.54,.96,5.,.1,4.,wall)
    for k in [-1,1]:
        box(k*2.,1.,.96,.1,4.,4.,wall)
        box(k*.887,.0,1.,.506,.118,3.,wall)
    box(0,1.26,2.94,4.45,3.,.15,wall)
    box(0,1.26,-.8,4.45,3.,.12,oak)
    box(0,.266,-.043,1.68,.7,.091,pine,.009)
    box(0,.053,-.079,1.42,.106,.182,oak,.009)
    box(.0,1.596,-.114,2.22,.997,.091,oak,.008)
    fill((-.988,-1.77,2.75),(.194,.16,.39),1.86,2.13,85,(1.,.892,.726))
    fill((.413,-1.34,1.45),(.13,.64,.972),1.4,1.99,23,(.711,.864,1.))
    fill((1.52,.83,1.532),(-.136,2.1,.912),.86,1.7,28,(1.,.93,.813))
    if i in (0,3,4,6):
        shelf((-.704 if i in (3,4) else .61),2.17,1.23)
    surrounds(i)
    if i in (0,1,3,5,7):
        lantern([.15,-.17,.0,.387,.0,.21,.0,-.05][i],1.21,1.846,iron if i%2 else brass)
    if i==0:
        plant(.094,.285,.01,.868,0)
        for side in [-1,1]:
            drape(side,2.31,-.14,.436,'f0e1c3',.65,side*.551,.025)
    if i==1:
        drape(-1,2.31,-.136,.673,'7e4d38',.35,.431)
        drape(1,2.31,-.136,.364,'955642',.74,.851)
        for i1 in range(4):
            box(.292,.342,.027+.041*i1,.298,.265,.036,oak if i1%2==0 else iron,rz=rng.uniform(-.33,.28))
    if i==2:
        blind(2.25,1.098,'baaa8e')
        plant(-.227,.27,0.,.891,2)
        plant(.226,.27,.0,.522,3)
    if i==3:
        drape(-1,2.268,-.1,.322,'b2b7b2',.58,.671)
        drape(1,2.268,-.116,.698,'476466',.0,.375)
    if i==4:
        blind(2.17,.372,'948473')
        plant(.311,.351,.0,.855,1)
    if i==5:
        drape(-1,2.26,.217,.459,'a8a293',.36,.411,.24)
        for j in [-1,1]:
            box(.1*j,.076*j,1.036+.339*j,1.96,.046,.161,oak,b=.003,ry=.513*j)
            for a in [-1,1]:
                x=a*.493
                rod((x,.074*j-.029,1.036+.339*j-(x-.1*j)*math.tan(.513*j)),(x,.074*j-.048,1.036+.339*j-(x-.1*j)*math.tan(.513*j)),.012,iron)
    if i==6:
        drape(1,2.32,-.12,.741,'d3c7a8',.82,.97)
        for j in range(6):
            h=.032*(j+.5)
            box(-.214,.316,h,.322-.016*j,.263,.031,oak if j%3 else brass,rz=.127*sin(j))
    if i==7:
        drape(-1,2.29,-.12,.899,'bbb2a3',.0,.318,.007)
        drape(1,2.29,-.12,.824,'b4ae9d',.0,1.679,.19)


def entrance(i):
    # Two families in the existing kit have 2.10 and 1.50 m openings.
    width=2.10 if i<4 else 1.5
    lens(True,width)
    painted=surface(['465d67','6e4033','626b5b','67584a','4e6256','513e38','444849','9c8b71'][i],
                    'blue_metal_plate' if i%3!=1 else 'plywood',.494,.117,1.027,.49)
    edge=surface(['536a72','896348','7d8779','756453','728175','6c5947','616766','a6967f'][i],
                 'blue_metal_plate',.5,.18,.821,.37)
    glass=surface('192832','blue_metal_plate',.24,.13,.75,.12)
    fill((-1.71,-3.55,4.219),(.0,.0,1.64),3.,2.3,267,(.851,.906,1.))
    fill((1.77,-1.834,.717),(.0,.0,1.1),.86,2.17,42,(1.,.864,.741))
    box(.0,.056,1.2,width,.104,2.41,'181d1e')
    for k in [-1,1]:
        x=k*(width*.5-.041)
        box(x,-.061,1.2,.081,.146,2.39,iron,.007)
        box(x+k*.006,-.145,1.2,.06,.033,2.375,edge,.007)
    box(.0,-.057,2.364,width-.13,.162,.068,edge,.005)
    box(.0,-.087,.024,width,.216,.048,iron,.004)
    box(.0,-.177,.044,width,.074,.009,alum)
    single=i in (4,6,7)
    n=1 if single else 2
    w=(width-.186)/n
    for j in range(n):
        x=(j+.5-n*.5)*w
        towards=1 if j==0 else -1
        box(x,-.059,1.191,w-.01,.113,2.264,painted,.009)
        # Raised stock on both sides, with a recess below the pull.
        for s in [-1,1]:
            tx=x+s*(w*.5-.052)
            box(tx,-.126,1.192,.086,.038,2.242,painted,.006)
            box(tx-s*.042,-.137,1.196,.016,.047,2.213,edge)
        for z in (.124,1.184,2.243):
            box(x,-.125,z,w-.047,.039,.121,painted,.005)
        for z in (.658,1.721):
            glazed=z>1. and i in (0,1,4,7)
            h=.856 if z>1. else .82
            panel=w-.266
            box(x,-.136,z,panel+.05,.045,h+.055,iron,.012)
            box(x,-.156,z,panel,.022,h,glass if glazed else painted,.008)
            for side in [-1,1]:
                box(x+side*(panel*.5+.014),-.174,z,.031,.059,h+.049,edge,.004)
                box(x,-.175,z+side*(h*.5+.014),panel+.04,.059,.034,edge,.004)
            if glazed:
                for m in [-1,1]:
                    box(x+m*panel*.177,-.182,z,.025,.039,h,painted)
                box(x,-.182,z+.117,panel,.039,.029,edge)
            elif i in (0,3,6) and z<1.:
                for v in range(9):
                    box(x,-.17,.336+v*.047,panel*.671,.013,.018,'141c1b')
                    box(x,-.183,.351+v*.047,panel*.68,.032,.014,edge,rx=-.46)
            else:
                box(x,-.164,z,panel-.053,.027,h-.061,painted,.01)
                if i in (2,5):
                    box(x,-.172,z,panel*.75,.037,h*.756,painted,.016)
        for z in [.253,1.127,2.042]:
            hx=x-towards*(w*.5-.013)
            rod((hx,-.164,z-.079),(hx,-.164,z+.079),.021,iron)
            rod((hx,-.164,z+.067),(hx,-.164,z+.089),.023,brass)
        handle=x+towards*(w*.5-.083)
        box(handle,-.147,1.048,.074,.052,.356,iron,.011)
        for z in [.957,1.191]:
            rod((handle,-.136,z),(handle,-.235,z),.017,brass)
        rod((handle,-.237,.947),(handle,-.237,1.21),.023,brass if i%3 else alum)
        if j==0:
            rod((handle,-.174,.856),(handle,-.2,.856),.024,alum)
            box(handle,-.204,.857,.004,.016,.02,iron)
        if i in (2,3,5,6) and j==0:
            # Small weathered posting and a metal letter slot.
            box(x,-.213,1.66,.226,.003,.292,cord,ry=.074)
            for k in range(8):
                dx=rng.uniform(.08,.167)
                box(x-.074+dx*.5,-.216,1.74-.024*k,dx,.0015,.0035,iron,.0,ry=.074)
            box(x+.006,-.218,1.79,.063,.002,.032,'b8ab8a',.0,ry=.128)
            box(x,-.188,1.382,.307,.056,.079,iron,.003)
            box(x,-.219,1.397,.289,.025,.047,brass,.005,rx=-.278)
        if i in (1,5):
            for d in range(6):
                box(x+(d-2.5)*w*.103,-.18,.653,.006,.005,.578,'493929',.001)
        if i in (0,2,4,6):
            # A skim of paint remains at the kicked edges of the leaf.
            for m in range(41):
                u=rng.uniform(-.429,.429)
                stain=rng.choice(['4b4039','665348','635a51','757166'])
                z=.069+.066*rng.random()**3
                box(x+u*w,-.148,z,.025*rng.uniform(.27,1.8),.003,.003+rng.random()*.006,stain,.0,ry=rng.uniform(-.23,.23))
        if i%2:
            box(x,-.154,.137,w-.046,.017,.149,iron)
            for m in [-1,1]:
                screw=x+m*(w*.5-.047)
                rod((screw,-.151,.185),(screw,-.167,.185),.009,alum)


for index in ids:
    for ob in list(scene.objects):
        bpy.data.objects.remove(ob,do_unlink=True)
    for bank in (bpy.data.meshes,bpy.data.lights,bpy.data.cameras):
        for data in list(bank):
            if data.users == 0:
                bank.remove(data)
    rng = Random(21659 + 199*index)
    scene.world = bpy.data.worlds.new('overcast')
    scene.world.color = (.037,.051,.072) if index < 8 else (.31,.34,.38)
    if index < 8:
        room(index)
    else:
        entrance(index-8)
    dest = out/('flat_%02d.png' % index)
    scene.render.filepath = str(dest)
    bpy.ops.render.render(write_still=True)
    print('PASS',dest.name,len(scene.objects),dest.stat().st_size, flush=True)
