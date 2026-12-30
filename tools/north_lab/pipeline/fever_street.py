"""Street silhouettes. Run from the isolated review root as in fever_mesh.py.

The visible pleats and wrap hem are skinned, with the same hip, knee and
ankle locations for the casualty and the looted garment. All dimensions
derive from the North Shore fittings. No files from other games are used.
"""
import numpy as np
from fever_mesh import (Source, edit, pack, norm, binary, combine, ramp, hair,
                        wardrobe, palms, smooth_normals, partition, Reduce)

def powered(v, power):
    return np.sign(v)*abs(v)**power

def drape(base, female, cut, tier):
    # Spaced knife pleats, a bias-cut wool wrap and a narrow zip skirt.
    # The ankle-to-waist surface remains closed under each garment.
    count=[[64,32,16],[44,24,14],[36,20,12]][cut][tier]
    angle=np.arange(count)*2*np.pi/count
    s=np.sin(angle);c=np.cos(angle)
    rim=(.682,.653,.713)[cut]
    bottom=(.259,.248,.226)[cut]
    verts=[];index=[];uv=[]
    for i,h in enumerate(([0.,.022,.074,.214,.397,.538,.736,.89,1.],
                          [0.,.057,.321,.732,1.],[0.,.393,.71,1.])[tier]):
        # A double turned hem and shallow compression beneath the
        # waistband. The folds soften as they run up to the darts.
        y=rim+(1.028-rim)*h
        gather=1.-ramp(.35,.965,h)
        scallop=(np.cos(16.*angle+.18)*.010 if cut==0 and tier<2
                 else np.sin(6.*angle-.4)*.004 if cut==1 else np.sin(5.*angle+.3)*.002)
        drift=.0024*np.sin(3.*angle+y*13.)+.0019*np.cos(9.*angle)
        fold=(scallop+drift)*gather
        lip=.0019 if h in (.022,.057) else .0
        waist=ramp(.88,1.03,y)
        wide=np.interp(y,[rim,.828,.942,1.028],[bottom,.22,.194,.145])
        deep=np.interp(y,[rim,.795,.892,.978,1.028],[.173 if cut!=2 else .156,.147,.141,.115,.083])
        sx=wide*(1. if female else 1.04)
        sz=deep*(1. if female else 1.065)
        x=powered(s,.79)*(sx+fold+lip)
        z=powered(c,.82)*(sz+fold+lip)-.042-waist*.017
        z-=.016*(1.-ramp(-.3,.74,c))*np.exp(-((y-.881)/.066)**2)
        fall=(.003*np.cos(16.*angle) if cut==0 else .032*s+.009*np.sin(angle*3.+.6) if cut==1 else .007*np.sin(angle+.21))
        row=y+(fall+.004*np.sin(5.*angle+.4))*gather
        if cut==2:row+=.018*ramp(.82,.97,c)*ramp(.03,.17,s)*gather
        verts.extend(np.stack([x,row,z],1))
        uv.extend(np.stack([s*.5+.5,np.full(count,h)],1))
        if i:
            for j in range(count):
                u=(i-1)*count+j;v=(i-1)*count+(j+1)%count
                index.extend([[u,v,v+count],[u,v+count,u+count]])
    p=np.asarray(verts,'f'); ix=np.asarray(index,'i')
    x,y,z=p.T
    # Keep the front gathered around the two thighs during a lunge.
    # Both inner seams move together. The two outer panels follow the
    # respective leg rather than sliding off the pelvis in a wide stance.
    grip=(1.-ramp(.822,1.045,y))*(.91+.073*ramp(-.095,.02,z))
    left=ramp(-.096,.096,x)
    spine=ramp(.962,1.084,y)*.72
    w=np.stack([grip*left,grip*(1.-left),(1.-grip)*(1.-spine),(1.-grip)*spine],1)
    j=np.tile([base.joints().index(n) for n in ['thigh_l','thigh_r','pelvis','spine_01']],(len(p),1))
    mesh=pack(p,smooth_normals(p,ix),np.asarray(uv),ix,18,j,w)
    mesh['COLOR_0'][:,2]=0.
    return mesh

