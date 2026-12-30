"""Bake the North Shore infected into independent skinned LODs.

Run this file from the Godot lab with Python 3, NumPy, Node and the MIT
meshoptimizer 1.3.0 npm package. MESHOPT_SIMPLIFIER is the absolute path
to meshopt_simplifier.js. Output is restricted to NORTH_QA_PROOF.
The only mesh inputs are the CC0 fittings and original strand guides
already in res://art. See finishes/fever_fittings.txt for credits.
"""
import base64, copy, subprocess, zlib
import json, struct, math, os
import numpy as np
from pathlib import Path
root=Path.cwd()
class Source:
    def __init__(self,name):
        file=root/'art'/(name+'.glb')
        raw=file.read_bytes()
        size=struct.unpack_from('<I',raw,12)[0]
        self.d=json.loads(raw[20:20+size])
        self.blob=raw[28+size:]
        self.part={}
        for block in self.d['meshes']:
            for p in block['primitives']:
                label=self.d['materials'][p['material']]['name'] if 'material' in p else str(len(self.part))
                a={k:self.arr(i) for k,i in p['attributes'].items()}
                a['I']=self.arr(p['indices']).astype(np.uint32).reshape(-1,3)
                a['targets']=p.get('targets',[])
                self.part[label]=a
    def arr(self,ix):
        a=self.d['accessors'][ix];v=self.d['bufferViews'][a['bufferView']]
        tid={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        n={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']]
        off=v.get('byteOffset',0)+a.get('byteOffset',0)
        res=np.ndarray((a['count'],n),dtype=tid,buffer=self.blob,offset=off,strides=(v.get('byteStride',n*np.dtype(tid).itemsize),np.dtype(tid).itemsize)).copy()
        if a.get('normalized'):res=res.astype('f')/np.iinfo(tid).max
        return res
    def joints(self):
        return [self.d["nodes"][j]['name'] for j in self.d["skins"][0]['joints']]

out=Path(os.environ['NORTH_QA_PROOF']).resolve()
assert out.is_dir() and root.resolve() not in (out,*out.parents)
module=Path(os.environ['MESHOPT_SIMPLIFIER']).resolve().as_uri()

# A batch shares one WebAssembly instance. Attribute-aware endpoint collapse
# keeps each surviving source vertex's original UV, four joints and normal.
impl="""
import {MeshoptSimplifier as tool} from '%s';
import fs from 'node:fs';
await tool.ready;
const a=JSON.parse(fs.readFileSync(0,'utf8'));
const view=(s,t)=>{let b=Buffer.from(s,'base64');return new t(b.buffer,b.byteOffset,b.length/4)};
let result=[];
for(const row of a) {
 let [i,p,w,weights,locks,targets]=row;
 let idx=view(i,Uint32Array);
 let pos=view(p,Float32Array);
 let attr=view(w,Float32Array);
 let fixed=new Uint8Array(Buffer.from(locks,'base64'));
 let levels=[];
 for(let j=0;j<3;j++) {
  let nt=targets[j]*3;
  let next=idx;
  if(idx.length>nt) {
   const flags=['Sparse','RegularizeLight'];
   next=tool.simplifyWithAttributes(idx,pos,3,attr,weights.length,weights,j==0?fixed:null,nt,j==0?.057:1,flags)[0];
   if((next.length>nt*1.25||j==2&&next.length>nt*1.02)&&j>0)
    next=tool.simplifyWithAttributes(idx,pos,3,attr,weights.length,weights,null,nt,1,[...flags,'Permissive'])[0];
  }
  levels.push(Buffer.from(next.buffer,next.byteOffset,next.byteLength).toString('base64'));
 }
 result.push(levels);
}
process.stdout.write(JSON.stringify(result));
"""%module

def enc(a):
    return base64.b64encode(np.ascontiguousarray(a)).decode('ascii')

def norm(a):
    return a/np.maximum(1e-8,np.linalg.norm(a,axis=-1,keepdims=True))

def ramp(a,b,x):
    y=np.clip((x-a)/(b-a),0.,1.)
    return y*y*(3.-2.*y)

def combine(chunks):
    assert len(chunks)
    pieces=[];base=0
    for item in chunks:
        pieces.append(item['I']+base);base+=len(item['POSITION'])
    glued={key:np.concatenate([item[key] for item in chunks]) for key in chunks[0] if key!='I'}
    glued['I']=np.vstack(pieces)
    return glued

def subset(mesh,triangles):
    take,ix=np.unique(triangles.reshape(-1),return_inverse=True)
    out={name:arr[take] for name,arr in mesh.items() if name!='I'}
    out['I']=ix.astype('<u4').reshape(-1,3)
    return out

def mask(pos,kind,detail=.0):
    x,y,z=pos.T
    # Keep pose-invariant measurements for the material. Blood, fray and
    # reflector bands must follow the garment at every animation frame.
    return np.stack((np.zeros(len(x))+kind/63.,np.zeros(len(x))+detail,np.ones(len(x)),z+.5),-1)

def pack(p,n,uv,ix,group,joint,weight=None,detail=.0):
    p=np.asarray(p,dtype='f')
    if weight is None:
        weight=np.zeros((len(p),4),'f'); weight[:,0]=1.
        js=np.zeros((len(p),4),'<u2'); js[:,0]=joint
    else: js=np.asarray(joint,dtype='<u2')
    return {'POSITION':p,'NORMAL':norm(np.asarray(n,dtype='f')),'TEXCOORD_0':np.asarray(uv,'f'),
            'TEXCOORD_1':p[:,:2].copy(),'COLOR_0':mask(p,group,detail).astype('f'),
            'JOINTS_0':js,'WEIGHTS_0':np.asarray(weight,dtype='f'),'I':np.asarray(ix,dtype='<u4').reshape(-1,3)}

class Reduce:
    def __init__(self):
        self.data=[];self.jobs=[]

    def add(self,shape,targets,lock=None,extra=None,cost=(.024,.024,.024,.071,.071)):
        tri=shape['I'].astype('<u4');p=shape['POSITION'].astype('<f4')
        a=np.c_[shape['NORMAL'],shape['TEXCOORD_0']]
        if extra is not None:
            a=np.c_[a,extra];cost=(*cost,*([.074]*(a.shape[1]-len(cost))))
        if lock is None:lock=np.zeros(len(p),'u1')
        slot=[]
        self.data.append((shape,slot))
        self.jobs.append([enc(tri),enc(p),enc(a.astype('<f4')),cost,enc(lock.astype('u1')),targets])
        return slot

    def run(self):
        table=subprocess.run(['node','--input-type=module','-e',impl],input=json.dumps(self.jobs).encode(),stdout=subprocess.PIPE,check=True)
        levels=json.loads(table.stdout)
        for (raw,slot),projections in zip(self.data,levels,strict=True):
            for stream in projections:
                tris=np.frombuffer(base64.b64decode(stream),'<u4').reshape(-1,3)
                assert len(tris)>0
                if len(slot)==0 and np.ptp(raw['POSITION'],axis=0).max()>.03:
                    full=np.ptp(raw['POSITION'],axis=0)
                    small=np.ptp(raw['POSITION'][tris.ravel()],axis=0)
                    assert (small+.011>=full*.91).all(), (small,full)
                slot.append(subset(raw,tris))
        self.jobs=[];self.data=[]

def binary(destination,source,sections):
    d=source.d
    doc={'asset':{'version':'2.0','generator':'North Shore / infirmary'},'meshes':[{'name':'Patrol','primitives':[]}],
         'nodes':copy.deepcopy(d['nodes']),'scenes':d['scenes'],'scene':0,'skins':copy.deepcopy(d['skins']),
         'accessors':[],'bufferViews':[],'materials':[]}
    binary=bytearray()
    def write(a,kind,dtype,count=None):
        a=np.ascontiguousarray(a,dtype=dtype)
        size=a.shape[-1] if count is None else count
        view={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
        binary.extend(a.tobytes());binary.extend(b'\0'*(-len(binary)%4))
        desc={'bufferView':len(doc['bufferViews']),'componentType':kind,'count':a.size//size,
              'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[size]}
        if size==3:
            desc['min']=a.min(0).tolist();desc['max']=a.max(0).tolist()
        doc['bufferViews'].append(view);doc['accessors'].append(desc)
        return len(doc['accessors'])-1
    # A real jaw hinge, local to the animated skull. Existing bind indices
    # stay unchanged. Open the mouth by rotating the new joint in head space.
    skin=doc['skins'][0]
    ib=source.arr(skin['inverseBindMatrices'])
    pivot=np.eye(4);pivot[:3,3]=[0,1.615,-.064]
    head=source.joints().index('head')
    local=ib[head].reshape(4,4).T@pivot
    doc["nodes"][skin["joints"][head]].setdefault('children',[]).append(len(doc['nodes']))
    skin['joints'].append(len(doc['nodes']))
    doc['nodes'].append({'name':'mandible','matrix':local.T.ravel().tolist()})
    skin['inverseBindMatrices']=write(np.vstack((ib,np.linalg.inv(pivot).T.reshape(1,-1))),5126,'<f4')
    for title,arr in sections.items():
        for level,mesh in enumerate(arr):
            p=mesh['POSITION']
            assert len(p)<=65535 and mesh['I'].max()<len(p) and np.isfinite(p).all()
            assert np.max(abs(mesh['WEIGHTS_0'].sum(axis=1)-1))<.001
            assert mesh['JOINTS_0'].max()<len(skin['joints'])
            attrs={}
            for k,a in mesh.items():
                if k=='I':continue
                attrs[k]=write(a,5123,'<u2') if k=='JOINTS_0' else write(a,5126,'<f4')
            doc['meshes'][0]['primitives'].append({'attributes':attrs,'indices':write(mesh['I'],5123,'<u2',1),
                                                    'material':len(doc['materials'])})
            doc['materials'].append({'name':title+str(level)})
    doc['buffers']=[{'byteLength':len(binary)}]
    meta=bytearray(json.dumps(doc,separators=(',',':'),allow_nan=False).encode('utf8'))
    meta.extend(b' '*(-len(meta)%4))
    raw=struct.pack('<4sIIII',b'glTF',2,28+len(meta)+len(binary),len(meta),0x4E4F534A)+meta+struct.pack('<I4s',len(binary),b'BIN\0')+binary
    (out/destination).write_bytes(raw)

def smooth_normals(pos,tri):
    pts=pos[tri]
    vectors=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
    normals=np.zeros_like(pos)
    for i in range(3):np.add.at(normals,tri[:,i],vectors)
    return norm(normals)

def edit(src,raw,amounts):
    p=raw['POSITION'].copy();n=raw['NORMAL'].copy()
    for t,weight in zip(raw['targets'],amounts):
        if weight:
            p+=src.arr(t['POSITION'])*weight
            if 'NORMAL' in t:n+=src.arr(t['NORMAL'])*weight
    return p,norm(n)

def divide_lips(mesh,head,jaw):
    """Finish the mouth seam on each LOD separately, after reduction.
    New corners on both sides have identical positions, normals and UVs,
    but inherit different lower jaw weights. Blend out into both cheeks.
    """
    x,y,z=mesh['POSITION'].T
    gap=y-(1.5795-.0037*ramp(.006,.029,abs(x))+.0017*ramp(.01,.028,x))
    tris=mesh['I']
    depths=gap[tris]
    near=(z[tris].max(1)>.004)&(abs(x[tris]).min(1)<.029)
    cut=(depths.min(1)<0)&(depths.max(1)>=0)&near
    faces=tris[~cut].tolist()
    count=len(x);duplicate=[];edges={}
    for row in tris[cut]:
        row=row.tolist()
        for side in [0,1]:
            part=[]
            for k,idx in enumerate(row):
                end=row[(k+1)%3]
                if (gap[idx]<0)==side:part.append(idx)
                if (gap[idx]<0)!=(gap[end]<0):
                    key=(min(idx,end),max(idx,end),side)
                    if key not in edges:
                        edges[key]=count+len(duplicate)
                        duplicate.append(key)
                    part.append(edges[key])
            for i in range(1,len(part)-1):
                faces.append([part[0],part[i],part[i+1]])
    signs=(gap<0).astype(float)
    if duplicate:
        a,b,lower=np.asarray(duplicate).T
        w=(gap[a]/(gap[a]-gap[b]))[:,None]
        for k,v in mesh.items():
            if k=='I':continue
            new=v[a].copy() if k=='JOINTS_0' else (1.-w)*v[a]+w*v[b]
            mesh[k]=np.vstack((v,new))
        signs=np.r_[signs,lower]
        gap=np.r_[gap,np.zeros(len(lower))]
    x,y,z=mesh['POSITION'].T
    crease=(1.-ramp(.007,.026,abs(x)))*ramp(-.003,.015,z)
    # A little more mass near the jaw hinge. Do not stretch the neck.
    weight=(1.-ramp(-.018,.012,gap))*(1.-ramp(.031,.068,abs(x)))
    weight*=ramp(-.058,.006,z)*ramp(1.502,1.545,y)
    weight=(weight*(1.-crease)+signs*crease)*ramp(1.506,1.541,y)
    mesh['NORMAL']=norm(mesh['NORMAL'])
    mesh['JOINTS_0'][:,3]=jaw
    mesh['JOINTS_0'][:,0]=head
    wb=mesh['WEIGHTS_0']
    skull=wb[:,0]+wb[:,3]
    wb[:,3]=skull*weight
    wb[:,0]=skull-wb[:,3]
    mesh['COLOR_0'][:,1]=weight
    mesh['I']=np.array(faces,dtype='<u4')
    return mesh

def skull(baker,suit,name):
    raw=Source('visage_'+name);a=raw.part['0']
    sculpt={'ilya':(.34,.28,.12,-.36,.22),'chuan':(.65,.48,.34,-.17,.52),
            'mira':(.47,.31,.34,-.25,.24),'lan':(.24,.63,.17,-.47,.38)}
    p,n=edit(raw,a,sculpt[name])
    x,y,z=p.T
    kind=np.rint(a['COLOR_0'][:,2]*8).astype('i')
    face=ramp(-.057,.005,z)
    # Hollow both cheeks but keep the eye sockets with the eyes. One lid
    # pulls down, the other cheek and the mouth corner draw toward the ear.
    scar=np.exp(-((x-.041)/.022)**2-((y-1.61)/.028)**2)*face
    hollow=np.exp(-((abs(x)-.046)/.019)**2-((y-1.604)/.018)**2)*face
    mouth=np.exp(-(x/.029)**2-((y-1.581)/.018)**2)*face
    p[:,2]-=(.0052*hollow+.0019*scar)*(kind==0)
    p[:,1]-=.0036*scar
    p[:,0]+=mouth*.0012
    # Match the chest/neck seating of the current player rig.
    tuck=1.-ramp(1.373,1.491,y)
    p[:,2]-=(z+.078)*(.402+.062*ramp(-.094,-.009,z))*tuck
    p[:,0]*=1.-tuck*.178
    # Pin a narrow ring around the lips so the mouth opens with the bone.
    lip=1.5795-.0037*ramp(.006,.029,abs(x))+.0017*ramp(.01,.028,x)
    gap=y-lip
    chin=(1.-ramp(-.0014,.0014,gap))*ramp(-.068,.005,z)*(1.-ramp(.031,.061,abs(x)))
    chin*=ramp(1.501,1.544,y)
    ledge=ramp(1.522,1.582,y+.041*ramp(-.105,-.017,z))
    neck=(1.-ledge)*ramp(1.414,1.526,y+.013*face)*(1.-ramp(.054,.113,abs(x)))
    keys=suit.joints()
    bind=np.tile([keys.index('head'),keys.index('neck_01'),keys.index('spine_03'),len(keys)],(len(p),1))
    blend=np.column_stack([ledge*(1.-chin),neck,1.-ledge-neck,ledge*chin])
    groups=[]
    for segment,material,targets in [(0,1,[3470,1280,377]),(1,2,[96,56,26]),(2,3,[102,58,24]),(3,4,[88,34,16])]:
        tri=a['I'][kind[a['I'][:,0]]==segment]
        sub=pack(p,n,a['TEXCOORD_0'],tri,material,bind,blend,chin)
        sub=subset(sub,tri)
        xx,yy,zz=sub['POSITION'].T
        pin=((abs(yy-1.58)<.0026)&(zz>.019)&(abs(xx)<.023))|((abs(yy-1.645)<.0055)&(zz>.015)&(abs(abs(xx)-.031)<.016))
        # A dense lid has thousands of loops. Lock a sparse spatial set
        # rather than spending the entire reduction budget on one eyelid.
        protect=np.zeros(len(xx),np.uint8)
        if segment==0:
            key=np.floor(sub['POSITION'][pin]/.0042).astype(np.int32)
            near=np.unique(key,axis=0,return_index=True)[1]
            protect[np.flatnonzero(pin)[near]]=1
        groups.append(baker.add(sub,targets,lock=protect,extra=sub['WEIGHTS_0'][:,[3]]))
    # Recess the gingiva and wrap two enamel arches into each cheek.
    head=keys.index("head")
    jaw=len(keys)
    v=[];js=[];teeth=[];idx=[];weights=[];uv=[]
    front={'ilya':.0316,'chuan':.0305,'mira':.0323,'lan':.0274}[name]
    for i in range(11):
        xx=(i-5)*.0053
        for j in [0,1]:
            v.append([xx,1.579+(.011 if j==0 else -.012)-.002*(xx/.027)**2,front-.006-.012*(xx/.026)**2])
            uv.append([i*.1,j])
            js.append([head,jaw,0,0]);weights.append([1-j,j,0.,0.])
        k=i*2
        if i:idx.extend([k-2,k-1,k,k,k-1,k+1])
    inside=pack(v,[[0.,0.,1.]]*len(v),uv,idx,5,js,weights)
    for j in range(2):
        for i in range(8):
            if (i,j) in ([(1,1),(6,0)] if name in ('chuan','mira') else [(2,1)]):continue
            xx=(i-3.5)*.00524
            d=(xx/.026)**2
            high=.0091+.00074*(i%3)-.0021*d
            verts=[];normals=[];coords=[]
            for h in [0.,.72,1.]:
                yy=1.5794+(-1 if j else 1)*(.0064-.0008*d-high*h)-j*.0012-.002*d
                for side in [-1,1]:
                    xx2=xx+side*(.00255-.00021*h**5)+.00024*math.sin(i*13.)*h
                    verts.append([xx2,yy,front+.0006+.00043*math.sin(2.5*h)-.0106*(xx2/.026)**2-j*.00275])
                    normals.append([xx2*27.+.16*side,(-1 if not j else 1)*(.08+.56*h**7),1.])
                    coords.append([side*.5+.5,h])
            idx=[0,2,1,1,2,3,2,4,3,3,4,5]
            if j:idx=np.array(idx).reshape(-1,3)[:,::-1]
            teeth.append(pack(verts,normals,coords,idx,6,jaw if j else head))
    # Soft palate, the tongue and one continuous gum line on each side.
    # All of these remain behind the lips when the mandible closes.
    base_parts=[inside]
    for j in [0,1]:
        verts=[];coords=[];idx=[]
        for i in range(11):
            xx=(i-5)*.00475;d=(xx/.026)**2
            for h in [0,1]:
                hgt=.0085-.0055*h
                verts.append([xx,1.5794+(-1 if j else 1)*hgt-j*.0012-.002*d,front-.0011-.010*d-j*.00274])
                coords.append([i/10.,h])
            k=2*i
            if i:idx.extend([k-2,k-1,k,k,k-1,k+1])
        base_parts.append(pack(verts,[[0,0,1.]]*len(verts),coords,idx,7,jaw if j else head))
    tongue=[];coords=[];idx=[];normals=[]
    for i in range(9):
        q=(i-4)/4.
        for h in range(4):
            u=h/3.
            tongue.append([q*.017,1.5769+.004*math.sin(u*math.pi)+.002*abs(q)-.005*q*q,front-.0049-.006*q*q-.019*u])
            coords.append([q*.5+.5,u])
            normals.append([q*.45,.51+u*.49,1.-1.25*u])
            k=i*4+h
            if i and h:idx.extend([k-5,k-1,k,k,k-4,k-5])
    base_parts.append(pack(tongue,normals,coords,idx,8,jaw))
    full=combine(base_parts+teeth)
    groups.append([full,combine([inside]+teeth),inside])
    return groups

def split_cut(mesh,slot):
    """Divide cloth and skin once per tier. Every fragment includes the
    contour where it came from, so its posed boundary can also close the
    remaining sleeve or leg. Normal patrols use the same draw as amputees.
    """
    x,y,z=mesh['POSITION'].T
    arm=slot<4
    sign=-1 if slot in (1,4) else 1
    kind=np.rint(mesh['COLOR_0'][:,0]*63).astype(int)
    if arm:
        mask_part=np.isin(kind,[10,11,15,16])
        d=x*sign-.399*np.clip(y-1.3,-.139,.2)-.315
        normal=norm(np.array([sign,-.399,0.]))
    else:
        mask_part=np.isin(kind,[12,13])
        d=.767-y
        normal=np.array([0.,-1.,0.])
    ix=mesh['I']
    chosen=mask_part[ix[:,0]]&(sign*x[ix].mean(axis=1)>.0)
    pos=d[ix]
    split=chosen&(pos.min(1)<0)&(pos.max(1)>=0)
    out=chosen&(pos.min(1)>=0)
    keep=ix[~(split|out)].tolist()
    loose=ix[out].tolist()
    count=len(x)
    edge={};rays=[]
    for row in ix[split]:
        ends=[]
        row=row.tolist()
        for side,faces in enumerate([keep,loose]):
            polygon=[]
            for k,i in enumerate(row):
                j=row[(k+1)%3]
                if (d[i]>=0)==side:polygon.append(i)
                if (d[i]<0)!=(d[j]<0):
                    pair=(min(i,j),max(i,j))
                    if pair not in edge:edge[pair]=count+len(edge)
                    polygon.append(edge[pair])
                    if not side:ends.append(edge[pair]-count)
            for j in range(1,len(polygon)-1):
                faces.append([polygon[0],polygon[j],polygon[j+1]])
        rays.append(ends)
    assert len(edge)>=3, (slot,len(edge))
    i,j=np.asarray(list(edge)).T
    t=(d[i]/(d[i]-d[j]))[:,None]
    add={}
    for key,v in mesh.items():
        if key=='I':continue
        if key in ['JOINTS_0','WEIGHTS_0']:
            ids=mesh['JOINTS_0']
            w=mesh['WEIGHTS_0']
            weights=np.zeros((len(t),60))
            rows=np.arange(len(t))[:,None]
            np.add.at(weights,(rows,ids[i]),w[i]*(1.-t))
            np.add.at(weights,(rows,ids[j]),w[j]*t)
            joints=np.argsort(weights,axis=1,kind='stable')[:,::-1][:,:4]
            scores=weights[rows,joints]
            new=joints if key=='JOINTS_0' else scores/scores.sum(1,keepdims=True)
        else:new=v[i]*(1.-t)+v[j]*t
        add[key]=np.vstack((v,np.asarray(new,dtype=v.dtype)))
    trunk=subset(add,np.asarray(keep,dtype='<u4'))
    distal=subset(add,np.asarray(loose,dtype='<u4'))
    distal['COLOR_0'][:,2]=slot/16.
    ring=add['POSITION'][count:]
    centre=ring.mean(0)
    # Project the cut face into a small local patch. Both the first and
    # last triangles on a UV seam interpolate from identical positions.
    coords=ring[:,[2,1 if arm else 0]]
    uv=(coords-coords.min(0))/np.maximum(1e-5,np.ptp(coords,axis=0))
    joints=add['JOINTS_0'][count:]
    weights=add['WEIGHTS_0'][count:]
    w=np.zeros(60)
    np.add.at(w,joints,weights)
    bind=np.argsort(w)[-4:]
    sc=w[bind]/w[bind].sum()
    cap=pack(np.vstack((ring,centre)),np.tile(normal,(len(ring)+1,1)),np.vstack((uv,[.5,.5])),
             [(*line,len(ring)) for line in rays],20,np.vstack((joints,bind)),np.vstack((weights,sc)))
    cap['COLOR_0'][:,2]=slot/16.
    cap['COLOR_0'][:-1,1]=1.
    add=combine([trunk,distal,cap])
    add['NORMAL']=norm(add['NORMAL'])
    return add

def partition(mesh):
    mesh['COLOR_0'][:,2]=0.
    for slot in [1,2,4,8]:mesh=split_cut(mesh,slot)
    return mesh

def hand_basis(s):
    forward=norm(np.array([s*.835,-.508,.211]))
    up=norm(np.array([s*.52,.854,-.002]))
    width=np.cross(up,forward)*s
    return np.asarray([width,up,forward])

def palms(m, female, level, large=False):
    """Joined knuckle pads and two pairs of fingers on the existing rig.
    Local units are millimetres, matching fever_hands.gd. Keep the skin
    palettes and wrist sockets shared by clothing and detached arms.
    """
    parts=[]
    names=m.joints()
    inv=m.arr(m.d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    rest=np.linalg.inv(inv)
    for side,s in [('l',1),('r',-1)]:
        b=hand_basis(s)
        hand=names.index('hand_'+side)
        wrist=rest[hand,:3,3]
        big=large and s>0
        scale=1.342 if big else .907 if female else 1.
        def tube(rows,n,finger='',power=.88):
            # Every row gives the four skin weights and an ellipse normal
            # to the centreline. Back and nail pads are gently flattened.
            points=[];axes=[];colors=[];uv=[];ix=[];weights=[]
            chain=[hand]+([names.index(finger+'_0'+str(i)+'_'+side)
                          for i in range(1,4)] if finger else [0,0,0])
            ring=np.asarray([r[:3] for r in rows],float)
            along=norm(np.gradient(ring,axis=0))
            right=norm(np.cross([0.,1.,0.],along))
            up=np.cross(along,right)
            for i,(_,_,_,w,h,bind) in enumerate(rows):
                for j in range(n):
                    a=math.tau*j/n
                    c,l=math.cos(a),math.sin(a)
                    d=right[i]*(math.copysign(abs(c)**power,c)*w)
                    d+=up[i]*(math.copysign(abs(l)**power,l)*h)
                    q=ring[i]+d
                    points.append(wrist+q@b*(.001*scale))
                    axes.append(norm(right[i]*c/w+up[i]*l/h)@b)
                    progress=(ring[i,2]-ring[0,2])/(ring[-1,2]-ring[0,2])
                    uv.append([(.75 if finger else .25)+.242*l,progress])
                    color=ramp(.58,.91,i/(len(rows)-1))*max(l,0.)**.57 if finger else .0
                    colors.append(color)
                    weights.append(bind)
                    if i:
                        k=i*n+j;end=i*n+(j+1)%n
                        ix.extend([[k-n,end-n,end],[k-n,end,k]])
            last=n*(len(rows)-1)
            for i in range(1,n-1):
                ix.extend([[0,i+1,i],[last,last+i,last+i+1]])
            ix=np.asarray(ix)
            if s<0:ix=ix[:,::-1]
            item=pack(points,axes,uv,ix,16,np.tile(chain,(len(points),1)),
                      np.asarray(weights),np.asarray(colors))
            item['COLOR_0'][:,2]=(2 if s>0 else 1)/16.
            parts.append(item)

        # A deep socket meets the radius and ulna even on a bent wrist.
        # The palm has a broad heel, a thenar pad and a shallow arch.
        joint=[1.,0.,0.,0.]
        rear=(9.,5.,-34.,24.,20.) if not big else (13.,9.,-32.,28.,23.)
        palm=[rear,(4,3,-14,31,23),(1,2,1,33,23),(-4,0,22,37,22),
              (-5,-1,49,43,20),(-3,0,69,42,17),(-3,1,79,40,14),(-3,0,84,34,10)]
        rows=[palm[i] for i in ([0,2,3,4,6,7],[0,2,4,7],[0,4,7])[level]]
        tube([(*r,joint) for r in rows],[8,6,5][level],power=.743)
        # Each adjacent pair uses three existing joints. The tips are
        # rounded rather than ending in a disconnected flat hook.
        for n,(x,start,tip,width) in enumerate([(-33.,80.,159.,11.),(-12.,82.,168.,11.45),
                                                  (9.,80.,161.,10.92),(28.,76.,149.,9.32)]):
            def row(z,y,r,w):
                side_step=(x+3.)*.108*ramp(start,tip,z)
                return (x+side_step,y,z,width*r,width*r*.942,w)
            end=min(139.,tip-14.)
            bands=[row(start-14.,-1.,1.066,joint), row(start,2.,1.087,[.45,.55,0,0]),
                   row(start+9.,1.,.95,[0,1,0,0]),row(105.,0.,.834,[0,1,0,0]),
                   row(116.,0.,.945,[0,.46,.54,0]),row((end+116.)*.5,-1.,.798,[0,0,1,0]),
                   row(end,.0,.77,[0,0,.42,.58]),row(tip-5.,.25,.675,[0,0,0,1]),
                   row(tip,.0,.332,[0,0,0,1])]
            keep=([0,1,3,4,6,7,8],[0,1,4,6,8],[1,4,8])[level]
            tube([bands[i] for i in keep],[6,4,3][level],'ring' if n<2 else 'pinky')
        thumb=[(-19,1,8,14,15,joint),(-32,-6,24,17,16,[.6,.4,0,0]),
               (-45,-12,38,15,15,[.08,.92,0,0]),(-55,-15,53,13,13,[0,.47,.53,0]),
               (-61,-20,67,12,11,[0,0,1,0]),(-65,-23,78,11,10,[0,0,.5,.5]),
               (-67,-25,91,10,9,[0,0,0,1]),(-66,-25,97,5,4,[0,0,0,1])]
        keep=([0,1,2,3,5,6,7],[0,2,3,5,7],[1,3,7])[level]
        tube([thumb[i] for i in keep],[6,4,3][level],'thumb')
    return combine(parts)

def wardrobe(baker,m,female,look):
    outer=look!='summer'
    heavy=look=='work'
    parts=[]
    rest=np.linalg.inv(m.arr(m.d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    for key,group,targets in [('Shell' if outer else 'Cotton',11 if outer else 10,[1750,918,390]),
                              ('Denim',12,[998,578,282]),('Elbow',15,[572,296,114])]:
        raw=m.part[key]
        p,n=edit(m,raw,[.18 if female else .0,.54 if heavy else .03 if outer else -.081,.23 if heavy else .0])
        tri=raw['I']
        x,y,z=p.T
        if key=='Elbow' and outer:tri=tri[abs(x[tri]).min(1)>(.464 if female else .5)]
        if key=='Elbow' and outer:targets=[100,58,24]
        # Folds in the garment silhouette. Workwear has more room about
        # the abdomen and narrower folds where the belt draws it in.
        if key in ['Shell','Cotton']:
            ease=ramp(1.123,1.3,y)*(1.-ramp(1.412,1.49,y))*(1.-ramp(.082,.172,abs(x)))
            p[:,2]+=(.009*ramp(-.072,-.006,z)-.003*(1.-ramp(-.167,-.092,z)))*ease
            fold=np.sin(x*57.+y*47.+np.sin(x*30.))*.002*(.5+.5*np.cos(y*37.))
            lift=(1.-ramp(.12,.204,abs(x)))*(1.-ramp(.98,1.31,y))
            p[:,2]+=fold*lift*ramp(-.016,.04,z)
            if heavy:
                p[:,2]+=.029*(1.-ramp(-.222,-.176,z))*(1.-ramp(1.,1.2,y))
                p[:,2]+=.011*(1.-ramp(-.226,-.181,z))*(1.-ramp(1.31,1.415,y))
            p[:,1]-=(.014*np.sin(21.*x+4.)+.005*np.sin(81.*x))*lift
        if key=='Denim':
            cuff=(1.-ramp(.165,.28,y))
            p[:,0]-=(x-np.sign(x)*.16)*cuff*.194
            p[:,2]-=(z+.083)*cuff*.21
        js=raw['JOINTS_0'];wt=raw['WEIGHTS_0']
        uv=raw['TEXCOORD_0'].copy()
        if key=='Denim':uv[:,1]=(uv[:,1]*2048.-864.)/1184.
        if key=='Cotton':uv[:,1]*=2.
        shape=pack(p,n,uv,tri,group,js,wt)
        slim=subset(shape,tri)
        x,y,z=slim['POSITION'].T
        # Wrist/gauntlet, boot tops and collar retain their common loops.
        pin=(abs(y-1.046)<.006)&(abs(x)>.48)
        if key=='Denim':pin|=(y<.142)
        if key in ['Cotton','Shell']:pin|=(y>1.486)&(abs(x)<.12)
        parts.append(baker.add(slim,targets,lock=pin))
    shoes=Source('field_lasts')
    pair=[]
    for side,s in [('l',1),('r',-1)]:
        item='boots_'+('F' if female else 'M')+'_'+side.upper()
        boot=shoes.part[item]
        id=m.joints().index('foot_'+side)
        toe=m.joints().index('ball_'+side)
        start=rest[id][:3,3]
        p=boot["POSITION"].copy()
        p[:,0]+=start[0]+.005*s
        p[:,2]+=start[2]+(.092 if female else .078)
        p[:,1]*=1.102
        k=ramp(-.017,.095,p[:,2])*.88
        js=np.tile([id,toe,0,0],(len(k),1))
        wt=np.stack([1-k,k,k*0,k*0],1)
        pair.append(pack(p,boot['NORMAL'],boot['TEXCOORD_0'],boot['I'],13,js,wt))
    parts.append(baker.add(combine(pair),[650,342,182]))
    return parts

def hair(baker,m,female,id):
    src=Source('visage_cut'+str(id))
    raw=src.part['0']
    p,n=edit(src,raw,[float(female)])
    j=m.joints().index('head')
    extras=src.d['meshes'][0]['extras']
    ix=np.frombuffer(zlib.decompress(base64.b64decode(extras['strand02'][1])),'<i4').reshape(-1,3)[:,[0,2,1]]
    shape=pack(p,n,raw['TEXCOORD_0'],ix,0,j)
    shape['COLOR_0']=raw['COLOR_0']
    shape['TEXCOORD_1']=raw['TEXCOORD_1']
    return [baker.add(subset(shape,ix),[1008,470,175])]

def bake(female):
    m=Source('field_suit_mira' if female else 'field_suit_ilya')
    reduce=Reduce()
    groups={}
    for name in (['mira','lan'] if female else ['ilya','chuan']):
        groups[name]=skull(reduce,m,name)
    for name in ['outer','summer','work']:groups[name]=wardrobe(reduce,m,female,name)
    for i in [0,1,5]:groups['hair'+str(i)]=hair(reduce,m,female,i)
    reduce.run()
    for name in (['mira','lan'] if female else ['ilya','chuan']):
        for i,mesh in enumerate(groups[name][0]):
            groups[name][0][i]=divide_lips(mesh,m.joints().index('head'),len(m.joints()))
    sections={k:[combine([p[l] for p in parts]) for l in range(3)] for k,parts in groups.items()}
    for name in ['outer','summer','work']:
        sections[name]=[combine([partition(s),palms(m,female,i)]) for i,s in enumerate(sections[name])]
    for k,level in sections.items():print(k,[len(p['I']) for p in level])
    binary('fever_'+('f' if female else 'm')+'.glb',m,sections)
if __name__=='__main__':
    bake(False)
    bake(True)
