"""North Coast, duty kit construction, in millimetres.

Run beside fever_mesh.py using the same isolated output directory.
Nothing in the game installation is a source mesh for these parts.
The index of the four spine joints is looked up in the existing GLB.
"""
import math
import numpy as np
from fever_mesh import Source, binary, combine, pack, smooth_normals, ramp

# Values 1..26 are the fabric and hardware selectors in issued_webbing.
NYLON, TAPE, RUBBER, METAL, LAMP, PRESS, LABEL, CREST = range(1, 9)
SHELL, LEAF, SEAM, FLAG, COMMS, CORD, PATCH, GLOVE = range(9, 17)
LINEN, APRON, STRIPE, CANVAS, ZIP, BOTTLE, BIND, FIELD, PLATE, COVER = range(17, 27)


def signed(v, p):
    return np.sign(v) * abs(v) ** p


def unit(v):
    length = np.linalg.norm(v)
    assert length > 1e-7
    return v / length


class Pattern:
    def __init__(self, source, sex, tier):
        self.names = source.joints()
        self.female = sex == 'f'
        self.tier = tier
        self.pieces = []
        self.mode = 'spine'

    def mesh(self, points, triangles, material, uv=None, tint=0.):
        p = np.asarray(points, 'f') * .001
        ix = np.asarray(triangles, 'i').reshape(-1, 3)
        a, b, c = p[ix].transpose(1, 0, 2)
        assert np.min(np.linalg.norm(np.cross(b-a,c-a), axis=1)) > 1.0e-10
        if uv is None:
            uv = np.column_stack((p[:,0]+p[:,2]*.6, p[:,1]))
        n = smooth_normals(p, ix)
        if self.mode == 'head':
            part = pack(p, n, uv, ix, material, self.names.index('head'), detail=tint)
        else:
            # Continuous weights at the waist, rib cage, and shoulder line.
            y = p[:,1]
            w = np.column_stack([np.interp(y, [low,high], [0.,1.]) for low,high in
                                 ((.949,1.087), (1.09,1.226), (1.235,1.373))])
            w = np.column_stack((1-w[:,0], w[:,0]-w[:,1], w[:,1]-w[:,2], w[:,2]))
            j = np.tile([self.names.index(k) for k in ('pelvis','spine_01','spine_02','spine_03')], (len(p),1))
            part = pack(p, n, uv, ix, material, j, w, detail=tint)
        self.pieces.append(part)

    def bands(self, rings, mat, closed=True, ends=False, tint=0.):
        n = len(rings[0])
        faces = []
        uv = []
        pts = []
        for i,row in enumerate(rings):
            assert len(row)==n
            for j,p in enumerate(row):
                pts.append(p)
                uv.append((j/(n-1),1-i/(len(rings)-1)))
                if i==0 or (not closed and j==n-1):
                    continue
                a=(i-1)*n+j
                b=(i-1)*n+(j+1)%n
                faces.extend(((a,b,b+n),(a,b+n,a+n)))
        if ends:
            for start, edge in [(0, -1), ((len(rings)-1)*n, 1)]:
                for j in range(1,n-1):
                    tri = (start,start+j,start+j+1)
                    faces.append(tri if edge>0 else tri[::-1])
        self.mesh(pts, faces, mat, uv, tint)

    def loft(self, profile, mat, size=(20,12,8), exp=1., closed=True, ends=False, warp=None, angle=math.pi, tint=0.):
        n=size[self.tier]
        rings=[]
        for k,(y,x,z,rx,rz) in enumerate(profile):
            row=[]
            for j in range(n):
                u=angle*(2*j/(n if closed else n-1)-1.)
                s,c=math.sin(u),math.cos(u)
                pt=np.array([x+rx*signed(s,exp),y,z+rz*signed(c,exp)],'d')
                if warp:pt=warp(pt,k,s,c,u)
                row.append(pt)
            rings.append(row)
        self.bands(rings,mat,closed,ends,tint)

    def panel(self, center, width, height, depth, mat, yaw=0., tilt=0., tint=0.):
        # Soft corners and rolled lip around a loaded pocket, not a cube.
        x,y,z=center
        c,s=math.cos(yaw),math.sin(yaw)
        def turn(p,*_):
            dx,dy,dz=p
            return x+dx*c+dz*s,y+dy,z+dz*c-dx*s+dy*tilt
        profile=[(-.5, .78),(-.421,1.),(.413,1.),(.5,.83)] if self.tier==0 and max(width,depth)>77 else [(-.5,1.),(.5,1.)]
        self.loft([(h*height,0.,0.,r*width/2.,r*depth/2.) for h,r in profile],mat,
                  (8 if max(width,depth)>44 else 6,6,6),.398,ends=True,warp=turn,tint=tint)

    def belt(self, path, width, thick, mat, right=(1,0,0), tint=0.):
        bands=[]
        points=np.array(path,'d')
        for j,v in enumerate(points):
            tangent=unit(points[min(len(path)-1,j+1)]-points[max(0,j-1)])
            out=unit(np.cross(np.array(right), tangent))
            across=unit(np.cross(tangent,out))
            bands.append([v+width*a*across+thick*b*out for a,b in
                          ((-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5))])
        self.bands(bands, mat, ends=True,tint=tint)

    def tab(self,a,b,c,d,mat,tint=0.):
        self.mesh([a,b,c,d],[(0,1,2),(2,1,3)],mat,[(0,1),(1,1),(0,0),(1,0)],tint)

    def crown(self, helmet):
        self.mode='head'
        # Both temple and occipital skirt use the measured skull centre.
        z=-61 if self.female else -71
        w=99 if self.female else 106
        length=126 if self.female else 134
        def warp(p,k,s,c,u):
            forehead=max(0.,c)**1.9
            side=math.exp(-((c+.13)/.42)**2)
            y=p[1]
            weight=max(0.,min(1.,(1754-y)/124.))
            p[1]+=weight*(89*forehead-26*side+12*c)
            p[0]+=s*side*weight*6.
            return p
        if helmet:
            rows=[(1618,.932),(1621,.99),(1637,1.02),(1686,1.),(1720,.974),(1751,.899),
                  (1777,.742),(1794,.51),(1804,.288),(1807,.071)]
            if self.tier:rows=[rows[k] for k in ([0,2,3,5,6,7,9] if self.tier==1 else [1,3,5,7,9])]
            self.loft([(y,0,z,r*w,r*length) for y,r in rows], SHELL, (32,22,16), ends=True, warp=warp)
            self.loft([(y,0,z,r*w,r*length) for y,r in [(1614,.972),(1618,1.019),(1629,1.03)]],
                      RUBBER,(32,22,16),warp=warp)
            # Elastic retention band and cloth keeper tabs.
            if self.tier<2:
                self.loft([(y,0,z,r*w,r*length) for y,r in [(1668,1.027),(1673,1.03),(1693,1.022)]],
                          LEAF,(32,22,14),warp=warp)
            for side in (-1,1):
                if self.tier<2:
                    self.belt([(side*82,1649,6),(side*75,1592,16),(side*46,1551,20),(side*28,1534,19),(0,1531,19)],14,5,CORD,(0,0,1))
                    self.belt([(side*88,1622,z-42),(side*78,1590,z+13),(side*71,1578,z+65)],10,3,CORD,(0,0,1))
                    self.panel((side*(w+6),1631,z-13),9,20,52,RUBBER)
                if self.tier==0:
                    for dz in [-32,35]:
                        self.panel((side*(w+8),1641,z+dz),8,9,10,METAL)
                    self.panel((side*72,1580,12),10,18,22,RUBBER)
                    self.belt([(side*62,1777,z+12),(side*91,1742,z+24),(side*(w-1),1697,z+25)],18,6,TAPE,(0,0,1))
            if self.tier<2:
                self.panel((0.,1739.,z+length-6),51,52,12,TAPE,tilt=-.38)
                self.panel((0.,1730.,z+length+2),32,20,16,METAL,tilt=-.38)
                self.panel((0.,1736.,z+length+6),24,16,12,RUBBER,tilt=-.38)
        else:
            # Dark patrol service cap with piped peak, crown, visor and shield.
            self.loft([(1684,0,z,w*.96,length*.91),(1712,0,z,w*.99,length*.92),
                       (1730,0,z,1.17*w,1.04*length),(1749,0,z+2,1.22*w,1.1*length),
                       (1773,0,z,1.15*w,length*1.02),(1781,0,z,w*.64,length*.68),
                       (1783,0,z,4.,6.)], NYLON,(28,18,10),ends=True,
                      warp=lambda p,k,s,c,u:p+np.array([0.,7.*c+(8.*c if k>1 else 0.),0.]))
            self.loft([(1678,0,z,w*.96,.93*length),(1684,0,z,w*.973,.93*length),(1712,0,z,w,.951*length)],
                      RUBBER,(28,18,10),warp=lambda p,k,s,c,u:p+np.array([0.,8.*c,0.]))
            self.loft([(1689,0,z,w*.95,length*.895),(1677,0,z+7,w,length*1.18),
                       (1659,0,z+16,w*.98,length*1.331),(1655,0,z+16,w*.975,length*1.331)],
                      RUBBER,(20,14,9),angle=1.233,closed=False,
                      warp=lambda p,k,s,c,u:p+np.array([0.,9.*c-6.*s*s,-24.*s*s]))
            if self.tier<2:
                for y,r,h in [(1710,1.01,6),(1760,1.21,3)]:
                    self.loft([(y,0,z,r*w,r*length*.943),(y+h,0,z,r*w,r*length*.943)],PRESS,(26,16,10),warp=lambda p,k,s,c,u:p+np.array([0.,c*(8. if h==6 else 12.),0.]))
                q=z+length*1.119
                self.panel((0,1740,q-4),36,46,12,PRESS,tilt=.39)
                self.panel((0,1740,q+3),22,29,8,CREST,tilt=.39)
                self.panel((0,1740,q+9),9,17,5,PRESS,tilt=.39)

    def shell(self, army, big=False):
        f=self.female
        # Four separate profiles: flat patrol vest, raised soldier plates
        # and a larger version for the boiler suit cut. Leave the axilla
        # open so a lifted or missing arm never drags the chest panel.
        top=1391 if army else 1403
        low=1061 if army else 1036
        w=174 if f else 191
        front=(153 if big else 108 if f else 111)+(8 if army else 0)
        back=(-259 if big else -231 if f else -246)
        a=front
        b=back
        def hoop(y,rx,fore,aft):
            return y,0,(fore+aft)*.5,rx,(fore-aft)*.5
        body=[hoop(low,w*.946,a-4,b+24),hoop(low+10,w*.969,a+4,b+15),
              hoop(1139,w,a+5,b+11),hoop(1214,w*1.05,a+5,b),
              hoop(1260,w*1.068,a+4,b),hoop(1313,w*1.027,a-2,b+1),
              hoop(1365,w*.873,a-17,b+4),hoop(top,w*.69,a-33,b+15)]
        if self.tier==2:body=[body[k] for k in [0,3,4,7]]
        cloth=PLATE if army else NYLON
        self.loft(body,cloth,(24,16,10),.787,ends=True)
        # An embedded bevel is flush with the breast panel and rear pad.
        if self.tier<2:
            for face in [-1,1]:
                z=(a+2 if face==1 else b-2)
                prof=[(1103,.94,-13),(1118,1.,-3),(1298,1.,-4),(1361,.72,-17),(1379,.66,-29)]
                self.loft([(y,0,z+face*d,145*r,29*r) for y,r,d in prof],cloth,(12,9,6),.511,ends=True,tint=.31)
        for side in [-1.,1.]:
            strap=[(side*95,1317,a+1),(side*106,1380,a-18),(side*113,1436,57 if big else 40),
                   (side*119,1488,-8),(side*117,1501,-82),(side*113,1492,-159 if not f else -142),
                   (side*114,1434,b+24),(side*109,1381,b+6),(side*101,1335,b+5)]
            self.belt(strap,76 if army else 72,23,cloth)
            if self.tier<2:
                self.belt([(x,y+6,z+(9 if j<2 else -7)) for j,(x,y,z) in enumerate(strap[1:-1])],46,18,TAPE)
                self.panel((side*108,1396,a-19),59,42,36,RUBBER,tilt=-.65)
                self.panel((side*108,1396,a-2),36,22,16,TAPE,tilt=-.63)
                # Fastened side tabs clear the elbow in a two-hand bite.
                self.panel((side*(w-5),1157,-52),38,131,167,TAPE)
                for y in [1121,1187]:
                    self.panel((side*(w+14),y,-43),12,26,154,NYLON)
            if self.tier==0:
                for h in [1149,1229]:
                    self.panel((side*92,h,b-7),51,22,16,TAPE)
        if army:
            # Individual pouch rolls with a free overhanging closure. The
            # two outer cells turn in towards the wearer around the waist.
            for k in [-1,0,1]:
                x=82*k
                z=a+53-abs(k)*16
                self.panel((x,1161,z),81,143,72,FIELD,k*.28)
                if self.tier<2:
                    self.panel((x,1206,z+11),86,68,72,LEAF,k*.28)
                    self.panel((x+k*11,1178,z+47),27,57,14,TAPE,k*.28)
                if self.tier==0:
                    self.panel((x+k*11,1160,z+56),26,21,9,RUBBER,k*.28)
                    self.panel((x+k*11,1161,z+60),11,7,6,METAL,k*.28)
            if self.tier<2:
                self.panel((126,1318,a-9),61,95,51,FIELD,.3)
                self.panel((130,1327,a+16),44,12,9,STRIPE,.3)
                self.panel((130,1327,a+16),11,43,10,STRIPE,.3)
                self.panel((-103,1310,a+8),49,89,36,RUBBER,-.31)
                self.belt([(-124,1329,a+13),(-127,1427,94),(-126,1534,89)],6,6,RUBBER)
                self.panel((0.,1327.,a+20),125,43,10,TAPE,tilt=-.16)
                self.tab((-54,1309,a+31),(54,1309,a+31),(-54,1342,a+26),(54,1342,a+26),FLAG)
                self.belt([(-68,1367,b-4),(-44,1388,b-31),(44,1388,b-31),(68,1367,b-4)],28,14,TAPE,(0,1,0))
        else:
            # Worn midnight blue with removable ID tabs and shoulder radio.
            for side in [-1,1]:
                self.panel((side*81,1145,a+28),111,129,63,NYLON,side*.217)
                if self.tier<2:
                    self.panel((side*83,1186,a+42),118,57,62,TAPE,side*.217)
                    self.panel((side*87,1161,a+73),18,17,8,METAL)
            if self.tier<2:
                self.panel((109,1326,a+18),53,87,44,COMMS,.344)
                self.belt([(118,1360,a+16),(128,1433,105),(134,1493,94)],6,6,RUBBER)
                self.panel((-104,1305,a+12),61,76,12,RUBBER,-.19)
                self.panel((-105,1312,a+17),47,61,13,PRESS,-.19)
                self.panel((-105,1316,a+25),32,38,9,CREST,-.19)
                self.panel((0,1317,a+23),144,58,12,RUBBER,tilt=-.16)
                self.tab((-67,1296,a+35),(67,1296,a+35),(-67,1341,a+28),(67,1341,a+28),LABEL)
                self.panel((0,1315,b-24),224,93,12,RUBBER,tilt=.16)
                self.tab((103,1276,b-39),(-103,1276,b-39),(103,1350,b-27),(-103,1350,b-27),LABEL)
            if self.tier==0:
                for k in range(5):
                    self.panel((117,1301+k*9,a+39),33,4,5,METAL,.34)
                self.panel((119,1352,a+41),24,11,4,COMMS,.34,tint=.65)
                self.belt([(0,1041,a+1),(0,1113,a+31),(0,1268,a+29)],15,7,RUBBER)

    def travel_hat(self):
        self.mode='head'
        z=-54 if self.female else -65
        w=96 if self.female else 103
        r=123 if self.female else 128
        def brim(p,k,s,c,u):
            p[1]+=10*c+(math.sin(u*4.4+.31)*5.+11*s*s-13*max(0.,-c))*(k/3)
            return p
        self.loft([(1683,0,z,w,r),(1676,0,z,w+21,r+23),(1661,0,z,w+51,r+47),
                   (1660,0,z,w+56,r+52)],CANVAS,(32,20,12),warp=brim)
        self.loft([(1679,0,z,w,r),(1706,0,z,w,r),(1743,0,z,w-8,r-15),
                   (1779,0,z-4,w-23,r-41),(1784,0,z-12,w*.56,r*.47),
                   (1781,0,z-16,7,10)],CANVAS,(24,16,9),ends=True,
                  warp=lambda p,k,s,c,u:p+np.array([s*math.sin(6*u)*2.,12*c-k*.43,1.5*s]))
        if self.tier<2:
            self.loft([(1687,0,z,w+3,r+3),(1712,0,z,w+2,r+1)],BIND,(24,16,9),
                       warp=lambda p,k,s,c,u:p+np.array([0.,10*c,0.]))
            for side in [-1,1]:
                self.panel((side*(w+1),1726,z+14),7,12,12,METAL)
                self.panel((side*(w+2),1700,z+6),9,27,18,ZIP)
        if self.tier==0:
            for side in [-1,1]:
                self.belt([(side*90,1678,z-36),(side*95,1583,z-39),(side*91,1525,z+13),
                           (side*75,1504,z+76),(side*17,1454,z+112),(0,1454,z+115)],4,4,CORD,(0,0,1))
            self.panel((0,1459,z+114),26,20,14,RUBBER)

    def rucksack(self, big=False):
        x=0.
        z=-241 if not self.female else -217
        if big:z-=18
        self.loft([(1014,x,z-88,99,60),(1042,x,z-79,134,92),
                   (1144,x,z-78,149,98),(1311,x,z-72,147,95),
                   (1406,x,z-52,134,88),(1460,x,z-44,91,62),
                   (1473,x,z-40,52,34)],CANVAS,(22,14,9),.724,ends=True)
        for side in [-1,1]:
            a=141 if big else 95
            strap=[(side*127,1119,-193),(side*182,1143,-77),(side*168,1180,33),
                   (side*129,1266,a-8),(side*105,1375,a-16),(side*115,1440,44),
                   (side*117,1489,-22),(side*117,1496,-109),
                   (side*117,1453,z+27),(side*109,1345,z-7)]
            self.belt(strap,51,21,BIND)
            if self.tier<2:
                self.belt([(x,y+7,z+8 if i<3 else z-4) for i,(x,y,z) in enumerate(strap[3:8])],32,18,CANVAS)
                self.panel((side*138,1220,a-32),49,44,24,RUBBER,side*.61,.59)
                self.panel((side*139,1223,a-23),23,17,12,ZIP,side*.61,.59)
                self.panel((side*143,1148,z-85),66,188,121,BIND)
                self.belt([(side*154,1260,z-75),(side*151,1351,z-91),(side*129,1402,z-86)],17,10,TAPE,(0,0,1))
            if self.tier==0:
                for h in [1129,1221,1340]:
                    self.belt([(side*115,h,z-5),(side*154,h,z-73),(side*128,h,z-142),(side*85,h,z-171)],19,10,BIND,(0,1,0))
        self.panel((0.,1196,z-175),229,241,88,CANVAS,tint=.37)
        self.panel((0.,1374,z-125),243,116,111,BIND)
        if self.tier<2:
            self.belt([(-109,1266,z-197),(-76,1311,z-207),(0,1326,z-208),(76,1311,z-207),(109,1266,z-197)],10,15,ZIP,(0,0,1))
            self.panel((0.,1234,z-222),57,54,9,PATCH)
            self.loft([(1189,150,z-84,27,30),(1299,150,z-84,30,31),(1320,150,z-84,16,16),(1328,150,z-84,16,16)],BOTTLE,(12,9,7),ends=True)
            self.panel((150,1334,z-84),35,18,36,RUBBER)
            self.belt([(-114,1326,a-2),(-61,1326,a+25),(61,1326,a+25),(114,1326,a-2)],17,9,BIND,(0,1,0))
            self.panel((26,1326,a+30),29,24,15,RUBBER)
            self.belt([(-58,1442,z-54),(-25,1494,z-54),(37,1494,z-54),(61,1430,z-54)],17,12,BIND,(0,0,1))

    def toque(self):
        self.mode='head'
        z=-56 if self.female else -65
        w=98 if self.female else 103
        r=125 if self.female else 128
        def pleat(p,k,s,c,u):
            t=(.038*math.sin(20*u)+.021*math.sin(7*u+k*.78)) if not self.tier else .021*math.sin(7*u+k*.78)
            return p+np.array([s*w*t,5.*c+math.sin(5*u)*k*.97,c*r*t])
        self.loft([(1683,0,z,w,r),(1732,0,z,w+4,r+6),
                   (1748,0,z,1.18*w,1.14*r),(1789,-5,z-9,1.28*w,1.116*r),
                   (1816,-9,z-14,1.15*w,1.04*r),(1836,-18,z-9,.61*w,.62*r),
                   (1843,-16,z,8,9)],LINEN,(48,26,13),ends=True,warp=pleat)
        self.loft([(1680,0,z,1.032*w,r+4),(1684,0,z,1.07*w,r+7),(1736,0,z,1.08*w,r+11)],
                  LINEN,(32,18,12),warp=lambda p,k,s,c,u:p+np.array([0.,c*11.,0.]),tint=.74)

    def bib(self):
        w=171 if self.female else 183
        def cart(p,k,s,c,u):
            p[2]+=(.82-.1*k)*(6*math.sin(u*8.+.3*k)+1.6*math.sin(u*17.))
            p[1]+=math.sin(u*4.+.26*k)*(4 if k==0 else 1)
            return p
        self.loft([(737,0,-20,193,159),(772,0,-24,194,158),
                   (862,0,-36,211,169),(958,0,-42,w+27,164),
                   (1047,0,-49,w+10,159),(1116,0,-47,w+3,147)],
                  APRON,(29,17,10),.792,closed=False,warp=cart,angle=1.977)
        self.loft([(1052,0,-50,w+1,162),(1189,0,-45,w-4,157),
                   (1282,0,-40,w-10,155),(1341,0,-41,w-10,139)],
                  APRON,(19,13,8),.91,closed=False,angle=.93)
        self.loft([(1048,0,-49,w+17,169),(1095,0,-50,w+11,166)],BIND,(24,16,10),.91)
        for side in [-1,1]:
            self.belt([(side*91,1309,63),(side*98,1414,39),(side*99,1484,-26),
                       (side*72,1513,-121),(side*63,1505,-161),(0,1499,-184)],31,10,APRON)
            if self.tier<2:
                self.belt([(side*8,1081,-207),(side*35,1032,-217),(side*41,978,-219),(side*24,902,-222)],27,8,APRON)
        if self.tier<2:
            self.loft([(888,0,-34,207,180),(969,0,-38,204,175),(1027,0,-40,w+16,169)],
                      APRON,(14,10,7),closed=False,angle=.647,tint=.42)
            self.panel((0,1079,-209),73,33,38,BIND)

    def finish(self):
        return combine(self.pieces)


