"""North coast. Bake the herbarium from folded ribbons, veins and bracts.

Blender 5 --background --factory-startup --disable-autoexec --python
pipeline/herbarium.py -- [harvest] [draft] [cpu]. Needs an empty NORTH_QA_PROOF.
The two raw passes are colour indices and leaf-space tangent directions.
All distances, seeds and plants here belong to the north_lab study.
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
farm = 'harvest' in args
rows = 2 if farm else 3
basename = 'harvest' if farm else 'sward'
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 3 if draft else 12
scene.cycles.max_bounces = 0
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = False
scene.cycles.use_animated_seed = False
scene.cycles.pixel_filter_type = 'BOX'
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.color_depth = '8'
scene.render.resolution_percentage = 100
scene.render.resolution_x = 1536 if draft else 4096
scene.render.resolution_y = scene.render.resolution_x*rows//4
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
cam.ortho_scale = 4.
scene.camera = bpy.data.objects.new('Lens',cam)
scene.collection.objects.link(scene.camera)
scene.camera.location=(2.,rows*.5,3.)
scene.camera.rotation_euler=(0.,0.,0.)

ink = bpy.data.materials.new("Directional encoding")
if bpy.app.version<(5,0,0):ink.use_nodes = True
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

vertices=[]
faces=[]
pig=array('f')
veins=array('f')
def sat(a):return min(.999,max(.001,a))

def vertex(v,n,tone,straw,accent=0.):
    if n.z<0:n=-n
    vertices.append(tuple(v))
    pig.extend((sat(tone),sat(straw),sat(accent),1.))
    veins.extend((.5+n.x*.49,.5-n.y*.49,.5+.49*n.z,1.))
    return len(vertices)-1

def sample(a,b,bow,t):
    return a+(b-a)*t+bow*(4*t*(1-t))

def ribbon(a,b,bow,w,tone,dry=.0,bud=.0,style='strap',steps=7):
    # Each side of a fold has a separate shading normal. Nodding stalks
    # turn around their axis so repetition does not produce bars of light.
    bias=rng.uniform(-.67,.67)
    twist=rng.uniform(-1.1,1.1)
    fold=rng.uniform(.16,.57)
    if style=='spike':fold*=.6
    vary=rng.uniform(.73,1.2)
    mark=rng.uniform(.74,1.3)
    last=[]
    for i in range(steps+1):
        t=i/steps
        v=sample(a,b,bow,t)
        e=(b-a+4*bow*(1-2*t)).normalized()
        transverse=e.cross(Z).normalized()
        up=transverse.cross(e).normalized()
        theta=bias+twist*t
        side=transverse*cos(theta)+up*sin(theta)
        lip=side.cross(e).normalized()
        edge=sqrt(max(0.,sin(pi*t)))
        shade=(.54+t*.64)*vary
        m=(.584+.43*edge)*(1.-t**2.23)*w
        if style=='stalk':
            m=w*(1.-.411*t)
            shade=.67+.41*t
        if style in ('spike','ray'):
            m=w*(.058+.941*edge**1.14)*(.66+.59*t)
            shade=.67+.34*t
        if style=='leaf':
            m=w*edge**1.4*(1.04+.12*sin(t*12.4*pi+twist))
            shade=.671+.268*edge+.19*t
        if style=='fern':
            m=w*edge**.79*(1.47-.8*t)
            shade=.731+.381*t
        if style=='dot':
            m=w*edge**.88
            shade=.82+.18*edge
        pair=[]
        for s in (-1.,1.):
            outer=v+side*(s*m)-lip*m*fold
            nn=(lip+side*fold*s).normalized()
            k=tone*shade*(.89+.192*nn.z)
            x=vertex(v,nn,k*(1.089 if style!='leaf' else 1.268),dry,bud)
            y=vertex(outer,nn,k*(.881 if s>0 else .967),dry*mark,bud)
            if i:
                j=0 if s<0 else 2
                faces.append((last[j],last[j+1],y,x))
            pair.extend((x,y))
        last=pair

def spike(a,drift,big=False):
    h=rng.uniform(.118,.186) if big else rng.uniform(.068,.132)
    direction=(Y+X*drift).normalized()
    tip=a+h*direction
    ribbon(a,tip,.018*Y,.0022,.83,.81,steps=4)
    pairs=24 if big else 15
    for i in range(pairs):
        t=i/pairs
        u=sample(a,tip,.018*Y,t)
        s=1. if i%2 else -1.
        br=(X*direction.y-Y*direction.x)*s+rng.uniform(-.83,.819)*Z
        arm=(.046 if big else .021)*(.71+.41*sin(t*pi))*rng.uniform(.71,1.26)*(1.-.38*t)
        w=(br*rng.uniform(.31,.96)+direction*rng.uniform(.23,1.27)).normalized()
        tone=rng.uniform(.632,.93)
        q=u+w*arm
        ribbon(u,q,br*.0015,(.005 if big else .0038)*rng.uniform(.72,1.28),tone,.88,.0,'spike',4)
        if not i%3:ribbon(q,q+direction*.021,Z*.002,.0011,.827,.91,.0,'strap',3)

def rosette(c,r,e,kind):
    axis=(X+rng.uniform(-.621,.621)*Y).normalized()
    cross=axis.cross(e).normalized()
    if abs(cross.z)>.85:cross=(Y+.56*Z).normalized()
    rays=13 if kind==4 else (7 if kind==6 else 22)
    for i in range(rays):
        v=axis*cos(i*2.4)+cross*sin(i*2.4)
        ribbon(c,c+r*v*rng.uniform(.78,1.17)+e*r*.27,-e*r*.149,.2*r,.984,.07,.93,'ray',5)
    n=7 if kind!=11 else 13
    for j in range(n):
        q=c+e*(.219*r)+r*(axis*cos(j*2.4)+cross*sin(j*2.4))*.078*sqrt(j)
        ribbon(q-X*.144*r,q+X*.152*r,e*.07*r,.117*r,.99,.982,.67,'dot',5)

def forbs(x,kind,n):
    a=V((x,.046,rng.uniform(-.14,.11)))
    b=a+Y*rng.uniform(.424,.79)+X*rng.uniform(-.153,.14)
    if kind==6:b.y*=.763
    if kind==11:b.y*=.762
    bend=X*rng.uniform(-.11,.117)+Y*.035
    ribbon(a,b,bend,.004,.56,.253,.0,'stalk',9)
    for j in range(7 if kind in (6,11) else 4):
        t=.122+j*(.089 if kind in (6,11) else .13)
        at=sample(a,b,bend,t)
        length=rng.uniform(.078,.151)*(1.-t*.61)
        direction=X*(1. if j%2 else -1.)
        if kind==11:length*=1.68
        dest=at+direction*length+Y*.032
        ribbon(at,dest,Y*length*.42,length*(.232 if kind in (6,11) else .124),.621,.054,.0,'leaf',13)
    e=(Z+Y*rng.uniform(-.22,1.14)).normalized()
    if kind in (4,11):
        rosette(b,rng.uniform(.019,.041 if kind==4 else .054),e,kind)
    else:
        for j in range(6 if kind==5 else 10):
            p=sample(a,b,bend,rng.uniform(.67,.91))
            tip=b+X*rng.uniform(-.056,.058)+Y*rng.uniform(-.037,.012)
            ribbon(p,tip,Y*.017,.0024,.56,.21,.0,'stalk',4)
            rosette(tip,rng.uniform(.011,.021),e,kind)

def fern(x,stretch):
    a=V((x,.045,rng.uniform(-.165,.14)))
    b=a+Y*rng.uniform(.371,.741)+X*stretch
    bend=Y*.186-X*(.116*stretch)
    ribbon(a,b,bend,.005,.576,.144,.0,'stalk',18)
    size=rng.uniform(.091,.144)
    for j in range(24):
        t=.18+j*.034
        at=sample(a,b,bend,t)
        along=(b-a+4.*bend*(1.-2.*t)).normalized()
        normal=(along.cross(Z)+Z*sin(j*3.7)*.517).normalized()*(1 if j%2==1 else -1)
        width=size*(.87+.43*sin(t*4.9))*(1.-t**2.1)
        tip=at+normal*width+along*width*.451
        arch=Y*width*.24
        ribbon(at,tip,arch,width*.09,.567,.0,.0,'fern',6)
        for k in range(8):
            p=sample(at,tip,arch,.16+.071*k)
            end=p+width*(normal*.268+along*(.216 if k%2 else -.213))
            ribbon(p,end,Y*.001,width*.047,.631,.016,.0,'fern',4)

def stand(kind):
    # Self-sown hummocks. Secondary shoots fan out from the crown,
    # leaving the bottom corners transparent for slopes.
    dense=[124,107,81,101,52,64,45,17,94,55,108,40][kind]
    for j in range(dense):
        s=rng.uniform(-.39,.39)
        tall=1.-abs(s*1.75)
        heel=V((.5+s*.795,rng.uniform(.027,.11),rng.uniform(-.171,.128)))
        if kind in (0,3,10):scale=.954
        elif kind in (1,8):scale=1.067
        else:scale=.631
        reach=scale*rng.uniform(.24,.8)*(.642+.536*tall)
        dx=.442*s+rng.uniform(-.198,.198)
        tip=heel+X*dx+Y*reach+Z*rng.uniform(-.078,.077)
        if j%6==0:
            reach*=.573
            dx*=1.51
        arch=Y*rng.uniform(.031,.214)*scale-X*dx*rng.uniform(.074,.488)
        if kind in (1,3,10,0,6) and j%4==0:
            tip.y*=.48
            arch*=1.43
        width=rng.uniform(.0039,.0108)
        if kind in (3,8,10):width*=1.29
        dry=.08+rng.random()*.16 if j%9 else .592+rng.random()*.353
        tone=rng.uniform(.464,.913)*(.843+heel.z*.854)
        ribbon(heel,tip,arch,width,tone,dry)
    if kind in (2,8,9):
        for j in range(14 if kind==2 else 9):
            a=V((rng.uniform(.295,.695),.047,rng.uniform(-.128,.136)))
            h=rng.uniform(.416,.818)
            u=rng.uniform(-.22,.245)
            b=a+Y*h+X*u
            bend=X*rng.uniform(-.066,.036)+Y*rng.uniform(-.074,.074)
            ribbon(a,b,bend,.0036,.761,rng.uniform(.21,.685),0.,'stalk')
            spike(b,1.7*u+rng.uniform(-.41,.47),kind==9)
    if kind in (4,5,6,11):
        for j in range(7 if kind in (4,6) else 4):
            forbs(.238+.549*(j+rng.random())/(7 if kind in (4,6) else 4),kind,j)
    if kind==7:
        for j in range(4):
            fern(.446+rng.random()*.115,(j-1.5)*rng.uniform(.26,.357))

def crown(origin,n):
    # Folded petals around a raised disk. The atlas records only the
    # shadowing, vascular detail and masks. Hue varies over the hillside.
    count=[24,6,18,8][n]
    length=[.431,.411,.405,.412][n]
    base=[.076,.026,.073,.048][n]
    angle=rng.random()*2*pi
    for j in range(count):
        z0=.013*(j%2)-.006*(j//count)
        t0=angle+j*2*pi/count+rng.uniform(-.073,.073)
        radial=V((cos(t0),sin(t0),0.))
        across=V((-sin(t0),cos(t0),0.))
        stretch=length*rng.uniform(.879,1.079)
        width=[.043,.225,.082,.149][n]*rng.uniform(.878,1.146)
        tilt=rng.uniform(-.163,.123)
        value=rng.uniform(.668,.897)
        phase=rng.uniform(.0,pi)
        side=1. if j%2 else -1.
        z=origin+Z*z0
        stack=[]
        for a in range(21):
            t=a/20.
            row=[]
            bell=sin(t*pi*.842)**[.58,.91,.87,.883][n]*(.672+.48*t)
            if n==1:bell=sin(t*pi*.684)**.93*(.567+.718*t)
            for k in range(17):
                s=k/8.-1.
                edge=1.-abs(s)
                notch=.018*(cos(16.*s+phase)+.247*sin(36.*s-phase))*(.5+.5*edge)
                lg=base+(.981*stretch-base)*t+t**5*(notch-s*s*[.038,.082,.038,.079][n])
                line=sin(s*18.8+phase+.267*cos(t*7.721))
                fray=t**3*(.67+.33*sin(4.91*phase))
                h=tilt*t+.019*line*t+.181*s*s*bell-.127*fray+.043*t*sin(1.+s*6.125)
                p=z+radial*lg+across*(s*width*bell+.018*side*t*t)+Z*h*.514
                q=(Z+across*(-.39*s-.24*cos(18.8*s+phase))+.39*t*radial).normalized()
                shade=(.638+.322*t+.098*abs(s)+.053*line+.057*cos(38.*s))*value
                if n==1 and t<.284:shade*=.12+2.36*t
                row.append(vertex(p,q,shade,.43*abs(line),0.))
                if a and k:faces.append((stack[k-1],stack[k],row[k],row[k-1]))
            stack=row
    disk=[.101,.087,.127,.079][n]
    for i in range(187):
        t=2.3999632*i
        r=sqrt((i+.3)/187.)
        v=V((cos(t),sin(t),0.))
        base=origin+v*r*disk+Z*(.127-.028*r*r)
        lng=rng.uniform(.0072,.0141)
        e=v.cross(Z)
        ribbon(base-e*lng,base+e*lng,.003*v,.012,rng.uniform(.58,.99),.78,.95,'dot',4)
        if i>136:
            ribbon(base,base+v*.039,Z*.019,.0034,.792,.758,.99,'stalk',4)

def paddy(var):
    for j in range(86):
        distance=rng.uniform(-.43,.43)
        center=V((.5+distance*.44,rng.uniform(.028,.051),rng.uniform(-.176,.181)))
        bend=distance*.412+rng.uniform(-.241,.247)
        h=rng.uniform(.325,.898)*(1.23-abs(distance))
        if j%5==0:h*=.59
        tip=center+Y*h+X*bend
        arch=Y*rng.uniform(.03,.23)-X*bend*rng.uniform(.211,.447)
        ribbon(center,tip,arch,rng.uniform(.0033,.0104),rng.uniform(.52,.84),rng.uniform(.018,.17)+(.63 if j%13==0 else .0))
    # Narrow upright blades and last season's drying tips.
    for i in range(7+var):
        stem=V((rng.uniform(.387,.672),.039,rng.uniform(-.102,.078)))
        tip=stem+Y*rng.uniform(.674,.897)+X*rng.uniform(-.143,.126)
        bow=X*rng.uniform(-.076,.03)+Y*rng.uniform(.023,.071)
        ribbon(stem,tip,bow,.0039,.612,.19,0.,'stalk')
        for k in range(4):
            at=sample(stem,tip,bow,k*.107+.423)
            d=1. if k%2 else -1.
            d*=rng.uniform(.115,.263)
            ribbon(at,at+X*d+Y*rng.uniform(.056,.252),Y*.141-X*.367*d,.0092,.752,.083,0.,'strap',9)

def panicle(var):
    # Local +Y rises out of the leaf sheath, then bows towards the ground.
    # Individual paired spikelets sit on progressively shorter laterals.
    stem=V((.463,.055,.0))
    for k in range(4):
        kx=(k-1.5)/1.5
        a=stem+X*(.033*kx)+Z*rng.uniform(-.154,.1)
        tip=V((.5+kx*.423,.491+rng.uniform(-.093,.191),.043*kx))
        crest=Y*rng.uniform(.236,.389)-X*kx*.108
        ribbon(a,tip,crest,.0096,.776,.759,0.,'stalk',17)
        for j in range(10):
            t=.448+.519*j/10
            at=sample(a,tip,crest,t)
            orientation=(tip-a+4.*crest*(1.-2.*t)).normalized()
            normal=orientation.cross(Z)*(-1 if j%2 else 1)
            arm=(orientation*.69+normal*rng.uniform(.182,.593)-Y*(.68+.12*var)).normalized()
            u=Y*.023+normal*.034
            toe=at+arm*rng.uniform(.141,.271)*(1.21-.491*t)
            ribbon(at,toe,u,.0033,.717,.72,.0,'stalk',6)
            for n in range(4):
                v=sample(at,toe,u,.183+.243*n)
                f=arm+normal*(-.582 if n%2 else .582)
                rib=f*(.037+rng.random()*.016)
                ribbon(v,v+rib,normal*.006,.0104,rng.uniform(.421,.943),.79,.0,'spike',7)
                ribbon(v+rib,v+rib*1.38,Y*.003,.0016,.777,.81,.0,'strap',3)

def harvest(i):
    if i<4:crown(V((.5,.5,.0)),i)
    elif i<6:paddy(i-4)
    else:panicle(i-6)

for i in range(4*rows):
    rng=Random(6031+i*751)
    start=len(vertices)
    if farm:harvest(i)
    else:stand(i)
    points=vertices[start:]
    lo=min(p[0] for p in points)
    hi=max(p[0] for p in points)
    top=max(p[1] for p in points)
    for j,(x,y,z) in enumerate(points):
        vertices[start+j]=(i%4+.024+.952*(x-lo)/(hi-lo),rows-1-i//4+.952*y/top,z)
        if farm and i<4:
            vertices[start+j]=(i%4+.5+(x-.5)*.932,1.5+(y-.5)*.932,z)
    print('PANEL',i,len(points),flush=True)

mesh=bpy.data.meshes.new('Orchard floor, wood sorrel and salt marsh')
mesh.from_pydata(vertices,[],faces)
for label,raw in [('sap',pig),('ribs',veins)]:
    attr=mesh.color_attributes.new(label,type='FLOAT_COLOR',domain='POINT')
    attr.data.foreach_set('color',raw)
mesh.update()
obj=bpy.data.objects.new('Herbarium',mesh)
obj.data.materials.append(ink)
scene.collection.objects.link(obj)
for label in ('sap','ribs'):
    paint.attribute_name=label
    scene.render.filepath=str(out/(basename+'_'+label+'.png'))
    bpy.ops.render.render(write_still=True)
    print('PASS',label,len(faces),flush=True)
