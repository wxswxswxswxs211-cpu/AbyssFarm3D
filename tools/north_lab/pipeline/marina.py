"""Marine and single-track workshop. Metres, -Z forward, Y=0 road or waterline.
From the lab run python pipeline/marina.py, then bake_detail.gd for press_scout,
press_roadster and press_tender. Uses coach_finish.gdshader and its shared atlas.
"""
from coach import *
from caravan import gd

PAIRS=(-1,1)
GUN=(4,'575651')
CAST=(4,'898b89')
BRASS=(5,'b68b4c')
PAPER=(3,'e2d9c9')
CORD=(7,'cfc6ae')
REDOX=(3,'ae431e')
HAZARD=(3,'e99535')
INDIGO=(3,'293852')
OILED=(6,'463730')
CARBON=(4,'252728')

def across(x,y,z):return [V(x*s,y,z) for s in PAIRS]

def mounts(key):
 if key=='tender':
  return dict(category='boat',profile=[0.,0.,0.,0.,-.005,['b05232','708181','747959']],
   size=V(1.85,1.26,4.26),height=.94,lift=-.005,dz=.708,doors=[],axles=[],
   seat=V(.27,.425,.548),grips=[V(.27+s*.139,.642,.092) for s in PAIRS],
   pegs=[V(.27+s*.14,.127,-.06) for s in PAIRS],steering=V(.27,.642,.092),
   hood=V(0.,.639,1.568),rear=V(0.,.381,-1.639),
   front=V(0.,.724,1.837),back=V(0.,.391,-1.226),lights=V(0.,.49,-1.827),
   fuel=V(-.329,.355,1.191),propeller=V(0.,-.304,1.934),
   bays=[[V(0.,.728,1.826),.322],[V(0.,.434,1.734),.297],
         [V(.31,.226,1.142),.289],[V(0.,.772,1.692),.281],[V(-.33,.266,1.221),.34]],
   dial_axis=unit(Y*.52+Z*.85))
 dirt=key=='scout'
 if dirt:
  r,a,b,h=.338,-.746,.715,.859
  seat=V(0,h,.14)
  tires=['b03524','2d6486','d49431']
  grips=across(.346,1.112,-.329)
  pegs=across(.192,.325,.073)
 else:
  r,a,b,h=.307,-.741,.713,.747
  seat=V(0,h,.102)
  tires=['68292b','324c49','35383e']
  grips=across(.34,1.005,-.303)
  pegs=across(.194,.269,-.05)
 y=h+.036
 return dict(category='bike',profile=[0.,r,a,b,h-.43,tires],
  size=V(.88,1.38,2.18) if dirt else V(.87,1.24,2.15),height=1.38 if dirt else 1.24,
  lift=h-.43,dz=seat[2]+.16,doors=[],axles=[a,b],seat=seat,grips=grips,pegs=pegs,
  steering=V(0.,y+.036,-.455),hood=V(0.,y-.103,-.388),
  rear=V(0.,y+.243,.623),front=V(0.,y+.026,-.189),back=V(0.,y+.236,.991),
  lights=V(0.,y+.115,-.68),fuel=V(0.,y+.075,-.257),
  bays=[[V(-.14,y-.41,-.062),.319],[V(0.,y-.363,-.307),.238],
        [V(.122,y-.203,.202),.263],[V(-.089,y-.245,-.131),.201],[V(0.,y+.078,-.253),.21]],
  dial_axis=unit(Y*.816+Z*.579))

class Workshop(Craft):
 def __init__(self,key):
  super().__init__()
  self.key=key
  self.d=mounts(key)
 def strut(self,a,b,r,c=OLD,n=8):
  d=b-a
  self.pin((a+b)*.5,d,r,np.linalg.norm(d),c,n)
 def sweep(self,path,r,c,n=8,steps=4):
  self.pipe(resample(path,steps),r,c,n)
 def cushion(self,rows,material,expo=.59,count=20,steps=3):
  # Cross sections: station, crown and underside height, half breadth.
  v=oval(count)
  v=np.sign(v)*np.abs(v)**expo
  hull=[]
  for z,top,bottom,w in resample(rows,steps):
   hull.append(V(0.,(top+bottom)*.5,z)+X*v[:,0,None]*w+Y*v[:,1,None]*(top-bottom)*.5)
  self.grid(hull,material,cyclic=True)
  self.poly(hull[0],material,-Z)
  self.poly(hull[-1],material,Z)
  return np.asarray(hull)
 def dials(self,centre,radius,apart):
  a=self.d['dial_axis']
  b=np.cross(a,X)
  label=self.active
  for j,s in enumerate(PAIRS):
   p=centre+s*X*apart
   r=radius
   self.profile(p,a,[(-.077,r*.71),(-.065,r),(-.009,r+.003),(-.003,r+.003),(.0,r),(-.005,r-.003)],[BLACK,GUN,AL,OLD,TRIM],24,False)
   self.poly([p-a*.004+r*(X*u+b*v) for u,v in oval(24)],(31+j,'ffffff'),a,
    [(u*.5+.5,.5-v*.5) for u,v in oval(24)])
   self.select(['Speed','Tacho'][j],p)
   self.poly([p-X*.0016-b*.007,p+X*.0016-b*.007,p+b*r*.84+X*.0006,p+b*r*.84-X*.0006],LED,a)
   self.pin(p+a*.0015,a,.0051,.004,BLACK,10)
   self.select(label)
 def end(self):
  self.serialize('press_'+self.key,'art')

