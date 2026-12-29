"""Check lining edges against a posed hem in three detail levels.

Use Godot with --script res://pipeline/sample_avenue.gd -- --hem-test in a
fresh profile and run this file with the same NORTH_QA_PROOF directory.
The check covers the thigh and waistband. It does not measure hands, skin
backfaces above the belt, or cloth interaction with external objects.
"""
import os
import numpy as np
from pathlib import Path
proof = Path(os.environ['NORTH_QA_PROOF'])
rows=[0,1,3,4,5,6]
def model(name):
 with open(proof/(name+".bin"),"rb") as f:
  v=int.from_bytes(f.read(4),"little")
  p=np.fromfile(f,'f',3*v).reshape(v,3)
  b=np.fromfile(f,'i',4*v).reshape(v,4)
  w=np.fromfile(f,'f',4*v).reshape(v,4)
  c=np.fromfile(f,'f',4*v).reshape(v,4)
  ix=np.fromfile(f,'i').reshape(-1,3)
  assert np.isfinite(p).all() and 0<=b.min() and b.max()<60 and v>10
  assert np.allclose(w.sum(axis=1),1.,atol=.003)
  return p,b,w,c,ix
def skin(a,t):
 p,b,w,c,ix=a
 wh=np.vstack([p.T,np.ones(len(p),'f')]).T
 mat=np.einsum("tvkab,vk->tvab",t[:,b],w)
 return np.einsum("tvab,va->tvb",mat,wh)
def intersects(d,tri):
 # Barycentric edge cast over a sparse neighborhood
 u,f=np.nonzero((d[:,0:1]<=tri[:,0,0]) & (d[:,1:2]<=tri[:,0,1]) & (d[:,2:3]<=tri[:,0,2]) & (d[:,3:4]>=tri[:,1,0]) & (d[:,4:5]>=tri[:,1,1]) & (d[:,5:6]>=tri[:,1,2]))
 return u,f
def test(panels,base,sweep):
 p,b,w,c,ix=panels
 v,j,d,col,fi=base
 reg=col[fi[:,0],0]
 pick=fi[(np.round(reg*63)==12) & (v[fi,1].min(axis=1)<.94) & (v[fi,1].max(axis=1)>.59)]
 edges=np.unique(np.sort(np.vstack([pick[:,[0,1]],pick[:,[1,2]],pick[:,[2,0]]]),axis=1),axis=0)
 assert len(edges)>5 and len(ix)>45
 verts=skin(panels,sweep)
 act=skin(base,sweep)
 def lines(state,es,face):
  e=state[es]
  lo=np.minimum(e[:,0],e[:,1]); hi=np.maximum(e[:,0],e[:,1])
  bounds=np.stack([face.max(axis=1),face.min(axis=1)],1)
  i,k=intersects(np.concatenate((lo,hi),axis=1),bounds)
  if not i.size:return i
  mesh=face[k];pt,o=e[i,0],e[i,1]
  X,Y=mesh[:,1]-mesh[:,0],mesh[:,2]-mesh[:,0]
  vector=o-pt
  H=np.cross(vector,Y)
  dot=lambda v,w:np.einsum("ij,ij->i",v,w)
  det=dot(X,H)
  det=np.where(abs(det)>1e-12,1./(det+1e-34),1e23)
  S=pt-mesh[:,0]
  u=dot(S,H)*det
  q=np.cross(S,X)
  v=dot(vector,q)*det
  t=dot(Y,q)*det
  return i[(u>=0)&(v>=0)&((u+v)<=1.)&(t>=0)&(t<=1.)]
 cross=[lines(legs,edges,gar[ix]) for legs,gar in zip(act,verts)]
 return [v[edges[hit]].mean(axis=1) for hit in cross]

def check():
    total = 0
    violations = []
    for row in rows:
        transforms = np.fromfile(proof / f"walk{row}.bin", "<f4").reshape(120,60,4,3)
        assert np.isfinite(transforms).all()
        for n in range(3):
            legs=model(f"shell{row}{n}")
            skirt=model(f"panel{row}{n}")
            for frame, result in enumerate(test(skirt,legs,transforms)):
                total += 1
                if len(result):
                    violations.append((row,n,frame,len(result)))
    if violations:
        raise AssertionError(f"Collisions on {len(violations)}/{total} frames (look, LOD, frame, count): {violations[:10]}")
    print(f"RESULT {total} checks, 0 failures")

if __name__=="__main__":
    check()