def jersey(base, female, knee):
    # Skin-tight fabric follows the calf, patella, tendon and ankle
    # underneath the straight denim pattern. Preserve all hip weights.
    a=base.part['Denim']
    p,n=edit(base,a,[.08 if female else 0.,-.13,.0])
    u=np.sign(p[:,0])
    x,y,z=p.copy().T
    anchors=[.116,.146,.183,.247,.296,.359,.411,.468,.495,.526,.582,.665,.753,.826]
    cx=np.interp(y,anchors,[.173,.171,.168,.164,.159,.155,.149,.14,.135,.132,.127,.119,.113,.106])
    cz=np.interp(y,anchors,[-.088,-.084,-.083,-.084,-.082,-.079,-.07,-.051,-.04,-.034,-.029,-.027,-.039,-.044])
    if not female:cx-=.005
    # Radial fit retains the source knee bend and sculpted creases.
    narrowing=np.interp(y,anchors,[.658,.64,.645,.715,.855,.918,.901,.854,.90,.919,.924,.95,.967,1.])
    if not female:narrowing+=.035
    calf=ramp(.109,.236,y)*(1.-ramp(.379,.493,y))
    fit=(1.-ramp(.701,.831,y))
    p[:,0]=x-(x-u*cx)*(1.-narrowing)*fit
    p[:,2]=z-(z-cz)*(1.-narrowing*.994)*fit
    p[:,2]-=.006*calf*(1.-ramp(-.122,-.066,z))
    p[:,2]+=.005*np.exp(-((y-.496)/.035)**2)*ramp(-.046,-.004,z)
    p[:,0]+=.004*u*calf
    p[:,1]-=.012*(1.-ramp(.133,.169,y))
    ix=a['I']
    uv=a['TEXCOORD_0'].copy();uv[:,1]=(uv[:,1]*2048.-864.)/1184.
    part=pack(p,n,uv,ix,12,a['JOINTS_0'],a['WEIGHTS_0'])
    part['COLOR_0'][:,2]=0.
    return knee.add(part,[1456,732,322],lock=p[:,1]<.132)

def jacket(chunks, cut):
    # A cropped cross-zip, a thick ribbed jumper, and a bomber gathered
    # into a narrow waistband. Leave the hand, cuff and neck loops intact.
    a={k:v.copy() for k,v in chunks.items()}
    p=a['POSITION']
    x,y,z=p.copy().T
    waist=(1.-ramp(.967,1.16,y))*(1.-ramp(.211,.255,abs(x)))
    # Anchor the band above the hip. Do not let the folds in the old
    # overcoat thrust through the wrap during a stride. The last edge is
    # eased onto a fitted ellipse, independently of the sleeve vertices.
    radius=np.maximum(.001,((abs(x)/.178)**2.46+(abs(z+.059)/.123)**2.46)**(1./2.46))
    rim=1. if cut=='rib' else .997 if cut=='zip' else .977
    dest=rim+.104*np.clip((y-.864)/.244,0.,1.)**2
    if cut=='rib':dest-=.024
    if cut=='zip':dest+=.009*np.sin(x*14.)
    p[:,1]+=waist*(dest-y)
    f=1.068 if cut=='rib' else 1.084 if cut=='bomber' else 1.061
    ease=np.clip(f/radius,.809,1.177)
    p[:,0]+=x*waist*(ease-1.)
    p[:,2]+=(z+.059)*waist*(ease-1.)
    if cut=='bomber':
        drape=.086*np.exp(-((p[:,1]-1.086)/.064)**2)
        p[:,0]+=x*drape*(1.-ramp(.216,.317,abs(x)))
        p[:,2]+=(z+.061)*drape
    # Make the light break over large fabric rolls instead of faking all
    # volume with small, high-frequency noise.
    fold=np.sin(85.*p[:,1]+21.*x)*np.exp(-((p[:,1]-1.114)/.113)**2)
    p[:,2]+=.0024*fold*ramp(-.05,.041,z)
    # Keep authored split normals outside the tailored waist.
    mask=waist>.03
    a['NORMAL'][mask]=smooth_normals(p,a['I'])[mask]
    a['TEXCOORD_1']=p[:,:2].copy()
    a['COLOR_0'][:,3]=p[:,2]+.5
    return a

def assemble(female):
    m=Source('field_suit_mira' if female else 'field_suit_ilya')
    reducer=Reduce()
    tights=jersey(m,female,reducer)
    garments={}
    if female:
        layers=wardrobe(reducer,m,True,'outer')
        linen=wardrobe(reducer,m,True,'summer')
        haircuts={i:hair(reducer,m,True,i)[0] for i in [2,3,4,6,7,8,9]}
    reducer.run()
    hems={c:[drape(m,female,c,t) for t in range(3)] for c in range(3)}
    for c,rows in hems.items():garments['panel'+str(c)]=rows
    for c in range(4):
        outfit=combine([tights[0],hems[c][0]]) if c!=3 else tights[0]
        garments['citylegs'+str(c)]=[outfit]
    if female:
        for tag,parts in [('zip',layers),('bomber',layers),('rib',linen)]:
            body=[]
            for n in range(3):
                pieces=[jacket(parts[0][n],tag),tights[n]]+[p[n] for p in parts[2:]]
                body.append(combine([partition(combine(pieces)),palms(m,female,n)]))
            garments['city'+tag]=body
        for cut,parts in haircuts.items():garments['hair'+str(cut)]=parts
    for k,levels in garments.items():
        for mesh in levels:
            assert np.isfinite(mesh['NORMAL']).all(),k
        if female:print(k,*[len(mesh['I']) for mesh in levels])
    binary('city_'+('f' if female else 'm')+'.glb',m,garments)

if __name__=='__main__':
    assemble(False)
    assemble(True)
