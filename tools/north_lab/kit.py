# New carry and pump meshes, in metres. Local pivots are used by both camera rigs.
from mathutils import Euler
bpy.ops.wm.read_factory_settings(use_empty=True)
mats={}
for key,hexcode in dict(iron="404445",edge="96988d",chrome="b8b8ab",dark="242829",paint="1f625a",brass="a27a45",rubber="3c2925",red="a44530",amber="ca8846",wool="6e4835",linen="e3c595",bottle="536f41",water="568299",blue="315478",army="737357").items():
    m=bpy.data.materials.new(key);c=tuple((int(hexcode[i:i+2],16)/255)**2.2 for i in (0,2,4))
    m.diffuse_color=(*c,1);m.use_nodes=True
    s=m.node_tree.nodes['Principled BSDF'];s.inputs['Base Color'].default_value=(*c,1);s.inputs['Roughness'].default_value=.73
    mats[key]=m
parts=[]
def part(key,pts,faces):
    mesh=bpy.data.meshes.new(key);mesh.from_pydata(pts,[],faces);mesh.update()
    o=bpy.data.objects.new(key,mesh);o.data.materials.append(mats[key]);bpy.context.collection.objects.link(o);parts.append(o)
    return o
def ring(key,rings,x=0,y=0,n=10,ratio=1):
    pts=[(x+r*cos((i+.5)*2*pi/n),y+r*ratio*sin((i+.5)*2*pi/n),z) for z,r in rings for i in range(n)]
    fs=[list(reversed(range(n)))]
    for j in range(1,len(rings)):
        for i in range(n):
            a=(j-1)*n+i;b=(j-1)*n+(i+1)%n
            fs.append((a,b,b+n,a+n))
    fs.append(list(range(len(pts)-n,len(pts))))
    return part(key,pts,fs)
def stick(key,a,b,r,n=8):
    vec=V(b)-V(a)
    result=ring(key,[(0,r),(vec.length,r)],n=n)
    result.data.transform(M.Translation(V(a))@V((0,0,1)).rotation_difference(vec).to_matrix().to_4x4())
