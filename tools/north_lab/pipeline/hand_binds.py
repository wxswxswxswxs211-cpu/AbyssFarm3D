"""Bake the two-handed skin template for North. Run from north_lab with
python pipeline/hand_binds.py PATH_TO_MAKEHUMAN_BASE.OBJ  (requires NumPy).

The input mesh is the CC0 MakeHuman base, Data Collection AB, September
2020, distributed with MPFB system assets. No runtime dependency on MPFB.
Bake one hand in wrist space (millimetres), then reflect it at bind time.
"""
import sys
import json
import hashlib
from collections import defaultdict
from pathlib import Path

import numpy as np

source = Path(sys.argv[1])
expected = "8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c"
if hashlib.sha256(source.read_bytes()).hexdigest() != expected:
    raise ValueError("The source topology has changed; review the anatomical loops")

v, groups = [], defaultdict(list)
for line in source.read_text().splitlines():
    row = line.split()
    if not row:
        continue
    if row[0] == 'v':
        v.append([float(value) for value in row[1:4]])
    elif row[0] == 'g':
        label = row[1]
    elif row[0] == 'f':
        groups[label].append([int(item.split('/')[0])-1 for item in row[1:]])
v = np.array(v)
faces = np.array(groups['body'])
adj = defaultdict(set)
for a, b in zip(faces.flat, np.roll(faces,-1,axis=1).flat):
    adj[a].add(b)
    adj[b].add(a)


def unit(p):
    return p / np.linalg.norm(p)


def middle(name):
    return v[np.array(groups['joint-r-' + name]).flatten()].mean(axis=0)


def loop(a, b):
    """Follow opposite quad edges until returning to the first vertex."""
    ring = [a]
    while b != ring[0]:
        assert b not in ring and len(adj[b]) == 4
        ring.append(b)
        (c,) = [i for i in adj[b] if i != a and len(adj[a] & adj[i]) == 1]
        a, b = b, c
    return ring


def flood(ring, tip):
    visited = set(ring)
    todo = [tip]
    while todo:
        i = todo.pop()
        if i not in visited:
            visited.add(i)
            todo.extend(adj[i] - visited)
    return visited


def smooth(a, b, h):
    u = min(1., max(0., (h-a)/(b-a)))
    return u*u*(3.-2.*u)


wrist = middle('hand')
digits = np.array([[middle(f'finger-{i+1}-{j+1}') for j in range(4)] for i in range(5)])
z = unit(digits[2,0]*.65 + digits[3,0]*.35 - wrist)
x = unit(np.cross(digits[1,0] - digits[4,0], z))
basis = np.array([x, np.cross(z,x), z]).T
p = (v - wrist) @ basis * 100.
joints = (digits - wrist) @ basis * 100.

# Cylindrical forearm seam. Distribute the small mismatch at the first
# three loops along the wrist. The palmar arch and the thumb web stay intact.
ring = loop(3549,3555)
ring = [ring[(9-i) % 20] for i in range(20)]
hand = flood(ring, 3903)
ids = ring + sorted(hand - set(ring))
mapping = {i:n for n,i in enumerate(ids)}
quads = [[mapping[i] for i in f] for f in faces if all(i in hand for i in f)]
assert len(ids)==1609 and len(quads)==1598
for i in ids:
    blend = smooth(42., 0., p[i,2])
    p[i,0] -= 6.2 * blend
    p[i,1] += 1.3 * blend
    p[i,:2] *= 1. + .13 * blend
    if i not in ring:
        p[i,2] = max(6.,p[i,2])
for n,i in enumerate(ring):
    a = n*np.pi/10.
    p[i] = [20.5*np.cos(a), 28.5*np.sin(a), 0.]
triangles = []
normals = np.zeros_like(p)
for a,b,c,d in quads:
    # Use a short diagonal for the highly domed fingernail and joint loops.
    if np.linalg.norm(p[ids[a]]-p[ids[c]]) > np.linalg.norm(p[ids[b]]-p[ids[d]]):
        a,b,c,d = b,c,d,a
    for tri in ([a,b,c],[a,c,d]):
        ai,bi,ci = [ids[i] for i in tri]
        n = np.cross(p[bi]-p[ai],p[ci]-p[ai])
        assert np.linalg.norm(n) > .00001
        normals[[ai,bi,ci]] += unit(n)
        triangles += tri[::-1]  # clockwise in Godot
