"""North Coast / reusable metre-space hard surface mesh builder. Pure NumPy."""
import struct, math, json, os, sys, re, time, collections
from math import pi, sin, cos, atan2, sqrt, exp, tan, copysign
from pathlib import Path
import numpy as np
V=lambda *a: np.array(a,dtype=float)
X=V(1,0,0);Y=V(0,1,0);Z=V(0,0,1);O=V(0,0,0)
tau=2*pi
def unit(p):
 return p/np.maximum(1e-12,np.linalg.norm(p,axis=-1,keepdims=True))
def mix(a,b,x):return a*(1.-x)+b*x
def clamp(t):return min(max(t,0.),1.)
def smooth(a,b,t):
 x=clamp((t-a)/(b-a));return x*x*(3.-2*x)
def axis(v):
 a=unit(np.array(v,float));u=unit(np.cross(a,Y if abs(a[1])<.96 else Z))
 return a,u,np.cross(a,u)
def rot(a,rad):
 d=unit(np.array(a,float));x,y,z=d
 return np.eye(3)*cos(rad)+np.outer(d,d)*(1-cos(rad))+np.array([[0,-z,y],[z,0,-x],[-y,x,0]])*sin(rad)
def rgb(s):
 if type(s)==str:return np.array(list(bytes.fromhex(s)),float)/255.
 return np.array(s,float)
def tone(col,k):
 return (col[0],rgb(col[1])*k)
# A rounded rectangular ring in the U,V plane. Corner segments are
# held apart at a 1mm minimum radius so the highlight survives import.
def rr(w,h,r,n=2):
 r=min(r,w*.4999,h*.4999)
 return np.array([(sx*(w*.5-r)+r*cos(t),sy*(h*.5-r)+r*sin(t)) for i,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for t in np.linspace(i*pi*.5,(i+1)*pi*.5,n+1)])
def oval(n,start=0):return np.array([(cos(a),sin(a)) for a in np.arange(n)*(tau/n)+start])
def orient(t,up=Y):
 d=unit(t);v=unit(np.cross(d,up))
 return v,unit(np.cross(v,d))
def arc(a,b,c,m):
 return np.array([a*(1.-t)**2+2*b*(1.-t)*t+c*t*t for t in np.linspace(0.,1.,m)])
def resample(points,steps=4,closed=False):
 pts=np.asarray(points,float);p=np.vstack([pts[-1] if closed else pts[0],pts,pts[:2] if closed else pts[-1:]])
 line=[]
 for i in range(1,len(p)-2):
  a,b,c,d=p[i-1:i+3]
  for t in np.arange(steps)/steps:
   line.append(b+.5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)-a+d))))
 if not closed:line.append(p[-2])
 return np.array(line)