class Twin(Workshop):
 def __init__(self,key):
  super().__init__(key)
  self.dirt=key=='scout'
  self.h=self.d['seat'][1]
  self.r=self.d['profile'][1]
  self.a,self.b=self.d['axles']
  self.c=self.h+.036
  self.T=V(0.,self.r,self.b)
  self.N=V(0.,self.r,self.a)
 def wheel(self):
  r=self.r
  w=.061 if self.dirt else .073
  f=.249 if self.dirt else .211
  c=r-(.013 if self.dirt else .004)
  self.select('Wheel')
  side=[(0.,c),(.44*w,c-.003),(.79*w,c-.019),(w,c-.041),(.952*w,f+.021),(.826*w,f),(.792*w,f-.008)]
  self.profile(O,X,[(-x,y) for x,y in reversed(side[1:])]+side,SIDEWALL,64,False)
  ring=[(.815*w,f+.004),(.843*w,f),(.793*w,f-.009),(.749*w,f-.014),(.441*w,f-.021),(0.,f-.027)]
  self.profile(O,X,[(-x,y) for x,y in ring]+ring[-2::-1]+[(-ring[0][0],ring[0][1])],OLD if self.dirt else CARBON,48,False)
  for s in PAIRS:
   self.profile(O,X*s,[(w*.833,f+.002),(w*.839,f),(w*.829,f-.004)],BRASS if self.dirt else AL,48,False)
  # Alternating bites in the shoulder, smaller herringbone contact band.
  steps=34 if self.dirt else 50
  for i in range(steps):
   for s in PAIRS:
    lanes=[(.29,.0,.0),(.76,.48,.59)] if self.dirt else [(.48,s*.28,.454)]
    for x,shift,slope in lanes:
     angle=tau*(i+shift)/steps
     rad=Y*cos(angle)+Z*sin(angle)
     tng=-Y*sin(angle)+Z*cos(angle)
     u=X*s*cos(slope)-rad*sin(slope)
     n=X*s*sin(slope)+rad*cos(slope)
     p=rad*(r-(.014 if slope else .0))+X*s*x*w
     width=w*(.476 if self.dirt else .965)
     half=.019 if self.dirt else .016
     strips=[]
     for depth,k in [(-.019,1.15),(0.,1.)]:
      strips.append([p+u*a*width*.5*k+n*depth+tng*(b*half-a*(.006 if self.dirt else .016))*k for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]])
     if s==-1:strips=[row[::-1] for row in strips]
     self.grid(strips,RUB,cyclic=True)
     self.poly(strips[-1],(2,'363635'),n)
  self.profile(O,X,[(-.071,.026),(-.062,.054),(-.04,.055),(-.029,.042),(.026,.042),(.034,.057),(.056,.057),(.07,.028)],CAST,20)
  if self.dirt:
   for j in range(36):
    s=(-1)**j
    t=j*tau/36
    u=t+.48*(1 if j%4<2 else -1)
    p=V(.037*s,.052*cos(u),.052*sin(u))
    q=V(.009*s,(f-.023)*cos(t),(f-.023)*sin(t))
    self.strut(p,q,.0022,AL,5)
    self.strut(mix(p,q,.92),q,.0043,GUN,5)
  else:
   for j in range(7):
    a=tau*j/7
    for s in PAIRS:
     p=Y*.046
     q=V(0.,f-.018,s*.046+.014)
     self.strut(rot(X,a)@p,rot(X,a)@q,(.014,.009),GUN,7)
  # Ventilated rotor, carrier, axle and stationary caliper.
  p=X*.061
  self.profile(p,X,[(-.003,.11),(-.003,.137),(.003,.137),(.003,.11),(-.003,.11)],AL,40,False)
  for i in range(6):
   a=i*tau/6
   self.strut(p+rot(X,a)@(Y*.044),p+rot(X,a-.18)@(Y*.116),(.005,.012),GUN)
   self.pin(p+rot(X,a-.18)@(Y*.117)+X*.004,X,.006,.008,GUN,6)
   for k in range(4):
    self.pin(p+X*.0036+rot(X,a+(k+.5)*.208)@(Y*(.122+.006*(k%2))),X,.0038,.001,TRIM,6)
  self.select('Caliper')
  self.panel(V(.067,.074,.097),Z-Y,Y+Z,.079,.041,.04,REDOX if self.dirt else TRIM,.012,.006,2)
  self.pin(O,X,.017,.247,CAST,12)
  for s in PAIRS:self.pin(X*s*.126,X,.014,.009,AL,6)
 def mudguard(self,p,start,end,r,width,col):
  arcpts=[]
  for t in thin(23,start,end):
   u=Y*cos(t)+Z*sin(t)
   arcpts.append([p+X*width*sin(k)+u*(r-(1.-cos(k))*.052) for k in thin(9,-1.49,1.49)])
  self.grid(arcpts,col,Y)
  for s in [0,-1]:
   self.pipe([row[s] for row in arcpts],.0058,GUN if self.dirt else AL,5)
 def running_gear(self):
  c=self.c
  pivot=V(0.,.36 if self.dirt else .308,.129)
  self.select('Hull')
  for s in PAIRS:
   offset=X*s*.116
   # Triangulated tube cradle, pillion rack, box section swingarm.
   self.sweep([V(.031*s,c-.06,-.435),V(.104*s,c-.208,-.327),V(.113*s,c-.588,-.224),
    V(.104*s,c-.617,.037),pivot+offset,V(.089*s,c-.141,.326),V(.116*s,c-.054,.736)],.019,CARBON,8)
   self.sweep([V(.04*s,c-.047,-.443),V(.096*s,c-.141,.036),
     V(.108*s,c-.119,.348),V(.119*s,c-.063,.801)],.017,GUN)
   self.strut(V(.054*s,c-.106,-.36),pivot+offset,.017,GUN)
   self.strut(pivot+offset,self.T+offset,(.033,.016),CAST,10)
   self.pin(pivot+offset,X,.042,.031,GUN,10)
   self.pin(pivot+offset*1.154,X,.023,.009,AL,6)
   self.strut(self.d['pegs'][int(s>0)],pivot+offset,.013,CAST)
   q=self.d['pegs'][int(s>0)]
   self.pin(q,X,.016,.099,RUB,8)
   for h in range(5):self.pin(q+X*(h-2)*.018,X,.019,.006,TRIM,8)
   self.strut(q-offset*.32,q-Z*.096+Y*.026,.007,CAST)
   self.pin(q-Z*.096+Y*.026,X,.011,.062,BLACK)
  shocks=[(0.,.307,.223)] if self.dirt else [(-.146,.617,.406),(.146,.617,.406)]
  for x,f,g in shocks:
   p=V(x,self.r+.012,f)
   q=V(x,c-.135,g)
   a=unit(q-p)
   self.strut(p,q,.02,AL)
   self.strut(mix(p,q,.056),mix(p,q,.359),.031,CARBON)
   self.pipe([mix(p,q,.362+.574*u)+.031*(cos(u*17*pi)*X+sin(u*17*pi)*np.cross(a,X)) for u in thin(86,0.,1.)],.0059,HAZARD if self.dirt else AL,5)
   for t in [.357,.948]:self.pin(mix(p,q,t),a,.039,.014,GUN,10)
  self.strut(V(-.113,pivot[1]+.096,.334),V(-.109,pivot[1],.334),.009,CAST)
  self.strut(V(-.11,self.r+.16,.702),V(-.116,self.r,.692),.007,GUN)
  # Rear sprocket and chain return.
  q=self.T-X*.072
  self.pin(q,X,.11,.014,GUN,30)
  self.pin(q-X*.008,X,.088,.005,CAST,26)
  for j in range(8):self.pin(q-X*.013+rot(X,tau*j/8)@(Y*.065),X,.018,.005,TRIM,10)
  for s in PAIRS:self.strut(q+Y*.104*s,pivot-X*.072+Y*.067*s,.0095,CARBON)
  self.sweep([V(-.102,self.r+.138,.77),V(-.108,self.r+.164,.622),V(-.123,pivot[1]+.111,.275)],.018,TRIM,7)
  self.mudguard(self.T,-1.07,1.09,self.r+.06,.083,TRIM if self.dirt else PA)
  self.panel(V(0.,c-.092,.789),X,Z,.333,.424,.024,GUN,.076,.005,2)
  p=V(0.,c-.096,1.002)
  self.panel(p,X,Y,.181,.061,.067,TRIM,.015,.006)
  self.panel(p+Z*.038,X,Y,.158,.048,.018,RED,.017,.004)
  for s in PAIRS:
   self.pin(p+X*.125*s,X,.01,.102,BLACK)
   self.pin(p+X*.175*s,Z,.024,.044,AMB,12,.007)
  self.strut(p,p-Y*.12+Z*.035,.016,TRIM)
  p+=V(0.,-.112,.038)
  self.panel(p,X,Y,.178,.082,.012,BLACK,.01)
  self.quad(p-X*.081-Y*.024+Z*.007,p+X*.081-Y*.024+Z*.007,p+X*.081+Y*.024+Z*.007,p-X*.081+Y*.024+Z*.007,PLATE,Z,[(0.,1.),(1.,1.),(1.,0.),(.0,.0)])
 def motor(self):
  c=self.c
  p=V(.0,c-.478,-.069)
  self.select('Engine',p)
  self.panel(p,Z,Y,.317,.217,.246,GUN,.088,.027,4)
  for s in PAIRS:
   q=p+X*s*.119+Z*.045*s
   self.profile(q,X*s,[(0.,.098),(.013,.091),(.017,.084),(.022,.081),(.033,.071)],CAST if self.dirt else GUN,22)
   self.pin(q+X*s*.033,X,.058,.008,OLD if self.dirt else CARBON,20,.003)
   self.pin(q+X*s*.038,X,.036,.002,CAST,18)
   for j in range(6):self.pin(q+X*s*.021+rot(X,j*tau/6)@(Y*.083),X,.005,.009,AL,6)
   self.sweep([q-X*s*.067+Y*.04,q-X*s*.03+Z*.187+Y*.041,V(s*.096,c-.134,.106)],.009,BLACK)
  for t in ([-.23] if self.dirt else [-.419,.376]):
   a=rot(X,t)
   d=a@Y
   q=p-Z*(.064 if t<0 else -.069)
   self.pin(q+d*.203,d,.076,.29,CARBON,12)
   for k in range(10):
    self.panel(q+d*(.117+.018*k),X,a@Z,.206,.141,.008,CAST if self.dirt else OLD,.036,.0,2)
   self.panel(q+d*.316,X,a@Z,.211,.164,.055,GUN if self.dirt else AL,.04,.011,3)
   for s in PAIRS:
    self.strut(q+X*s*.072+d*.127+a@Z*.048,q+X*s*.072+d*.303+a@Z*.048,.009,CAST,7)
    self.pin(q+X*s*.103+d*.312,X,.017,.012,AL,8)
   self.sweep([q+d*.313,q+d*.33+X*.087,p+V(.118,.29,.058),p+V(.031,.185,.167)],.011,BLACK,6)
  self.select('Hull')
  sides=[1] if self.dirt else PAIRS
  for s in sides:
   if self.dirt:
    path=[V(.0,c-.217,-.264),V(.041,c-.267,-.341),V(.151,c-.341,-.347),
      V(.162,c-.396,-.175),V(.154,c-.391,.043),V(.149,c-.219,.359)]
    q=V(.176,c-.125,.85)
   else:
    path=[V(.0,c-.184,-.311 if s>0 else .173),V(.082*s,c-.303,-.362 if s>0 else .157),
     V(.174*s,c-.51,-.308 if s>0 else .178),V(.184*s,c-.587,-.129 if s>0 else .236),V(.194*s,c-.57,.376)]
    q=V(.205*s,c-.504,.938)
   self.sweep(path,.026,OLD if self.dirt else AL,10)
   v=q-path[-1]
   l=np.linalg.norm(v)
   v/=l
   self.profile(q,v,[(-l,.028),(-l+.067,.059),(-.101,.061),(-.099,.061),(-.061,.061),
    (-.027,.052),(-.011,.047),(-.011,.026),(.0,.025),(.0,.021),(-.042,.02)],
    [CAST,CARBON if self.dirt else AL,GUN,CAST,OLD,GUN,TRIM,OLD,CAST,BLACK],16,False)
   for t in [-.136,-l+.117]:self.pin(q+v*t,v,.064,.022,OLD,16)
   self.pin(q-v*.044,v,.025,.006,BLACK,12)
   self.strut(q-v*.14,V(.11*s,c-.113,.562),.013,GUN)
  self.select('Radiator',V(.0,c-.33,-.331))
  self.panel(V(.0,c-.33,-.331),X,Y+Z*.122,.194,.245,.047,GUN,.016)
  for i in range(16):self.box(V(.0,c-.331,-.357)+(Y+Z*.122)*(i-7.5)*.014,V(.18,.006,.008),TRIM)
  self.select('Battery',V(.0,c-.212,.214))
  self.panel(V(.0,c-.212,.214),Z,Y,.183,.136,.21,TRIM,.018,.007)
  for s in PAIRS:self.pin(V(.098*s,c-.176,.191),X,.011,.033,REDOX if s==1 else OLD,8)
  self.select('Plug',V(.0,c-.162,-.181))
  self.pin(V(.0,c-.162,-.181),Y,.011,.094,PAPER)
 def skin(self):
  c=self.c
  self.select('Bonnet',self.d['hood'])
  if self.dirt:
   tank=[(-.411,.009,-.147,.069),(-.343,.064,-.171,.131),(-.22,.068,-.164,.146),(-.073,.007,-.127,.114),(.017,-.054,-.128,.081)]
  else:
   tank=[(-.409,.021,-.104,.075),(-.35,.064,-.146,.161),(-.223,.067,-.174,.183),(-.066,.023,-.171,.158),(.022,-.047,-.141,.098)]
  mesh=self.cushion([(z,c+h,c+g,w) for z,h,g,w in tank],PA,.731 if self.dirt else .941,28,5)
  for s in PAIRS:
   k=0 if s==1 else 14
   for i in [k+1,k]:
    row=mesh[1:-2,i]+X*s*.001
    self.pipe(row,.0054 if i==k else .0024,PAPER if self.dirt else BRASS,6)
   p=mesh[8,k]+X*s*.005
   self.pin(p,X,.024,.008,TRIM,18,.002)
   self.pin(p+X*s*.005,X,.021,.005,PAPER if self.dirt else BRASS,18)
   self.poly([p+X*s*.008+V(.0,y,z) for y,z in [(.0,-.015),(.015,.012),(-.015,.012)]],INDIGO if self.dirt else CARBON,s*X)
  q=self.d['fuel']
  self.pin(q-Y*.004,Y,.044,.019,BLACK,18,.004)
  self.pin(q+Y*.006,Y,.038,.012,AL,18,.003)
  self.box(q+Y*.0125,V(.031,.002,.006),BLACK)
  self.select('Hull')
  for s in PAIRS:
   if self.dirt:
    # Pressed tank protector, colour-block inlay and trapezoid vent.
    points=[V(.141*s,c-.106,-.184),V(.141*s,c-.082,-.352),V(.159*s,c-.062,-.413),
      V(.174*s,c-.174,-.378),V(.13*s,c-.301,-.292)]
    self.poly(points,PA,X*s)
    self.pipe(points,.004,TRIM,6,True)
    self.poly([V(.17*s,c-.066,-.385),V(.181*s,c-.152,-.353),V(.17*s,c-.146,-.311)],INDIGO,X*s)
   p=V(.118*s,c-.157,.319)
   if self.dirt:
    v=[V(s*x,c+y,z) for x,y,z in [(.147,-.091,.069),(.151,-.082,.372),(.139,-.05,.727),(.145,-.128,.665),(.146,-.191,.364),(.145,-.271,.214)]]
    self.poly(v,PAPER,X*s)
    self.pipe(v,.0042,TRIM,6,True)
    self.poly([V(.153*s,c+y,z) for y,z in [(-.118,.156),(-.093,.349),(-.113,.474),(-.225,.238)]],INDIGO,X*s)
    for i in range(3):
     self.panel(p+V(.04*s,.016,(i-1)*.028),Z,Y+Z*.31,.012,.045,.005,PAPER,.004)
   else:
    self.panel(p,Z,Y,.289,.136,.041,PA,.061,.013,4)
    for i in range(3):self.panel(p+V(.021*s,(i-1)*.018,-.041),Z,Y,.092,.008,.005,TRIM,.003)
   if not self.dirt:self.pin(p+X*.026*s,X,.008,.006,AL,6)
   else:self.pin(p+V(.038*s,.039,-.117),X,.006,.006,OLD,6)
  self.select('Saloon')
  rows=[(-.078,c+.017,c-.1,.045),(-.023,c-.003,c-.137,.096),(.129,c-.036,c-.139,.114),(.267,c-.025,c-.141,.133),(.407,c+.014,c-.112,.144),(.539,c+.023,c-.089,.137),(.592,c+.007,c-.049,.06)]
  mat=LEATHER if self.dirt else OILED
  mesh=self.cushion(rows,mat,.611,24,4)
  for k in [1,11]:
   self.pipe(mesh[:,k],.0028,VINYL if self.dirt else THREAD,5)
  if not self.dirt:
   for row in mesh[3:-2]:self.pipe(row[1:12],.0031,(6,'322722'),5)
  # Lockable touring trunk, separately detachable from rack and lid.
  p=V(.0,c,.806)
  self.select('Case',p)
  self.panel(p-Y*.024,X,Z,.398,.362,.059,TRIM,.076,.013,3)
  for q,r in [(.0,.0),(.193,.0)]:
   self.band(p+Y*q,X,-Z,.427,.374,.072,.022,CARBON,3)
  for w,y in [(.402,.0),(.426,.191)]:
   ring=rr(w,.354+(w-.402),.073,4)
   outer=p+X*ring[:,0,None]+Y*y-Z*ring[:,1,None]
   if y:
    self.grid([bottom,outer],VINYL if self.dirt else LEATHER,cyclic=True)
    self.grid([outer-X*ring[:,0,None]*.09+Z*ring[:,1,None]*.09,bottom-X*ring[:,0,None]*.09+Z*ring[:,1,None]*.09],TRIM,cyclic=True)
   else:bottom=outer
  for s in PAIRS:
   self.panel(p+V(s*.212,.089,.0),Z,Y,.193,.083,.015,TRIM,.027,.004,2)
   self.panel(p+V(s*.219,.089,.0),Z,Y,.177,.063,.009,BLACK,.021,.004,2)
   self.panel(p+V(s*.224,.091,.0),Z,Y,.137,.021,.017,CAST,.009,.004)
   for z in [-.133,.133]:
    self.pin(p+V(s*.211,.137,z),X,.008,.009,AL,6)
    self.pin(p+V(s*.206,.027,z),X,.008,.009,AL,6)
  self.panel(p+Y*.137+Z*.184,X,Y,.277,.041,.024,RED,.018,.006,2)
  self.select('Hatch',self.d['rear'])
  self.panel(p+Y*.218,X,Z,.438,.381,.067,TRIM,.074,.013,4)
  self.panel(p+Y*.246,X,Z,.416,.368,.037,PA,.081,.013,4)
  self.panel(p+Y*.181+Z*.198,X,Y,.074,.063,.014,BLACK,.011)
  self.pin(p+Y*.185+Z*.209,Z,.013,.011,OLD,12)
  for s in PAIRS:self.pin(p+Y*.241-Z*.182+X*s*.112,X,.017,.091,GUN)
 def cluster(self):
  c=self.c
  st=self.d['steering']
  self.select('Steering',st)
  for s in PAIRS:
   base=self.N+X*.101*s
   head=st+X*.101*s+Y*.059
   d=unit(head-base)
   h=np.linalg.norm(head-base)
   self.profile(base,d,[(-.034,.025),(.042,.031),(.186,.029),(.198,.024),
     (h*.488,.022),(h*.49,.029),(h-.052,.033),(h-.025,.033),(h,.028)],
     [GUN,CAST,GUN,AL,BLACK,BRASS if self.dirt else CARBON,CAST,AL],12)
   for y in [.66,.954]:
    self.pin(mix(base,head,y),d,.038,.035,GUN,10)
    if s==1:self.pin(mix(base-X*.101,head-X*.101,y),X,.027,.219,GUN,10)
   self.sweep([base+V(.0,.042,.085),head+V(.021*s,-.226,-.086),head+V(.037*s,.019,.029),self.d['grips'][int(s>0)]],.0058,BLACK,6)
  if self.dirt:
   self.cushion([(-1.068,c-.09,c-.123,.054),(-1.,c-.091,c-.125,.099),(-.821,c-.069,c-.113,.105),(-.617,c-.104,c-.152,.091),(-.483,c-.116,c-.209,.096)],PA,.751,16)
  else:
   self.mudguard(self.N,-1.09,1.41,self.r+.051,.093,PA)
   for s in PAIRS:self.strut(self.N+V(s*.103,.02,.0),self.N+V(s*.081,.252,.211),.006,AL)
  p=self.d['lights']
  if self.dirt:
   self.panel(p+Z*.063,X,Y+Z*.252,.248,.229,.097,PA,.08,.027,4)
   self.panel(p+Z*.021,X,Y+Z*.252,.22,.131,.061,CARBON,.041,.01,3)
   self.panel(p,X,Y+Z*.252,.196,.098,.036,LENS,.031,.011,3)
   self.panel(p-Z*.015,X,Y+Z*.252,.131,.045,.015,LAMP,.019,.006,3)
   self.panel(p+V(0.,.147,.129),X,Y+Z*.581,.211,.161,.008,GLASS,.046,.002,4)
  else:
   self.profile(p,-Z,[(-.151,.037),(-.102,.098),(-.058,.108),(-.019,.109),(-.009,.107),(-.002,.099),(-.009,.093),
    (-.006,.067),(.0,.04),(.003,.026)], [CARBON,TRIM,CARBON,OLD,AL,GUN,LENS,LAMP,BULB],32)
  self.strut(st,p+Z*.059,.035,GUN)
  self.pin(st,X,.029,.216,OLD,12)
  for s,q in zip(PAIRS,self.d['grips']):
   u=unit(s*X+.244*Z)
   self.sweep([st,st+X*.084*s,q-u*.166,q],.014,GUN if self.dirt else AL,10)
   self.pin(q,u,.019,.131,RUB,12,.004)
   for i in [-.059,.058]:self.pin(q+u*i,u,.023,.009,TRIM)
   r=q-u*.079
   self.panel(r,X,Y,.05,.056,.059,CARBON,.013,.004)
   self.panel(r+Z*.027,X,Y,.032,.024,.016,REDOX if s>0 else TRIM,.006)
   self.sweep([r,r-Z*.055,q-Z*.065,q+u*.091-Z*.052],.0067,AL)
   self.pin(q+u*.091-Z*.052,u,.009,.018,AL,9,.004)
   if self.dirt:
    self.sweep([r-Z*.034,r-Z*.102,q-Z*.102,q+u*.104-Z*.072,q+u*.079],.013,INDIGO)
    self.panel(q-Z*.096,u,Y,.164,.067,.019,PA,.031,.006,2)
   q=q+V(.012*s,.141,-.076)
   self.sweep([r,r+V(.007*s,.085,-.022),q],.007,GUN if self.dirt else AL)
   if self.dirt:
    self.panel(q,X+s*.343*Z,Y+X*s*.176-.42*Z,.137,.086,.033,BLACK,.041,.012,3)
    self.panel(q+Z*.02+Y*.008,X+s*.343*Z,Y+X*s*.176-.42*Z,.122,.072,.006,MIRROR,.031,.001,3)
   else:
    self.pin(q,Z-X*.268*s+Y*.42,.057,.032,AL,18,.011)
    self.pin(q+Z*.02+Y*.008,Z-X*.268*s+Y*.42,.052,.007,MIRROR,18,.003)
   q=p+V(.156*s,-.039,.086)
   self.pin(q-X*.036*s,X,.01,.118,GUN)
   self.pin(q,Z,.029,.056,TRIM,12,.007)
   self.pin(q-Z*.031,Z,.024,.017,AMB,12,.007)
  center=st+V(0.,.129,.007)
  self.panel(center-Y*.059,X,Y,.214,.065,.073,CARBON,.028,.01,2)
  self.dials(center,.043,.051)
 def make(self):
  self.running_gear()
  self.motor()
  self.skin()
  self.cluster()
  self.wheel()
  self.end()

