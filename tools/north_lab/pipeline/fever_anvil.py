"""Build asymmetric left arms for the North Shore infected.

Run from the lab under the same environment as fever_mesh.py. The source
is our existing clothed and short-sleeved male patrol at each distance.
All anatomical measurements live in the undeformed skeleton's frame.
Only vertices near the left arm change. Preserve rest-space cloth samples,
wound rings, side masks, and bind indices. No skeleton scaling at runtime.
"""
from fever_mesh import Source, norm, ramp, binary, combine, subset, palms
import numpy as np


def refine(section):
    # Split long edges only on the silhouette in the first LOD. Resolve
    # an edge once, including neighbours across the shoulder transition.
    pos = section["POSITION"]
    ix = section["I"].astype(int)
    kind = np.rint(section["COLOR_0"][:, 0] * 63).astype(int)
    near = (pos[:, 0] > .169) & (pos[:, 1] > 1.029) & np.isin(kind, [10, 11, 15, 20])
    edges = np.unique(np.sort(np.vstack([ix[:, [n, (n+1) % 3]] for n in range(3)]), axis=1), axis=0)
    lengths = np.linalg.norm(pos[edges[:, 0]]-pos[edges[:, 1]], axis=1)
    # Keep the wound rims untouched, including duplicate vertices that
    # seal the stump on the two sides of the cut.
    edges = edges[near[edges].all(axis=1) & (lengths > .041) & (kind[edges[:, 0]] != 20)]
    ring = pos[kind == 20].round(5)
    locked = {tuple(v) for v in ring}
    edges = np.array([(a,b) for a,b in edges if not (tuple(pos[a].round(5)) in locked and tuple(pos[b].round(5)) in locked)])
    mid = {tuple(edge): i+len(pos) for i,edge in enumerate(edges)}
    triangles = []
    for face in ix:
        pieces = [list(face)]
        for j in range(3):
            a,b = face[j],face[(j+1)%3]
            p = mid.get((min(a,b),max(a,b)))
            if p is None:
                continue
            for k,tri in enumerate(pieces):
                if a in tri and b in tri:
                    c = tri[(tri.index(b)+1)%3]
                    pieces[k] = [a,p,c]
                    pieces.append([p,b,c])
                    break
        triangles.extend(pieces)
    jt, wt = section['JOINTS_0'],section['WEIGHTS_0']
    influences = np.zeros((len(edges), 60))
    for i in range(2):
        np.add.at(influences,(np.arange(len(edges))[:,None],jt[edges[:,i]]),wt[edges[:,i]])
    joints = np.argsort(-influences,axis=1)[:,:4]
    weights = np.take_along_axis(influences,joints,axis=1)
    for k in section:
        if k in ['JOINTS_0','WEIGHTS_0','I']:
            continue
        attr = section[k][edges].mean(axis=1)
        section[k] = np.vstack([section[k],norm(attr) if k=='NORMAL' else attr])
    section["JOINTS_0"] = np.vstack([jt,joints.astype(jt.dtype)])
    section["WEIGHTS_0"] = np.vstack([wt,weights/weights.sum(axis=1)[:,None]]).astype('f')
    section["I"] = np.asarray(triangles, dtype=np.uint32)