# One complete loop per digit. No nearest-bone leakage across tightly
# spaced fingers. Let the metacarpals carry some of their surrounding web.
limits = [(3171,3674,2680),(3255,3265,1927),(3269,3275,2145),
          (3281,3284,2311),(3277,3307,2529)]
belongs = {}
for f,(a,b,tip) in enumerate(limits):
    region = flood(loop(a,b), tip)
    assert len(region) == (192 if not f else 270)
    for i in region:
        belongs[i] = f


def profile(i):
    pt = p[i]
    # Slot zero is the hand. Other slots are proximal to distal (three
    # per digit). Smooth, normalized weights survive skin quantization.
    weights = {0:1.}
    nail = fold = 0.
    if i in belongs:
        f = belongs[i]
        key = 3*f+1
        chain = joints[f]
        ray = unit(chain[3]-chain[0])
        h = np.dot(pt-chain[0],ray)
        q1,q2,tip = (chain[1:]-chain[0]) @ ray
        knuckle = smooth(-13.,16.,h) if f else smooth(-8.,34.,h)
        mid = smooth(q1-7.4, q1+7.4, h)
        end = smooth(q2-5.7, q2+5.7, h)
        weights = {0:1.-knuckle, key:knuckle*(1.-mid),
                   key+1:knuckle*(mid-end), key+2:knuckle*end}
        fold = max(smooth(4.3,0.,abs(h-q1)),smooth(3.1,0.,abs(h-q2)))
        # The base has a modelled nail bed, cuticle and a tiny free edge.
        last = unit(chain[3]-chain[2])
        up = unit(np.cross(last,np.cross([0,1,0],last)))
        lateral = np.cross(up,last)
        axial, side = ((up,lateral) if not f else (-lateral,up))
        height = np.dot(pt-chain[2],axial)
        half = [6.9,5.5,5.7,5.2,4.5][f]
        t = (h-q2)/(tip-q2)
        lateral_distance = abs(np.dot(pt-chain[2],side))
        if f and ((i in range(2068+192*(f-1),2080+192*(f-1))) or
                  i in range(2822+39*(f-1),2825+39*(f-1)) or
                  i in range(2978+39*(f-1),2981+39*(f-1))):
            nail = 1.+smooth(.78,.97,t)
        elif not f:
            nail = smooth(1.,4.,height)*smooth(.30,.55,t)*smooth(8.,5.,lateral_distance)
            nail *= 1.+smooth(.78,.97,t)
        if t>.32 and nail==0:
            fold = max(fold,.52*smooth(1.5,4.2,height)*smooth(half+2.,half,lateral_distance))
    elif pt[2] > 16.:
        # Preserve the thumb saddle rather than collapsing the entire web
        # when opposing the thumb. Give both sides of the interdigital folds
        # a share of each neighbouring phalanx.
        thumb = smooth(13.,37.,pt[1])*smooth(14.,36.,pt[2])*smooth(82.,53.,pt[2])
        thumb *= smooth(-5.,19.,pt[0])*.91
        values = [(thumb,1)]
        for f in range(1,5):
            base = joints[f,0]
            lateral = abs(pt[1]-base[1])
            fall = smooth(-17.,11.,pt[2]-base[2])*smooth(21.,6.,lateral)
            values.append((fall,1+3*f))
        total = sum(x[0] for x in values)
        for w,slot in sorted(values,reverse=True)[:3]:
            weights[slot] = w/max(1.,total)
            weights[0] -= weights[slot]
    packet = sorted([(float(w),k) for k,w in weights.items() if w>.0001],reverse=True)
    assert 1<=len(packet)<=4
    while len(packet)<4:
        packet.append((0.,0))
    total = sum(w for w,k in packet)
    return [*[k for w,k in packet], *[round(w/total,5) for w,k in packet],
            round(nail,3), round(fold,3)]


out = dict(joints=joints.round(4).tolist(), triangles=triangles,
           points=[p[i].round(3).tolist() + unit(normals[i]).round(5).tolist() +
                   profile(i) for i in ids])
target = Path('finishes/field_hand.txt')
target.write_text(json.dumps(out, separators=(',',':'))+'\n',encoding='ascii',newline='\n')
print(len(ids), 'vertices,', len(triangles)//3, 'triangles per hand,',
      sum(row[-2] > .5 for row in out['points']), 'nail vertices')