class RIB(Workshop):
 def sponsons(self):
  # One continuous U tube. Curved air chambers taper into cone end stops.
  stations=[(.684,.129,1.966,.041),(.684,.129,1.936,.083),(.684,.131,1.811,.164),(.684,.141,1.655,.226),
    (.684,.141,1.565,.237),(.684,.141,1.051,.237),(.684,.141,.501,.237),(.684,.141,.015,.237),
    (.684,.15,-.661,.237),(.679,.16,-.928,.237),(.641,.192,-1.159,.237),(.536,.219,-1.418,.237),
    (.39,.232,-1.608,.237),(.194,.252,-1.741,.237),(.0,.254,-1.766,.237)]
  stations+=[(-x,y,z,r) for x,y,z,r in stations[-2::-1]]
  curve=resample(stations,4)
  line=curve[:,:3]
  radius=curve[:,3,None,None]
  t=unit(np.gradient(line,axis=0))
  outer=unit(np.cross(t,Y))
  up=(np.cross(outer,t))
  def tube(angles,gap):
   uv=np.asarray(angles)[None,:,None]
   norm=outer[:,None,:]*np.cos(uv)+up[:,None,:]*np.sin(uv)
   return line[:,None,:]+norm*(radius+gap)
  angles=thin(33,pi,-pi)
  hull=tube(angles[:-1],0.)
  self.grid(hull,PA,cyclic=True)
  for k in [0,-1]:
   self.poly(hull[k],CARBON,Z)
   self.pin(line[k],Z,.051,.022,RUB,14,.005)
  # Heavy rub rail, contrasting pinstripe, repair strips over baffle seams.
  for h,w,g,m in [(0.,.256,.013,RUB),(.321,.047,.003,PAPER),(.433,.035,.003,TRIM),(-.365,.041,.003,TRIM)]:
   rows=tube(thin(5,h+w,h-w),g)
   self.grid(rows,m)
   if not h:
    for j in [0,2,4]:self.pipe(rows[:,j],.0084,BLACK,6)
  for j in [3,5,7,9,11,13,15,17,19,21,23,25]:
   k=j*4
   seam=hull[k]
   v=seam+unit(seam-line[k])*.0037
   self.grid([v-t[k]*.019,v+t[k]*.019],(2,'47403a'),cyclic=True)
  for side in PAIRS:
   # Lift handles and webbing. The line sags between isolated eyelets.
   ring=[]
   for z in [-1.142,-.641,.005,.634,1.244,1.572]:
    p=V(side*(.685 if z> -1. else .645),.378 if z>=0. else (.431 if z< -1. else .387),z)
    self.pin(p,Y,(.067,.089),.019,RUB,14,.005)
    self.pin(p+Y*.019,Y,.033,.032,GUN,9,.004)
    self.pipe([p+V(.0,.039+y*.023,x*.023) for x,y in oval(12)],.006,OLD,6,True,X)
    ring.append(p+Y*.042)
   for k in range(len(ring)-1):
    a,b=ring[k:k+2]
    mid=(a+b)*.5
    path=resample([a,mid+V(.154*side,-.028,.0),b],7)
    self.pipe(path,.012,BASE,7)
    self.pipe([p+V(.009*cos(j*2),.009*sin(j*2),0.) for j,p in enumerate(path)],.0039,CORD,5)
   for z in [-.334,.944]:
    p=V(.476*side,.254,z)
    self.panel(p,Z,Y,.25,.101,.023,BLACK,.042,.008,3)
    self.sweep([p-Z*.091,p-Z*.064-X*side*.061,p+Z*.064-X*side*.061,p+Z*.091],.016,CAST)
    self.pin(p-X*side*.061,Z,.021,.136,TRIM,10)
   for z in [1.22,-.731]:
    p=V(.531*side,.319,z)
    a=unit(Y-X*side)
    self.pin(p,a,.046,.021,GUN,16,.004)
    self.pin(p+a*.015,a,.031,.016,TRIM,9)
   for z in [1.303,-.455]:
    p=V(.918*side,.181,z)
    self.panel(p,Z,Y,.254,.113,.041,RUB,.039,.007,2)
    self.panel(p+X*.023*side,Z,Y,.212,.075,.009,REDOX,.022,.002,2)
    for i in range(3):self.panel(p+X*.029*side+Z*(i-1)*.041,Z,Y+Z*.33,.024,.071,.004,PAPER,.003,.001)
   p=V(side*.471,.254,-1.841)
   a=unit(X*side*.59-Z)
   self.pin(p,a,.082,.039,RUB,16,.009)
   self.pipe([p+V(.0,x*.051,.0)+a*(.043+y*.046) for x,y in oval(16)],.008,OLD,7,True)
 def decking(self):
  # Deep V with stepped chines, stainless rubbing strips and ribbed floorboards.
  rows=[]
  for z,w,d,y in [(-1.832,.083,.088,.29),(-1.617,.341,.048,.24),(-1.368,.483,-.056,.193),(-1.029,.659,-.159,.133),(-.547,.685,-.176,.131),
    (.0,.686,-.183,.131),(.823,.686,-.179,.131),(1.464,.674,-.148,.135)]:
   rows.append([V(w*x,h,z) for x,h in [(-1.,y),(-.951,d+.129),(-.855,d+.089),(-.817,d+.106),(-.08,d),(.08,d),(.817,d+.106),(.855,d+.089),(.951,d+.129),(1.,y)]])
  self.grid(rows,TRIM,-Y)
  self.poly(rows[0],RUB,-Z);self.poly(rows[-1],RUB,Z)
  for j in [2,4,5,7]:self.pipe(np.array(rows)[:,j],.012,CARBON,6)
  self.panel(V(.0,.185,1.469),X,Y,1.071,.423,.077,TRIM,.041,.008,2)
  self.panel(V(.0,.215,1.511),X,Y,.467,.365,.019,CAST,.013,.002,2)
  for z in thin(10,-1.005,1.33):
   self.panel(V(0.,.105,z),X,-Z,.971,.254,.033,FLOOR,.023,.007,2)
   for dy in [-.097,-.042,.042,.097]:self.pin(V(.0,.121,z+dy),X,.0058,.854,VINYL,5)
   for side in PAIRS:self.pin(V(.45*side,.122,z),Y,.012,.004,OLD,6)
  # Bow locker and lid. The cavity stays visible when open.
  self.panel(V(.0,.214,-1.421),X,Z,.633,.493,.129,BLACK,.091,.013,3)
  for s in PAIRS:
   self.panel(V(.0,.314,-1.421+s*.222),X,Y,.638,.144,.041,TRIM,.013)
   self.panel(V(.29*s,.314,-1.421),Y,Z,.144,.407,.044,TRIM,.012)
  self.select('Hatch',self.d['rear'])
  self.panel(V(.0,.395,-1.426),X,Z,.649,.479,.055,VINYL,.071,.013,3)
  self.panel(V(.0,.437,-1.426),X,Z,.604,.42,.066,LEATHER,.08,.021,3)
  self.panel(V(.0,.375,-1.174),X,Y,.093,.074,.016,AL,.009,.004)
  self.pin(V(.0,.371,-1.162),Z,.019,.017,BLACK,8)
  self.select('Hull')
  p=self.d['lights']
  self.panel(p,X,Y,.251,.096,.145,TRIM,.038,.011,3)
  self.panel(p-Z*.077,X,Y,.184,.061,.034,LAMP,.026,.009,3)
  for s in PAIRS:
   self.pin(V(s*.388,.467,-1.601),Y,.051,.039,CARBON,16,.008)
   self.pin(V(s*.388,.497,-1.601),Y,.041,.032,RED if s<0 else (8,'79a796'),16,.009)
 def helm(self):
  p=self.d['steering']
  a=self.d['dial_axis']
  b=np.cross(a,X)
  self.panel(V(.24,.359,-.248),X,Y,.413,.569,.288,PALE,.068,.036,4)
  self.panel(V(.24,.667,-.161),X,b,.464,.281,.174,TRIM,.043,.019,3)
  self.panel(V(.24,.699,-.128),X,b,.443,.259,.132,CARBON,.039,.016,3)
  self.strut(p,p-Z*.232,.046,GUN,16)
  self.dials(V(.266,.757,-.041),.048,.059)
  for j in range(3):
   q=V(.113,.719,-.024)+b*j*.023
   self.pin(q,a,.009,.02,[RED,AMB,LENS][j],9)
  self.panel(V(.455,.436,-.103),Z,Y,.272,.203,.081,PALE,.017,.006)
  self.panel(V(.492,.452,.011),Z,Y,.233,.116,.07,TRIM,.053,.014,3)
  self.strut(V(.494,.453,.066),V(.494,.574,-.012),.016,CAST)
  self.pin(V(.494,.596,-.024),X,.031,.086,CARBON,12,.009)
  self.pipe([V(.029,.317,-.142),V(.024,.826,-.244),V(.085,.894,-.259),V(.381,.894,-.259),V(.458,.828,-.244),V(.452,.476,-.183)],.012,AL,9)
  self.panel(V(.239,.769,-.238),X,Y-Z*.222,.412,.211,.009,GLASS,.039,.002,3)
  self.select('Steering',p)
  self.pipe([p+X*.139*x+Y*.139*y for x,y in oval(32)],.016,RUB,10,True,Z)
  self.pin(p,Z,.042,.069,CARBON,16,.011)
  self.pin(p+Z*.037,Z,.028,.013,AL,16,.004)
  for j in range(3):
   u=rot(Z,j*tau/3)@(-Y)
   self.strut(p,p+u*.138,(.016,.009),OLD)
  self.select('Hull')
  for j in range(3):
   q=V(.402,.746,-.038)+b*(j-1)*.031
   self.pin(q,a,.013,.034,CAST,10)
   self.pin(q+.018*a,a,.008,.014,BLACK,10)
  self.select('Saloon')
  for s in PAIRS:
   self.panel(V(.318*s,.236,.551),Z,Y,.277,.231,.042,TRIM,.019,.004)
   self.pin(V(.318*s,.377,.754),Y,.017,.494,OLD,8)
  self.panel(V(.0,.341,.548),X,Z,.943,.352,.07,TRIM,.042,.012)
  self.panel(V(.0,.388,.548),X,Z,.906,.339,.074,OILED,.047,.023,3)
  self.panel(V(.0,.541,.743),X,Y+Z*.141,.856,.177,.091,LEATHER,.052,.027,4)
  for j in range(7):self.panel(V((j-3)*.116,.543,.695),X,Y+Z*.141,.113,.132,.021,OILED,.029,.006,2)
 def outboard(self):
  self.select('Hull')
  for s in PAIRS:
   q=V(.137*s,.365,1.481)
   self.panel(q,Z,Y,.191,.184,.049,GUN,.037,.009)
   self.pin(q+Y*.035,Z,.016,.283,CAST,10)
   self.pin(q+Y*.035-Z*.143,X,.009,.099,AL)
   self.pin(q+X*s*.027,X,.023,.021,AL,6)
  p=self.d['fuel']
  self.panel(p-Y*.106,X,Y,.262,.185,.41,REDOX,.048,.019,3)
  self.pin(p,Y,.036,.032,BLACK,9)
  for z in [-.123,.123]:self.panel(p+V(.0,-.113,z),X,Y,.274,.201,.027,BASE,.053,.004,2)
  self.sweep([p+X*.059,p+X*.166+Z*.131,V(-.147,.415,1.369),V(.0,.417,1.763)],.012,BLACK)
  self.select('Battery',V(.333,.261,1.16))
  self.panel(V(.333,.25,1.159),X,Y,.232,.202,.337,BLACK,.017)
  for s in PAIRS:self.pin(V(.317,.352,1.159+.108*s),Y,.021,.041,AL if s<0 else RED)
  self.select('Engine',V(.0,.703,1.758))
  self.panel(V(.0,.481,1.656),X,Y,.245,.301,.269,TRIM,.066,.028,3)
  self.profile(V(.0,.0,1.754),Y,[(-.447,.009,.064),(-.29,.039,.129),(.031,.064,.141),(.348,.083,.168),(.512,.144,.184)],GUN,16,True,u=X)
  self.panel(V(.0,-.191,1.8),X,Z,.253,.434,.023,CAST,.087,.005,2)
  self.pin(V(0.,-.304,1.773),Z,.056,.302,GUN,16,.026)
  self.panel(V(.0,.574,1.765),X,Y,.361,.152,.471,CARBON,.057,.024,4)
  self.panel(V(.0,.726,1.765),X,Y,.287,.212,.31,GUN,.041,.013,2)
  for j in range(8):self.panel(V(.0,.676+.021*j,1.767),X,Z,.316,.327,.011,CAST,.048,.0,2)
  self.select('Plug',V(.0,.816,1.702))
  self.pin(V(.0,.826,1.692),Y,.011,.065,PAPER,10)
  self.select('Bonnet',self.d['hood'])
  self.cushion([(1.542,.805,.638,.113),(1.581,.859,.637,.163),(1.735,.892,.639,.194),(1.908,.878,.638,.192),(1.977,.829,.648,.159),(1.992,.762,.688,.116)],CARBON,.452,24)
  for s in PAIRS:
   self.panel(V(s*.193,.744,1.804),Z,Y+Z*.147,.292,.039,.014,RED,.012,.002)
   for j in range(5):self.panel(V(s*.194,.802,1.764+j*.03),Z,Y+Z*.157,.018,.049,.012,VENT,.006,.002)
   self.panel(V(s*.198,.713,1.805),Z,Y+Z*.147,.251,.01,.01,PAPER,.004,.002)
  p=self.d['propeller']
  self.select('Propeller',p)
  self.pin(p,Z,.041,.133,OLD,12,.006)
  for i in range(3):
   spokes=[]
   for j in thin(7,.0,1.):
    a=rot(Z,tau*i/3+j*.481)
    b=rot(Y,.67-j*.31)
    w=.031+.032*sin(j*pi)-.012*j
    spokes.append([p+a@(Y*(.025+.096*j)+b@(X*u*w+Z*.011*u*u)) for u in thin(5,-1.,1.)])
   self.grid(spokes,AL)
 def make(self):
  self.sponsons()
  self.decking()
  self.helm()
  self.outboard()
  self.end()

if __name__=='__main__':
 keys=['scout','roadster','tender']
 for key in sys.argv[1:] or keys:
  if key not in keys:raise ValueError(key)
  (RIB(key) if key=='tender' else Twin(key)).make()
 text='extends RefCounted\n# Metres. Single-track and inflatable craft mounts from pipeline/marina.py.\nconst MODELS={\n'
 text+='\n'.join('\t'+gd(k)+':'+gd(mounts(k))+',' for k in keys)+'\n}\n'
 Path('marina_shapes.gd').write_bytes(text.encode('utf8'))
