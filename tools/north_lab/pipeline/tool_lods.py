"""Index-only, endpoint-constrained reduction of the author's tool meshes.

Run on .blank files from bake_tools.gd. Positions are never regenerated.
Export corner offsets, not absolute indices, so that the light-field seams
added in the next step are retained. Requires the same packages as optical.
"""
from pathlib import Path
import sys, os, struct
import numpy as np
from optical import load_parts

def unit(a):
    return a / np.maximum(1e-16, np.linalg.norm(a, axis=-1, keepdims=True))

def length2(a):
    return (a*a).sum(axis=-1)

def face_norm(p, f):
    a, b, c = p[f].transpose(1, 0, 2)
    return np.cross(c-a, b-a)

def quadrics(p, f):
    # Plane deviation, plus a supporting plane across each open lip.
    n = face_norm(p, f)
    length = np.linalg.norm(n, axis=-1)
    n = unit(n)
    base = np.column_stack([n, -np.sum(n*p[f[:, 0]], axis=1)])
    quad = np.zeros((len(p), 4, 4))
    values = (base[:, :, None]*base[:, None, :])*np.maximum(.025, length[:, None, None])**.52
    for v in f.T:
        np.add.at(quad, v, values)
    edges = np.sort(np.stack([f, np.roll(f, -1, 1)], axis=2).reshape(-1, 2),axis=1)
    e, which, owners = np.unique(edges, axis=0, return_counts=True, return_index=True)
    a, b = e[owners == 1].T
    norm = unit(np.cross(p[b]-p[a], n[which[owners == 1]//3]))
    guard = np.column_stack([norm, -np.sum(norm*p[b], axis=1)])
    extra = (guard[:, :, None]*guard[:, None, :])*np.maximum(.16, length2(p[a]-p[b]))[:,None,None]**.31
    for v in a, b:
        np.add.at(quad, v, extra*.73)
    # Give the far corners of the silhouette extra mass. A hinge or
    # butterfly handle can carry more of the outline than the main part.
    directions = unit(np.array([(i,j,k) for i in (-1.,0.,1.) for j in (-1.,0.,1.) for k in (-1.,0.,1.) if i or j or k]))
    lo, hi = p[f].min((0,1)), p[f].max((0,1))
    at = np.argmax(((p[f.ravel()]-lo)/np.maximum(.001,hi-lo))@directions.T, axis=0)
    for v in f.ravel()[at]:
        delta = np.column_stack([np.eye(3), -p[v]])
        quad[v] += delta.T @ delta * .77
    return quad

def step(p, f, q, wanted, bounds):
    # One nonoverlapping batch. Every accepted edge is an existing edge
    # of this part. Close-by parallel pieces cannot jump across a gap.
    edges = np.stack([f, np.roll(f, -1, 1)], axis=2).reshape(-1, 2)
    key = np.minimum(*edges.T)*len(p)+np.maximum(*edges.T)
    e = np.unique(key)
    a, b = e//len(p), e%len(p)
    def loss(i,j):
        trial = np.column_stack([p[j],np.ones_like(j)])
        return np.einsum('ij,ijk,ik->i',trial,q[i],trial)
    ab, ba = loss(a,b), loss(b,a)
    cost = np.maximum(.0, np.minimum(ab,ba)) + length2(p[a]-p[b])*.00135
    first, last = np.where(ab<=ba,a,b), np.where(ab<=ba,b,a)
    order = np.argsort(cost,kind='stable')
    used = set()
    discard = []
    keep = []
    for i in order:
        u, v = int(first[i]), int(last[i])
        if u in used or v in used:continue
        discard.append(u)
        keep.append(v)
        used.add(u);used.add(v)
        if len(keep)>=max(1, (len(f)-wanted)//2):break
    change = np.arange(len(p))
    change[discard] = keep
    before = face_norm(p,f)
    after = face_norm(p,change[f])
    # Refuse winding flips on surviving facets, unless all other edges
    # were rejected. Degenerate faces are removed below.
    bad = ((before*after).sum(axis=-1)<-1e-12)
    if bad.any():
        original = change.copy()
        locked = f[bad].ravel()
        change[locked] = locked
        if np.all(change[discard] == discard):change = original
    # Preserve the two axial endpoints even when their entire island
    # would collapse in this batch (a guard, the handle end or a pin).
    candidate = change[f]
    valid = candidate[length2(face_norm(p,candidate))>1e-11]
    if len(valid):
        xyz = p[valid.ravel()]
        lower, upper = bounds
        low = xyz.min(axis=0)>lower
        high = xyz.max(axis=0)<upper
        if low.any() or high.any():
            locks = np.any(((p[f]<=lower)&low)|((p[f]>=upper)&high),axis=(1,2))
            frozen = f[locks].ravel()
            change[frozen] = frozen
    gone = np.flatnonzero(change != np.arange(len(p)))
    np.add.at(q, change[gone], q[gone])
    f = change[f]
    return f, length2(face_norm(p,f))>1e-11

def restore(p, faces, originals, keep, raw, normals, corners):
    # Reproject onto original split normals and materials at each endpoint.
    n = unit(face_norm(p, faces))
    out = np.empty_like(faces)
    for i,(tri,old) in enumerate(zip(faces,keep)):
        for j,v in enumerate(tri):
            old_corner = 3*old+j
            if originals[old,j]==v:
                out[i,j]=old_corner
                continue
            choices=corners[v]
            align=normals[choices]@n[i]
            matches=raw[choices,0]==raw[old_corner,0]
            colors=length2(raw[choices,1:]-raw[old_corner,1:])
            out[i,j]=choices[np.argmax(align+.92*matches-.77*colors)]
        # Place the common finish first for the flat material selector.
        tiles = raw[out[i],0]
        if tiles[0]!=tiles[1] and tiles[1]==tiles[2]:out[i]=np.roll(out[i],-1)
    return out

def reduce(part, stock, fixed_signs=False):
    v, n, source, block = part
    if len(source)<92:return []
    ref = source.ravel()
    if fixed_signs:
        # A workshop label can still be readable at six metres. Pin the
        # two printed triangles and keep their UV corners out of the
        # edge-collapse candidates. Never smear ink over the frame.
        printed = np.all(stock[source,0] == 27, axis=1)
        # Keep the upper planks whole as well. A diagonal collapse on
        # a long, thin plank looks like a widening gap through the bench.
        planks = np.all((stock[source,0] == 5) & (n[source,1] > .99), axis=1)
        block = block & ~(printed | planks)
    ids = np.flatnonzero(block)
    if not len(ids):return []
    # Weld geometry only during error estimation. Corner UVs are retained.
    _, idx, group = np.unique(np.rint(v.astype(float)*500.).astype(int),axis=0,return_index=True,return_inverse=True)
    p = v[idx].astype(np.float64)
    original = group.ravel()[source]
    corners=[[] for _ in p]
    for i,j in enumerate(original.ravel()):
        if block[i//3]:corners[j].append(i)
    corners=[np.array(x, dtype=np.int32) for x in corners]
    f=original[ids].copy()
    q=quadrics(p,f)
    result=[]
    detail=np.flatnonzero(~block)
    stamp=np.column_stack((3*detail,3*detail+1,3*detail+2))
    initial = np.ptp(p[f],axis=(0,1))
    bounds = (p[f].min((0,1)) + .052*initial, p[f].max((0,1)) - .052*initial)
    before = len(source)
    for level, scale in enumerate((.495,.223,.101,.046)):
        extra=stamp if level==0 or fixed_signs else stamp[:0]
        goal = max(28,round(len(source)*scale)-len(extra))
        if goal+len(extra)>before*.82:continue
        for _ in range(42):
            if len(f)<=goal:break
            prior = len(f)
            trial, keep = step(p,f,q,goal,bounds)
            candidate = trial[keep]
            if not len(candidate) or len(candidate)>=prior:break
            # Keep the last valid pass when a single surviving scabbard
            # rim or rivet would otherwise disappear on the next pass.
            size = np.ptp(p[candidate],axis=(0,1))
            ratio = np.divide(size,initial,out=np.ones(3),where=initial>.0001)
            if ratio.min()<.89:break
            f, ids = candidate, ids[keep]
        new=restore(p,f,original,ids,stock[ref],n[ref],corners)
        new=np.concatenate((new,extra))
        if len(new)>=.82*before:break
        result.append(new.astype('<u4'))
        before=len(new)
    return result

def bake(key,root):
    listing=[]
    with (root/(key+'.stock')).open('rb') as stock,(root/(key+'.steps')).open('wb') as record:
        for part in load_parts(root/(key+'.blank')):
            pigment=np.frombuffer(stock.read(len(part[0])*16),'<f4').reshape(-1,4)
            levels=reduce(part,pigment,fixed_signs=key.startswith('bay_'))
            listing.append([len(part[2])] + [len(i) for i in levels])
            record.write(struct.pack('<I',len(levels)))
            for entry in levels:
                record.write(struct.pack('<I',entry.size))
                record.write(entry.tobytes())
        assert not stock.read(1)
    print(key,listing,flush=True)
if __name__=='__main__':
    for k in sys.argv[1:]:
        assert k.isidentifier()
        bake(k,Path(os.environ['NORTH_QA_PROOF']))
