# Development only. Ray integration over the locally authored meshes.
# Requires NumPy, embreex 4.4 and xatlas 0.0.11. No runtime Python.
from pathlib import Path
import time,os,sys,struct,hashlib,shutil
import numpy as np
import xatlas
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh

def load_parts(path):
    with path.open('rb') as f:
        while header:=f.read(8):
            v,i=struct.unpack('<II',header)
            vert=np.frombuffer(f.read(v*12),'<f4').reshape(v,3)*1000.
            normals=np.frombuffer(f.read(v*12),'<f4').reshape(v,3)
            faces=np.frombuffer(f.read(i*4),'<u4').reshape(-1,3)
            blocks=np.frombuffer(f.read(i//3),'u1').astype(bool)
            yield vert,normals,faces,blocks

def pack(parts,size):
    atlas=xatlas.Atlas()
    for p,n,f,b in parts:atlas.add_mesh(p,f,n)
    pack_options=xatlas.PackOptions()
    pack_options.resolution=size
    pack_options.padding=2
    opts=xatlas.ChartOptions()
    opts.normal_deviation_weight=3.2
    opts.normal_seam_weight=1000.
    opts.max_iterations=1
    atlas.generate(opts,pack_options)
    assert atlas.atlas_count==1
    pieces=[]
    for i,(p,n,f,b) in enumerate(parts):
        v,idx,uv=atlas[i]
        assert np.array_equal(v[idx],f)
        pieces.append((v,idx,uv))
    return atlas.width,atlas.height,pieces

def samples(parts,pieces,w,h):
    # Trace hard surface details on their own UV islands. Keep the
    # nearest boundary sample 1.6 texels beyond the chart for filtering.
    world=[]; normals=[]; coords=[]
    for (p,n,f,b),(v,idx,uv) in zip(parts,pieces):
        world.append(p[f])
        normals.append(n[f])
        coords.append(uv[idx]*np.array([w,h],'f')-.5)
    tri=np.concatenate(coords)
    world=np.concatenate(world)
    normals=np.concatenate(normals)
    start=np.maximum(np.floor(tri.min(1)-1.6).astype('i'),0)
    lengths=np.minimum(np.ceil(tri.max(1)+2.6).astype('i'),[w,h])-start
    counts=np.prod(lengths,axis=1)
    face=np.repeat(np.arange(len(tri),dtype='i'),counts)
    offs=np.arange(face.size,dtype='i')-np.repeat(np.cumsum(counts)-counts,counts)
    x,y=start[face].T
    x=x+offs%lengths[face,0]
    y=y+offs//lengths[face,0]
    p=(tri[:,1]-tri[:,0])[face]
    q=(tri[:,2]-tri[:,0])[face]
    r=np.column_stack((x,y)).astype('f')-tri[face,0]
    def det(a,b):return a[:,0]*b[:,1]-a[:,1]*b[:,0]
    D=det(p,q)
    valid=abs(D)>.0001
    D[~valid]=1.
    u=det(r,q)/D;v=det(p,r)/D
    b=np.stack([1.-u-v,u,v],axis=1)
    # Clamp to the actual closest physical edge outside the chart,
    # even when the triangle projects to a very narrow strip.
    miss=np.full(len(face),np.inf,dtype='f')
    hit=np.all(b>=0.,axis=1)&valid
    miss[hit]=0.
    for k in range(3):
        j=(k+1)%3
        todo=np.where((miss>0.)&valid)[0]
        f=face[todo]
        a=tri[f,k]
        seg=tri[f,j]-a
        d=np.column_stack([x[todo],y[todo]]).astype('f')-a
        t=np.clip(np.sum(d*seg,axis=1)/np.maximum(np.sum(seg*seg,axis=1),1.e-12),0.,1.)
        error=np.sum((d-seg*t[:,None])**2,axis=1)
        use=error<miss[todo]
        dest=todo[use]
        b[dest,:]=0.;b[dest,k]=1.-t[use];b[dest,j]=t[use]
        miss[dest]=error[use]
    take=np.where(miss<1.6**2)[0]
    take=take[np.argsort(miss[take],kind='stable')]
    address,first=np.unique(x[take]+y[take]*w,return_index=True)
    take=take[first]
    bary=b[take]
    # Keep samples slightly inside an edge instead of exactly on an
    # intersection. Surface normals in the source are per corner.
    polys=face[take]
    verts=world[polys]
    size=np.linalg.norm(verts-verts.mean(axis=1,keepdims=True),axis=2).max(axis=1)
    pad=np.clip(.072/np.maximum(.001,size),.0002,.085)[:,None]
    bary=bary*(1.-3.*pad)+pad
    points=np.einsum('ijk,ij->ik',verts,bary)
    ns=np.einsum('ijk,ij->ik',normals[polys],bary)
    ns/=np.maximum(1.e-6,np.linalg.norm(ns,axis=1))[:,None]
    return address,points,ns

def horizon(parts,points,normals,rays):
    scene=EmbreeScene()
    keep=[TriangleMesh(scene,p,f[b].astype('i')) for p,n,f,b in parts]
    weights=np.zeros(len(normals),'f')
    pts=points+normals*.145
    tangent=np.cross(normals,np.where((np.abs(normals[:,1:2])<.8),[0.,1.,0.],[1.,0.,0.]).astype('f'))
    tangent/=np.maximum(1.e-6,np.linalg.norm(tangent,axis=1))[:,None]
    other=np.cross(normals,tangent)
    span=max(p[:,1].max()-p[:,1].min() for p,n,f,b in parts)
    distance=np.clip(span*.034,5.,18.)
    # Cosine weighted hemisphere. A small scramble avoids rosettes along pins.
    seed=np.random.default_rng(4813).uniform(0.,6.283185,len(points)).astype('f')
    for i in range(rays):
        u=(i+.5)/rays
        phi=2.39996323*i+seed*.327
        direction=normals*np.float32((1.-u)**.5)+(tangent*np.cos(phi)[:,None]+other*np.sin(phi)[:,None])*np.float32(u**.5)
        hit=scene.run(pts,direction,query='DISTANCE')
        weights+=np.float32(distance)/(np.maximum(0.,hit)+np.float32(distance))
    return np.clip(1.-weights/float(rays),0.,1.)

def map_vertices(parts,pieces):
    for (p,n,f,b),(v,idx,uv) in zip(parts,pieces):
        # xatlas rarely splits these hard edges. Preserve original vertex
        # order for the LODs, appending only the actual seam duplicates.
        first=np.full(len(p),-1,dtype='i')
        first[v]=np.arange(len(v))
        extra=np.nonzero(first[v]!=np.arange(len(v)))[0]
        remap=v.copy()
        remap[extra]=len(p)+np.arange(len(extra))
        new_idx=remap[idx].ravel()
        changes=np.where(new_idx!=f.ravel())[0]
        patch=np.column_stack([changes,new_idx[changes]])
        flat=np.zeros((len(p)+len(extra),2),'<f4')
        flat[remap]=uv
        yield (v[extra].astype('<i4'),patch.astype('<i4'),flat)

def integrate(key,folder,rays,quality):
    started=time.perf_counter()
    parts=list(load_parts(folder/(key+'.blank')))
    size=(496 if max(np.ptp(p[:,1]) for p,n,f,b in parts)>400. else 426) if (key.startswith('ns_') or key in ['eagle','awm','barrett','pistol','sling1','sling2','double12']) else (205 if 'mag' in key or key.startswith('m_') else 173)
    w,h,pieces=pack(parts,int(size*quality))
    address,points,normals=samples(parts,pieces,w,h)
    weight=horizon(parts,points,normals,rays)
    with (folder/(key+'.cavity')).open('wb') as out:
        out.write(struct.pack('<IIII',w,h,len(parts),len(address)))
        out.write(address.astype('<i4').tobytes())
        out.write(np.rint(weight*255).astype('u1').tobytes())
        for extra,patch,coords in map_vertices(parts,pieces):
            out.write(struct.pack('<III',len(extra),len(patch),len(coords)))
            for a in [extra,patch,coords]:out.write(a.tobytes())
    print('%s %dx%d %d %.1f%% %.2fs'%(key,w,h,len(points),weight.mean()*100.,time.perf_counter()-started),flush=True)

if __name__=='__main__':
    base=Path(os.environ['NORTH_QA_PROOF'])
    completed={}
    for key in sys.argv[1:] or [p.stem for p in sorted(base.glob('*.blank'))]:
        assert key.isidentifier()
        stamp=hashlib.sha256((base/(key+'.blank')).read_bytes()).digest()
        if stamp in completed:
            shutil.copyfile(base/(completed[stamp]+'.cavity'),base/(key+'.cavity'))
            print(key,'same shell as',completed[stamp],flush=True)
        else:
            integrate(key,base,int(os.environ.get('NORTH_RAYS','48')),float(os.environ.get('NORTH_DENSITY','1')))
            completed[stamp]=key