def stockings(base, female, tier):
    # One knitted envelope across the toes. Change the last at the heel,
    # ball and instep independently. The cuff is tucked into the trousers.
    rows = [
        (2, -114, 78, 28), (4, -136, 96, 40), (12, -148, 104, 48),
        (22, -152, 105, 51), (30, -155, 98, 48), (38, -157, 79, 45),
        (50, -158, 48, 40), (62, -156, 18, 36), (74, -151, -3, 33),
        (88, -146, -21, 32), (104, -142, -40, 31), (128, -135, -49, 29),
        (139, -135, -48, 30), (146, -136, -48, 31), (158, -134, -46, 30)
    ]
    if tier==1:rows=[rows[i] for i in (0,1,3,5,7,9,11,13,14)]
    if tier==2:rows=[rows[i] for i in (0,3,6,9,14)]
    n=(14,10,7)[tier]
    theta=np.arange(n)*(2*np.pi/n)
    u=signed(np.sin(theta),.84)
    v=signed(np.cos(theta),.84)
    parts=[]
    for side,sign in [('l',1),('r',-1)]:
        points=[];tris=[]
        for i,(y,rear,tip,width) in enumerate(rows):
            z=np.where(v>0,tip*v*.99,rear*(-v)*.99)+.5*(tip+rear)*(1.-abs(v)*.99)
            # Soft arch, broader across the metatarsals, taper down
            # towards the little toe. Do not drag the ball with the shin.
            w=width*(.765+.259*ramp(-100,12,z))
            if y>65:w+=width*.205
            x=sign*(174.5-9.5*ramp(10,100,z))+w*u*(.88 if female else 1.)
            h=y+5.3*np.exp(-((z+68.)/36.)**2)*(1.-ramp(3.,26.,y))
            z-=5.*u*sign*ramp(31.,90.,z)
            if female:
                h*=1.-.111*(1.-ramp(15.,143.,h))
                z*=.89
            points.extend(np.stack([x,h,z],1))
            if i:
                for j in range(n):
                    a=(i-1)*n+j;b=(i-1)*n+(j+1)%n
                    tris.extend([[a,b,b+n],[a,b+n,a+n]])
        for j in range(1,n-1):tris.append([0,j+1,j])
        p=np.asarray(points,'f')*.001
        ix=np.array(tris,'i')
        sh=ramp(.072,.166,p[:,1])
        toe=ramp(-.017,.095,p[:,2])*.88
        j=np.tile([base.joints().index(k+'_'+side) for k in ('foot','ball','calf')]+[0],(len(p),1))
        weights=np.column_stack([(1.-toe)*(1.-sh),toe*(1.-sh),sh,0.*sh])
        knit=pack(p,smooth_normals(p,ix),p[:,[0,2]],ix,14,j,weights)
        knit['COLOR_0'][:,2]=(8. if sign==1 else 4.)/16.
        parts.append(knit)
    return combine(parts)


def start(sex):
    base=Source('field_suit_mira' if sex=='f' else 'field_suit_ilya')
    groups={}
    tasks={
        'kevlar':('crown',True),'service':('crown',False),
        'patrol':('shell',False),'plates':('shell',True),
        'trail':('travel_hat',),'daypack':('rucksack',),
        'toque':('toque',),'bib':('bib',)
    }
    if sex=='m':
        for key in ('plates','patrol','daypack'):
            tasks[key+'wide']=(*tasks[key],True)
    for label,(method,*args) in tasks.items():
        groups[label]=[]
        for tier in range(3):
            draft=Pattern(base,sex,tier)
            getattr(draft,method)(*args)
            groups[label].append(draft.finish())
        print(sex,label,[len(m['I']) for m in groups[label]])
    # Close-fitting, toe-covered under-socks. The toe and heel no longer
    # inherit the outsole of the boots that were taken by the player.
    groups['sock']=[stockings(base,sex=='f',tier) for tier in range(3)]
    binary('issued_'+sex+'.glb',base,groups)

if __name__=='__main__':
    start('m')
    start('f')
