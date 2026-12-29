# Studio check. Read only the local game's *blank files from bake_cabinet.
# Build an island graph and report holes between the bounds of separate
# islands. This is conservative. It is not proof of a watertight mesh.
from optical import load_parts
import numpy as np
import os,sys
from pathlib import Path

def islands(p,f):
    _,back=np.unique(np.rint(p*25.).astype('i'),axis=0,return_inverse=True)
    groups=back[f]
    parent=np.arange(back.max()+1)
    while True:
        ids=parent[groups]
        floor=ids.min(axis=1)
        if np.all(ids==floor[:,None]):break
        np.minimum.at(parent,ids,floor[:,None])
        parent=parent[parent]
    _,index=np.unique(parent[back],return_inverse=True)
    high=np.full((index.max()+1,3),-1.e6,'f')
    low=-high
    np.minimum.at(low,index,p)
    np.maximum.at(high,index,p)
    return low,high

def report(key,folder,bias=1.05):
    parts=list(load_parts(folder/(key+'.blank')))
    bounds=[]
    bad=0
    for p,n,f,b in parts:
        a=np.cross(p[f[:,2]]-p[f[:,0]],p[f[:,1]]-p[f[:,0]])
        length=np.linalg.norm(a,axis=1)
        normals=n[f].mean(axis=1)
        bad+=int(np.sum(np.sum(normals*a,axis=1)<-.125*length))
        if np.any(~np.isfinite(p)):raise ValueError(key)
        bounds.append(islands(p,f[b]))
    low,high=[np.concatenate(g) for g in zip(*bounds)]
    v=low[:,None,:]-high[None,:,:]
    d=np.linalg.norm(np.maximum(0,np.maximum(v,v.transpose(1,0,2))),axis=2)
    union=d<=bias
    reached=np.zeros(len(d),dtype=bool)
    comps=[]
    for i in range(len(d)):
        if reached[i]:continue
        live=np.zeros(len(d),dtype=bool);live[i]=True
        while True:
            after=union[live].any(axis=0)
            if np.array_equal(after,live):break
            live=after
        reached|=live
        lo=low[live].min(axis=0);hi=high[live].max(axis=0)
        comps.append((live,(lo+hi)*.5,hi-lo))
    if len(comps)>1 or bad:
        print(key,len(comps),'inverted',bad)
        for live,c,dim in sorted(comps,key=lambda row:-row[2].max())[1:5]:
            print(' ',c.round(1),dim.round(1),round(float(d[live][:,~live].min()),2))
if __name__=='__main__':
    folder=Path(os.environ['NORTH_QA_PROOF'])
    for key in sys.argv[1:]:report(key,folder)