class Form:
    def __init__(self, factory):
        inv = factory.arr(factory.d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        bones = np.linalg.inv(inv)
        names = factory.joints()
        self.a,self.b,self.c = [bones[names.index(k+'_l'),:3,3].astype(float)
                               for k in ['upperarm','lowerarm','hand']]
        self.axis = norm(self.c-self.a)
        self.d = (self.b-self.a)@self.axis
        self.length = (self.c-self.a)@self.axis
        self.side = norm(np.cross([0.,0.,1.], self.axis))
        self.front = np.cross(self.axis,self.side)

    def shape(self,p,coat):
        # Offset from a continuous centreline running through the elbow.
        d = (p-self.a)@self.axis
        t = d/self.d
        t = np.where(d>self.d, 1.+(d-self.d)/(self.length-self.d), t)
        centre = self.a+np.outer(d,self.axis)
        hump = np.minimum(t,2.-t).clip(0.,1.)
        centre += np.outer(hump,(self.b-self.a-self.axis*self.d))
        v = p-centre
        r = np.linalg.norm(v,axis=1)
        side = norm(v)@self.side
        front = norm(v)@self.front
        angle = np.arctan2(front,side)
        def bulge(peak,spread):
            return np.exp(-((t-peak)/spread)**2)
        # The deltoid wraps higher around the outside. The triceps peaks
        # behind the humerus, and the flexor bundle winds towards the wrist.
        shoulder = bulge(.154,.277)*(.049+.024*side-.007*front)
        upper = bulge(.587,.285)*(.062+.018*np.cos(angle*2.91+.82)+.012*front)
        extensor = bulge(.486,.29)*(.014-.013*front)
        elbow = bulge(1.,.145)*(.017-.009*front)
        lower = bulge(1.307,.303)*(.064+.017*np.cos(angle*2.+2.7*t)+.009*side)
        tendon = bulge(1.63,.318)*(.029+.005*np.cos(angle*4.+5.51*t))
        wrist = bulge(1.966,.201)*.013
        bulk = shoulder+upper+extensor+elbow+lower+tendon+wrist
        if coat:
            # Shredded jacket above the split cuff gives way to skin.
            # Underneath it the elbow and forearm follow the same profile
            # the player sees when recovering the outer garment.
            bulk -= .018*ramp(.422,.97,t)*(1.-ramp(1.728,2.03,t))
        weight = ramp(.119,.235,p[:,0])*ramp(-.18,.154,t)
        weight *= 1.-ramp(.117,.198,r)
        weight *= 1.-ramp(1.872,2.075,t)
        amount = bulk*weight/np.sqrt(r*r+.00085)
        scaled = p + v*amount[:,None]
        return scaled, t, weight

    def mold(self,raw,coat,level):
        garment = {k:v for k,v in raw.items() if k!='targets'}
        keep = np.rint(garment["COLOR_0"][:,0]*63)!=16
        data = subset(garment,garment["I"][keep[garment["I"]].all(axis=1)])
        if not level:
            refine(data)
        p = data['POSITION'].astype(float)
        q,t,weight = self.shape(p,coat)
        # Transport the source normals with the cofactor matrix so UV seams
        # and the shading of the unmodified right side both remain intact.
        ex,ey,ez = [self.shape(p+offset,coat)[0]-self.shape(p-offset,coat)[0]
                    for offset in np.eye(3)*.00053]
        cof = np.stack([np.cross(ey,ez), np.cross(ez,ex), np.cross(ex,ey)], axis=-1)
        n = np.einsum('nij,nj->ni',cof,data['NORMAL'])
        n /= np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-18)
        data['NORMAL'] = np.where((weight>0.)[:,None] | np.any(q!=p,axis=1,keepdims=True),n,data['NORMAL']).astype('f')
        data['POSITION'] = q.astype('f')
        tag = np.rint(data['COLOR_0'][:,0]*63)
        use = np.isin(tag,[10,11,15]) & (weight>0.)
        data['COLOR_0'][use,1] = np.clip(t[use]*.463,0.,1.)
        assert np.array_equal(q[p[:,0]<0],p[p[:,0]<0])
        assert np.isfinite(data['NORMAL']).all()
        assert np.all(np.linalg.norm(q-p,axis=1)<.169)
        assert (np.ptp(data['COLOR_0'][data['I'],2],axis=1)<.001).all()
        print(len(raw['I']),len(data['I']),float(np.linalg.norm(q-p,axis=1).max()))
        return data


def bake():
    cloth = Source('fever_m')
    bones = Source('field_suit_ilya')
    assert cloth.joints() == bones.joints()+['mandible']
    form = Form(cloth)
    patterns = {}
    for name,base in [('anvil','work'), ('anvil_under','summer')]:
        patterns[name] = [combine([form.mold(cloth.part[base+str(i)],base=='work',i),
                                   palms(bones,False,i,large=True)]) for i in range(3)]
    binary('anvil_m.glb',bones,patterns)


if __name__ == '__main__':
    bake()