def cube(key,p,size):
    x,y,z=(s/2 for s in size)
    part(key,[V(p)+V((a,b,c)) for c in [-z,z] for a,b in [(-x,-y),(x,-y),(x,y),(-x,y)]],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
def finish(name):
    emit(name,parts)
    for o in parts:
        o.hide_set(True);o.hide_render=True
        o.name=name+'_'+o.name
        o.location={'lever':(-.224,0,1.127),'pump':(0,0,0),'cap':(.59,0,0),'opener':(1,0,0),'pet':(.42,0,0),'glass':(.82,0,0),'flask':(.28,0,0),'apple':(1.21,0,0),'pear':(1.35,0,0),'plum':(1.46,0,0),'prune':(1.55,0,0),'scissors':(1.84,0,0),'sticks':(2.27,0,0),'lighter':(2.68,0,0),'flip':(2.78,0,0),'haircrop':(3,0,0),'hairbob':(3.32,0,0),'hairtail':(3.67,0,0),'beard':(4,0,0)}[name]
    parts.clear()
for name,c,ratio in [('glass','bottle',1.),('pet','water',1.),('flask','army',.64)]:
    rad=.067 if name=='flask' else .043
    ring(c,[(0,rad*.88),(.012,rad),(.145,rad),(.175,rad*.94),(.202,.023),(.25,.019),(.256,.023),(.266,.023)],ratio=ratio)
    if name=='flask':
        for z in [.044,.132]:ring('rubber',[(z,rad+.003),(z+.011,rad+.003)],ratio=ratio)
        ring('dark',[(.211,.024),(.252,.024)])
    else:
        ring('linen',[(.048,.0436),(.126,.0436)])
        ring('red' if name=='glass' else 'blue',[(.066,.044),(.111,.044)])
        ring('linen',[(.080,.0445),(.087,.0445)])
        if name=='pet':
            for z in [.022,.036,.144,.159]:ring('edge',[(z,.043),(z+.005,.0435),(z+.009,.042)])
    ring('dark',[(.2665,.016),(.267,.016)])
    finish(name)
ring('wool',[(0,.107),(.083,.114),(.121,.094),(.15,.062),(.171,.024)],ratio=1.16,n=12)
ring('amber',[(.008,.111),(.021,.118),(.058,.119),(.066,.115)],ratio=1.15,n=12)
ring('linen',[(.035,.120),(.041,.120)],ratio=1.15,n=12)
cube('rubber',(0,-.133,.033),(.042,.012,.041));cube('linen',(0,-.141,.033),(.022,.006,.015))
finish('cap')
# Handwheel can opener. Wheel at the origin and the two handles along X.
for y in [-.011,.011]:
    stick('edge',(0,0,.022),(.084,y,.02),.007)
    stick('red',(.045,y,.02),(.154,y,.024),.011)
stick('iron',(0,0,0),(0,0,.037),.019,12)
stick('chrome',(0,0,.037),(0,0,.061),.007)
stick('dark',(-.028,0,.061),(.028,0,.061),.009)
finish('opener')
# Pump manifold. Blue-green cast iron with painted flanges and exposed bolts.
ring('iron',[(0,.218),(.061,.218),(.087,.152),(.144,.137)])
ring('paint',[(.1,.138),(.24,.118),(.72,.102),(.81,.138),(1.07,.138),(1.168,.115),(1.202,.078)])
for z,r in [(.134,.15),(.183,.14),(.69,.121),(.823,.148),(1.069,.148),(1.142,.141)]:
    ring('iron',[(z,r),(z+.033,r)])
    ring('brass',[(z+.026,r+.002),(z+.032,r+.002)])
for i in range(8):
    a=i*pi/4;ring('edge',[(.06,.018),(.093,.018)],.175*cos(a),.175*sin(a),6)
stick('paint',(.041,0,.945),(.264,-.246,.945),.047)
stick('brass',(.264,-.246,.967),(.264,-.246,.853),.038)
stick('iron',(.264,-.246,.876),(.264,-.246,.85),.044)
stick('brass',(-.244,0,1.127),(.16,0,1.127),.041)
stick('iron',(-.25,0,1.127),(-.196,0,1.127),.064)
cube('brass',(0,-.13,.905),(.106,.021,.092))
finish('pump')
stick('iron',(0,0,0),(0,-.201,.057),.029)
stick('iron',(0,-.201,.057),(0,-.395,0),.025)
stick('rubber',(-.042,-.394,0),(.135,-.394,0),.032)
stick('brass',(.129,-.394,0),(.146,-.394,0),.036)
finish('lever')
for name,c in [('apple','red'),('pear','army'),('plum','blue'),('prune','rubber')]:
    ring(c,[(0,.016),(.012,.035),(.037,.044),(.055,.041),(.076,.031 if name!='pear' else .019),(.081,.012)])
    stick('rubber',(0,0,.077),(.006,0,.091),.0025)
    stick('army',(.004,0,.085),(.021,.005,.092),.005)
    finish(name)
for x in [-1,1]:
    stick('edge',(-x*.014,0,0),(x*.016,0,.114),.006)
    for i in range(8):
        pts=[(x*.019+.015*cos(j*pi/4),0,.126+.023*sin(j*pi/4)) for j in [i,i+1]]
        stick('red',*pts,.004)
stick('brass',(0,-.01,.073),(0,.01,.073),.005)
finish('scissors')
stick('wool',(-.287,0,0),(.056,0,.042),.022)
stick('rubber',(.056,0,.042),(.293,.004,.037),.019)
stick('wool',(.043,0,.045),(.14,0,.102),.01)
finish('sticks')
for key in ['lighter','flip']:
    w=.032 if key=='lighter' else .045
    cube('red' if key=='lighter' else 'iron',(0,0,.031),(w,.021,.062))
    cube('chrome' if key=='lighter' else 'brass',(0,0,.071),(w,.021,.019))
    finish(key)
for style in ['haircrop','hairbob','hairtail']:
    ring('rubber',[(.115,.093),(.163,.103),(.206,.086),(.237,.054),(.248,.037)],0,.018,12,1.29)
    if style=='hairbob':
        for sign in [-1,1]:
            ring('rubber',[(-.042,.014),(.054,.028),(.147,.028),(.179,.018)],sign*.086,.01,7,3.68)
        ring('rubber',[(-.028,.084),(.111,.096),(.191,.078)],0,.086,9,.62)
    if style=='hairtail':
        stick('rubber',(0,.101,.136),(0,.202,.028),.055,8)
        stick('rubber',(0,.202,.028),(0,.203,-.117),.042,7)
        stick('amber',(0,.14,.099),(0,.155,.081),.057,8)
    finish(style)
# Clumps follow the jaw and leave the mouth uncovered.
for i in range(-5,6):
    q=abs(i)/5
    cy=-.118+.061*q*q
    z0=-.052+.071*q*q+.006*sin(i*4)
    ring('rubber' if i%3 else 'wool',[(z0,.005),(z0+.029,.017),(.026+.044*q*q,.016)],i*.012,cy,6,1.45)
finish('beard')
for o in bpy.context.scene.objects:o.hide_set(False);o.hide_render=False
for i,o in enumerate(bpy.context.scene.objects):
    if o.type=='MESH':o.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(Path('source/Kit.blend').resolve()),compress=True)