class Craft:
 def __init__(self):
  self.objs=collections.defaultdict(list)
  self.active="Hull";self.pivots={};self.locals=[]
 def select(self,name,centre=None):
  self.active=name
  if centre is not None:self.pivots[name]=np.asarray(centre,float)
 def put(self,p,f,col,uv=None,norm=None,mod=None,expect=None,tag=''):
  p=np.array(p,dtype=np.float64).reshape(-1,3)
  f=np.asarray(f,int).reshape(-1,3)
  if not len(f):return
  q=p[f]
  ns=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
  keep=(ns*ns).sum(1)>1.e-23
  f=f[keep];ns=ns[keep]
  if not len(f):return
  if expect is not None and (ns.sum(0)*expect).sum()<0:
   f=f[:,[0,2,1]];ns=-ns
  if norm is None:
   norm=np.zeros(p.shape)
   for j in range(3):np.add.at(norm,f[:,j],unit(ns))
   norm=unit(norm)
  else:
   norm=np.asarray(norm,float).reshape(-1,3)
   if (ns*norm[f[:,0]]).sum()<0:f=f[:,[0,2,1]]
  dead=(norm*norm).sum(1)<.02
  norm[dead]=unit(ns[0])
  code,base=col
  color=np.zeros((len(p),4),float)
  color[:,:3]=rgb(base);color[:,3]=code/255.
  if mod is not None:color[:,:3]*=np.array(mod,float).reshape(-1,1)
  if uv is None:
   direction=np.argmax(np.abs(ns).sum(0))
   uv=[p[:,[2,1]],p[:,[0,2]],p[:,[0,1]]][direction]
  uv=np.asarray(uv,float).reshape(-1,2)
  for a,b in reversed(self.locals):p=p@a.T+b;norm=unit(norm@np.linalg.inv(a))
  name=self.active+(tag if tag else '_Glass' if code==12 else '')
  self.objs[name].append((p,norm,uv,np.clip(color,0.,1.),f))
 def poly(self,p,c,expect=None,uv=None,mod=None):
  self.put(p,[[0,i-1,i] for i in range(2,len(p))],c,expect=expect,uv=uv,mod=mod)
 def quad(self,a,b,c,d,col,expect=None,uv=None,mod=None):self.put([a,b,c,d],[[0,1,2],[0,2,3]],col,uv=uv,expect=expect,mod=mod)
 def grid(self,p,col,expect=None,cyclic=False,along=False,uv=None,mod=None,norm=None):
  p=np.array(p);h,w=p.shape[:2]
  f=[]
  for i in range(h-1+int(along)):
   for j in range(w-1+int(cyclic)):
    a=i*w+j;b=i*w+(j+1)%w;c=((i+1)%h)*w+(j+1)%w;d=((i+1)%h)*w+j
    f.extend([[a,b,c],[a,c,d]])
  self.put(p,f,col,uv=uv,norm=norm,mod=mod,expect=expect)
 def profile(self,p,d,sections,col,n=12,cap=True,start=0.,u=None,uv=None):
  p=np.array(p,float);a,x,y=axis(d)
  if u is not None:x=unit(u);y=np.cross(a,x)
  ring=oval(n,start)
  def row(t):
   s,r=t[:2];h=r if len(t)<3 else t[2]
   return p+a*s+ring[:,0,None]*r*x+ring[:,1,None]*h*y
  rings=[row(t) for t in sections]
  if type(col)==list:
   for k,c in enumerate(col):
    if c is not None:self.grid(rings[k:k+2],c,cyclic=True)
  else:self.grid(rings,col,cyclic=True,uv=uv)
  if cap:
   self.poly(rings[0],col[0] if type(col)==list else col,-a)
   self.poly(rings[-1],col[-1] if type(col)==list else col,a)
 def pin(self,p,d,r,l,c,n=10,b=.0,cap=True):
  r2=r if np.isscalar(r) else r[1];r1=r if np.isscalar(r) else r[0]
  h=l/2
  prof=[(-h,r1,r2),(h,r1,r2)]
  if b>0:
   b=min(b,r1*.49,h*.79,r2*.49)
   prof=[(-h,r1-b,r2-b),(-h+b,r1,r2),(h-b,r1,r2),(h,r1-b,r2-b)]
  self.profile(p,d,prof,c,n,cap)
 def box(self,p,d,c,mat=None,open_back=False):
  p=np.asarray(p,float);a=np.eye(3) if mat is None else mat
  for k in range(3):
   u=a[:,(k+1)%3]*d[(k+1)%3]*.5;v=a[:,(k+2)%3]*d[(k+2)%3]*.5
   for s in [-1,1]:
    if s==-1 and k==2 and open_back:continue
    q=p+a[:,k]*(s*d[k]*.5)
    self.quad(q-u-v,q+u-v,q+u+v,q-u+v,c,s*a[:,k])
 def panel(self,p,x,y,w,h,deep,c,r=.008,b=.002,n=1,cap=True,back=True):
  p=np.array(p,float);x=unit(np.asarray(x));y=unit(np.asarray(y));d=unit(np.cross(x,y))
  b=min(b,deep*.43,r*.85)
  sides=rr(w,h,r,n);ridge=rr(w-2*b,h-2*b,r-b,n)
  def ring(v,t):return p+x*v[:,0,None]+y*v[:,1,None]+d*t
  face=ring(ridge,deep*.5);bottom=ring(ridge,-deep*.5)
  belt=deep*.5-b
  side1=ring(sides,-belt);side2=ring(sides,belt)
  # The ends are flat while the radiused side retains a flowing highlight.
  if cap:self.poly(face,c,d)
  if back:self.poly(bottom,c,-d)
  self.grid([side1,side2],c,cyclic=True)
  if b>0:
   self.grid([side2,face],c,cyclic=True)
   self.grid([bottom,side1],c,cyclic=True)
 def pipe(self,path,r,col,n=6,closed=False,up=None,caps=True):
  p=np.array(path,float)
  if closed:t=np.roll(p,-1,0)-np.roll(p,1,0)
  else:t=np.gradient(p,axis=0)
  t=unit(t)
  if up is None:up=axis(t[0])[1]
  up=np.asarray(up,float)
  normal=up-t*(up*t).sum(1)[:,None]
  if (np.linalg.norm(normal,axis=1)<.08).any():
   for i in range(len(t)):
    if i:normal[i]=normal[i-1]-t[i]*np.dot(t[i],normal[i-1])
    if np.linalg.norm(normal[i])<=.01:normal[i]=axis(t[i])[1]
  normal=unit(normal)
  v=np.cross(t,normal)
  o=oval(n)
  rad=np.full(len(p),r) if np.isscalar(r) else np.asarray(r)
  nrm=normal[:,None,:]*o[None,:,0,None]+v[:,None,:]*o[None,:,1,None]
  rows=p[:,None,:]+nrm*rad[:,None,None]
  self.grid(rows,col,cyclic=True,along=closed,norm=nrm)
  if not closed and caps:
   self.poly(rows[0],col,-t[0]);self.poly(rows[-1],col,t[-1])
 def band(self,p,x,y,w,h,r,bevel,c,n=3):
  a=rr(w,h,r,n);b=rr(w-bevel*2,h-bevel*2,max(.0001,r-bevel),n)
  rings=[p+x*k[:,0,None]+y*k[:,1,None] for k in [a,b]]
  self.grid(rings,c,np.cross(x,y),cyclic=True)
 def serialize(self,key,out,extra=None):
  data=bytearray();gl={'asset':{'version':'2.0','generator':'North Coast / Workshop'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'buffers':[],'meshes':[],'accessors':[],'bufferViews':[]}
  def attr(a,t='VEC3',typ=5126):
   a=np.ascontiguousarray(a,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[typ])
   index=len(gl['accessors'])
   gl['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=a.nbytes))
   data.extend(a.tobytes())
   data.extend(b'\0'*((-len(data))%4))
   rec=dict(bufferView=index,componentType=typ,count=len(a),type=t)
   if t=='VEC3':rec.update(min=a.min(0).tolist(),max=a.max(0).tolist())
   gl['accessors'].append(rec)
   return index
  tris=0;stats={}
  for i,(name,layers) in enumerate(self.objs.items()):
   arrays=[np.concatenate(k) for k in list(zip(*layers))[:4]]
   pt,norm,uv,c=arrays
   assert len(pt)==len(uv)==len(c)==len(norm) and np.isfinite(np.c_[pt,norm,c,uv]).all(),(key,name)
   assert np.abs(np.linalg.norm(norm,axis=-1)-1).max()<.003
   pivot=self.pivots.get(name.split('_Glass')[0],O)
   a=dict(POSITION=attr(pt-pivot),NORMAL=attr(norm),TEXCOORD_0=attr(uv,'VEC2'),COLOR_0=attr(c,'VEC4'))
   offsets=np.cumsum([0]+[len(g[0]) for g in layers[:-1]])
   faces=np.concatenate([g[-1]+s for g,s in zip(layers,offsets)])
   assert faces.max()<len(pt)
   primitive=dict(attributes=a,indices=attr(faces.flatten(),'SCALAR',5123 if len(pt)<65535 else 5125))
   gl['meshes'].append(dict(name=name,primitives=[primitive]))
   gl['nodes'].append(dict(mesh=i,name=name,translation=pivot.tolist()))
   gl['scenes'][0]['nodes'].append(i)
   stats[name]=len(faces);tris+=len(faces)
  if extra is not None:gl['extras']=extra
  gl['buffers']=[dict(byteLength=len(data))]
  j=json.dumps(gl,separators=(',',':')).encode()
  j+=b' '*((-len(j))%4)
  whole=struct.pack('<4s4I',b'glTF',2,28+len(data)+len(j),len(j),0x4e4f534a)+j+struct.pack('<I4s',len(data),b'BIN\0')+data
  dest=Path(out)/(key+'.glb')
  if not dest.exists() or dest.read_bytes()!=whole:dest.write_bytes(whole)
  print(key, len(gl['nodes']),len(whole),tris,stats,flush=True)
  return stats
