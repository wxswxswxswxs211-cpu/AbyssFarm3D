"""Original North Coast fleet. Axes in metres, -Z forward. Build from the
project directory with python pipeline/caravan.py [model ...], then run
bake_detail.gd for press_<model>. Geometry and gameplay mounts share these
values. Never sample render bounds for seat positions or saved positions.
"""
from coach import *

# Body half length, half width, roof height; axle positions, tyre radius and width;
# occupant rise and fore/aft shift; windscreen feet/crown, last roof bow,
# backlight foot; belt height, lower edge, cab rear, doors per side, rim.
D={
 'linen': (1.981,.855,1.492, -1.276,1.117,.302,.188, -.026,.034, -1.014,-.446,1.358,1.855, .923,.208,1.891,2,1),
 'mir':   (2.397,.922,1.535, -1.439,1.378,.335,.202, .012,.052,-1.017,-.506, .887,1.324, .967,.251,2.333,2,0),
 'riva':  (2.213,.869,1.461, -1.327,1.186,.303,.188, -.045,.003,-1.048,-.396,.889,1.302, .904,.238,2.149,2,4),
 'ridge': (1.922,.87,1.761, -1.196,1.008,.369,.218, .178,.011,-.994,-.539,1.501,1.791,1.109,.352,1.838,1,4),
 'ward':  (2.376,1.074,1.959, -1.595,1.522,.441,.309, .291,.041,-.969,-.648,1.167,2.047,1.216,.446,2.274,2,3),
 'dispatch':(2.61,1.003,2.342, -1.489,1.443,.354,.231, .28,-.671,-1.918,-1.461,2.267,2.474,1.238,.31,2.536,1,0),
 'tram':  (4.252,1.224,3.017,-2.406,2.167,.496,.277, .654,-2.719,-4.021,-3.771,3.831,4.024,1.551,.398,4.139,1,4),
 'wagon6':(3.643,1.203,2.878,-2.471,1.564,.539,.328, .871,-1.154,-2.071,-1.844,-.465,-.413,1.817,.843,-.294,1,4),
 'forge': (3.799,1.209,2.971,-2.211,1.716,.541,.325,1.026,-2.37,-3.595,-3.403,-1.754,-1.681,1.992,.978,-1.567,1,3)
}
COLORS={
 'linen':['852e2b','b39769','364d65'],'mir':['454d52','7c987e','baa67a'],
 'riva':['798d94','53694c','b5a278'],'ridge':['526452','8b5a31','bcb598'],
 'ward':['676849','645e49','5b6455'],'dispatch':['c2bba0','92958b','656f80'],
 'tram':['c5b592','ccc3a2','a8c1bb'],'wagon6':['525c47','68614c','656a50'],
 'forge':['9d5d3a','41685c','637a80']
}
# Design files for the utility bodies share the same cab, running gear and frame.
BEDS={'rail':'platform','tarp':'canvas','mast':'signals','frame':'chassis'}
def dim(name):
 return D['wagon6' if name in BEDS else name]

class Caravan(Coach):
 def __init__(self,name):
  self.family='wagon6' if name in BEDS else name
  d=dim(name)
  super().__init__(d[-1])
  self.key=name
  (self.L,self.W,self.H,self.a,self.b,self.r,self.ty,self.lift,self.dz,
   self.N,self.A,self.D,self.T,self.line,self.bottom,self.end,self.nrows,self.i)=d
  self.bus=name=='tram';self.van=name=='dispatch'
  self.truck=self.family in ['forge','wagon6']
  self.long=self.truck or self.bus or self.van
  self.off=name in ['ridge','ward']
  self.armor=name=='ward'
  self.saloon=name in ['riva','mir']
  self.short=not self.off and not self.long
  self.hatch=not self.saloon and not self.truck
  self.coupe=False;self.p911=False;self.estate=True
  self.wheelx=self.W-self.ty*.472-.026
  self.Wt=self.W-(.121 if self.short else .081 if self.off else .077)
  self.base=self.H-.101
  self.rows=[0,1] if self.nrows==2 else [0]
  self.hood=[0.,0.,max(.933,self.line-self.lift)]
  self.drop=.0
  self.plain=self.armor or self.truck or self.off
  self.chrome=OLD if name in ['mir','riva','ridge','tram'] else TRIM
  self.opening=min(self.N+.073,self.dz-.863)
  if self.bus:self.opening=self.N+.287
  self.land=self.dz+(.118 if self.nrows==2 else .307 if self.off else .178)
  self.seams=[self.opening,self.land]+([min(self.T-.028,self.dz+1.064)] if self.nrows==2 else [])
  self.cut=self.line-.034
  self.belt=self.line-(.064 if not self.plain else .119)
  self.end_h=self.line-.065 if self.saloon else self.line
  self.rear_axles=[self.b]+([self.b+1.238] if self.truck else [])
  self.axles=[self.a]+self.rear_axles
  self.hoodfront=-self.L+.111
  self.short_nose=name in ['dispatch','tram','forge']
  self.glove=self.N-.047
  self.gate=self.T-.031 if self.saloon else self.D+.016
  self.plateZ=self.L-.053
  self.motor_y=self.line-.048
  self.mechanical=[]
  self.tint=(1,'f8f9f9')
  if self.armor or self.truck:
   self.trim=(6,'494738');self.inset=(7,'666350');self.pipework=(6,'454533')
  self.levels={}
  self.door_marks=[]

 def section(self,z):
  # Plan taper and shoulder. Splay the lower side into a rolled return at the arch.
  a=clamp((-z/self.L-.665)/.335);b=clamp((z/self.L-.762)/.238)
  return self.W-(a*a*.066+b*b*.063 if self.short else a*a*.031+b*b*.039)
 def crest(self,z):
  t=z/self.L
  return self.line+(.034*t-.032*t*t if self.short else 0.)
 def skin(self,s,z,y,gap=0.):
  u=clamp((y-self.bottom)/(self.line-self.bottom))
  tuck=(.061 if self.short else .041)*(1-u)**3
  return V(s*(self.section(z)+gap-.013*u**4-tuck),y,z)
 def side_hi(self,s,z,t,gap=.0):
  y=mix(self.crest(z),self.base,t)
  w=mix(self.section(z)-.013,self.Wt,t)+(.022 if self.short else .009)*sin(pi*t)
  return V(s*(w+gap),y,z)
 def wheel_lip(self,z):
  y=self.bottom
  for axle in self.axles:
   R=self.r+(.076 if not self.plain else .131)
   d=abs(axle-z)/R
   if d>=1.:continue
   q=2.47 if self.plain else 2.18
   y=max(y,self.r+R*pow(1-d**q,1/q))
  return y
 def edges(self):
  zs=[-self.L+.071,self.end,self.N,self.T,*self.seams]
  zs.extend(thin(17,-self.L+.071,self.end))
  for axle in self.axles:
   if axle>self.end+.1:continue
   R=self.r+(.076 if not self.plain else .131)
   zs.extend(axle+R*cos(t) for t in thin(23,0.,pi))
   zs.extend([axle-R-.004,axle+R+.004])
  return split_sorted([z for z in zs if -self.L+.07<=z<=self.end+.0001],.0001)
 def part_at(self,s,z):
  for i in range(self.nrows):
   if self.seams[i]<z<self.seams[i+1]:return 'Leaf'+str(i*2+int(s>0))
  return 'Hull'

 def flanks(self):
  zs=self.edges()
  for s in [-1.,1.]:
   sign=X*s
   for i in range(len(zs)-1):
    a,b=zs[i:i+2]
    key=self.part_at(s,(a+b)*.5)
    self.select(key)
    inner=[]
    for z in [a,b]:
     y0=min(self.wheel_lip(z),self.crest(z)-.036);h=self.crest(z)
     inner.append([self.skin(s,z,mix(y0,h,t)) for t in [0.,.057,.334,.72,.933,.998,1.]])
    self.grid(inner,PA,sign,mod=[[.72,.86,1.,.984,.95,.84,.91]]*2)
    self.grid([[row[0],row[0]-X*s*.105] for row in inner],WELL,-Y)
    if key!='Hull':
     self.grid([[pt-X*s*.055 for pt in row] for row in inner],self.trim,-sign)
     self.grid([[row[-1],row[-1]-X*s*.055] for row in inner],RUB,Y)
    elif self.long and self.bus:
     self.grid([[self.skin(s,z,self.line+t,.002) for t in [-.168,-.044]] for z in [a,b]],(3,'7e3c30'),sign)
    if max(self.wheel_lip(a),self.wheel_lip(b))<self.belt-.057:
     for off,ht,col in [(-.109,.037 if not self.armor else .077,self.chrome),(-.076,.007,OLD)]:
      self.grid([[self.skin(s,z,self.crest(z)+off+y,.0055) for y in [0.,ht]] for z in [a,b]],col,sign)
    if max(self.wheel_lip(a),self.wheel_lip(b))<=self.bottom+.013:
     self.grid([[self.skin(s,z,self.bottom+y,.005) for y in [0.,.043]] for z in [a,b]],RUB,sign)
   for i in range(self.nrows):
    a,b=self.seams[i:i+2];z=b-.157
    index=i*2+int(s>0)
    pivot=self.skin(s,a,self.line-.19,.012)
    self.select('Leaf'+str(index),pivot)
    za=z if not (self.long and z>self.end) else self.end-.168
    grip=self.skin(s,za,self.line-.112,.011)
    self.door_marks.append((index,pivot,grip))
    for z in [a+.005,b-.005]:
     start=min(self.wheel_lip(z),self.crest(z)-.018)
     cut=[self.skin(s,z,y,.001) for y in thin(7,start,self.crest(z))]
     self.pipe(cut,.005,RUB,5)
     self.grid([[p,p-sign*.056] for p in cut],JAMB,Z*(1 if z>a+.006 else -1))
    self.panel(grip,Z*s,Y,.206,.054,.014,BASE,.019,.003,2)
    self.panel(grip+sign*.017+.009*Y,Z*s,Y,.172,.023,.029,OLD if self.key=='mir' else TRIM,.009,.005)
    self.pin(grip+Z*.068-Y*.046,sign,.012,.012,OLD,8)
    self.pin(grip+Z*.068-Y*.046+sign*.007,sign,.006,.002,BASE,8)
    center=self.skin(s,.38*a+.62*b,self.line-.262,-.081)
    self.panel(center,Z*s,Y,.32,.053,.079,VINYL,.014)
    self.panel(center+.096*Y,Z,Y,.118,.046,.025,BASE,.009)
    self.panel(center+.1*Y-sign*.016,Z,Y,.096,.018,.019,OLD,.007)
    if self.plain:
     for h in [self.line-.177,self.line-.424]:
      p=self.skin(s,a,h,.018)
      self.panel(p,Z,Y,.096,.039,.026,PA,.004)
      self.pin(p+sign*.016,Y,.014,.082,TRIM,8)
    if i==0:self.wing(s,a+.11)
   self.select('Hull')
   # Solid cabin sill and inner door ring, so opening a leaf reveals a jamb.
   for j,z in enumerate(self.seams):
    y0=min(self.wheel_lip(z),self.crest(z)-.075)
    r=self.crest(z)-y0
    self.panel(self.skin(s,z,(y0+self.crest(z))*.5,-.092),Z,Y,.049,r,.047,TRIM,.012)
   self.panel(V(s*(self.W-.138),self.bottom+.029,(self.land+self.opening)*.5),Z,Y,
              self.land-self.opening+.015,.076,.142,TRIM,.017,.005)
   for z in self.axles:
    if z>self.end+.1:continue
    R=self.r+(.076 if not self.plain else .131)
    ts=thin(25,.001,pi-.001);q=2.47 if self.plain else 2.18
    arc1=[self.skin(s,z+R*cos(t),self.r+R*max(0.,1-abs(cos(t))**q)**(1/q),.012) for t in ts]
    for a,b in zip(arc1,arc1[1:]):
     self.select(self.part_at(s,(a[2]+b[2])*.5))
     self.pipe([a,b],.027 if self.plain else .012,TRIM if self.off else PA,6,caps=False)
    self.select('Hull')
    self.grid([[p-sign*.036,p-sign*(self.ty+.153)] for p in arc1],WELL,-Y)
    self.poly([p-sign*(self.ty+.159) for p in arc1],WELL,sign)
    if self.off or self.long:
     self.panel(V(s*self.wheelx,.347 if not self.truck else .526,z+R+.033),X,Y,self.ty+.046,.36,.016,RUB,.012)
   if self.off:
    self.panel(V(s*self.W,self.bottom-.067,(self.a+self.b)*.5),Z,X,self.b-self.a-2*self.r-.287,.2,.083,TRIM,.041,.013)
  self.select('Hull')
 def wing(self,s,z):
  w=self.W
  p=V((w+.164)*s,self.line+(.239 if self.long else .114),z+.041)
  self.pipe([self.skin(s,z,self.line-.026),p-Z*.069-X*s*.039,p-Z*.038],.022,TRIM,7)
  u=unit(X-Z*.29*s)
  a,h=(.175,.274) if self.long else (.196,.109)
  self.panel(p,u,Y,a,h,.088,TRIM,.036,.012,3)
  self.panel(p+Z*.042,u,Y,a-.017,h-.018,.009,MIRROR,.032,.002,2)
  if self.long:
   self.pipe([p-Z*.054,p+Y*.27-Z*.063,p+Y*.293-X*s*.142],.013,TRIM,7)
 def window(self,s,a,b,c,d,style='flat'):
  # Side glass and its seal share the door's pivot. Vary the rear quarter
  # and vent divider separately; keep a structural post between apertures.
  width=min(b-a,d-c)
  def pt(u,v,off=0.):
   t=(.066+.84*v) if style!='wall' else v
   z=mix(mix(a,b,u),mix(c,d,u),t)
   return self.side_hi(s,z,t,off)
  if width<.071 or style=='wall':
   self.grid([[self.side_hi(s,mix(l,r,t),t,.003) for t in thin(8,0.,1.)] for l,r in [(a,c),(b,d)]],PA,X*s)
   if width>.35:
    # Recess in a pressed panel van side.
    rim=[pt(u,v,.011) for u,v in [(.064,.128),(.92,.128),(.92,.84),(.064,.84)]]
    self.pipe(rim,.009,(1,'b5b4ae'),6,True,X)
   return
  lo,hi=.028/width,1.-.029/width
  for ia,ib,col in [(0.,lo,PA),(lo,hi,GLASS),(hi,1.,PA)]:
   self.grid([[pt(u,v,.0 if col==GLASS else .006) for v in thin(6,0.,1.)] for u in [ia,ib]],col,X*s)
  for u in [lo,hi]:
   self.pipe([pt(u,v,.007) for v in thin(6,0.,1.)],.016,RUB,6)
  for v in [0.,1.]:
   t=.066+.84*v
   self.pipe([pt(lo,v,.007),pt(hi,v,.007)],.017,RUB,6)
   if not v:self.pipe([pt(lo,v,.022),pt(hi,v,.022)],.006,self.chrome,6)
   self.grid([[self.side_hi(s,mix(mix(a,b,u),mix(c,d,u),k),k,.005) for k in [t,v]] for u in [0.,1.]],PA,X*s)
  if style in ['vent','bus'] and width>.45:
   if style=='bus':
    self.pipe([pt(lo,.702,.008),pt(hi,.702,.008)],.017,OLD,6)
    self.pipe([pt(.53,.702,.008),pt(.53,1.,.008)],.015,OLD,6)
   else:self.pipe([pt(.165,.0,.006),pt(.214,1.,.006)],.012,TRIM,5)

 def canopy(self):
  self.select("Hull")
  # Double rolled gutter with shallow camber; five elevations across roof width.
  width=self.Wt;h=self.H
  def roof(x,z):
   y=h-.063*abs(x)**4-.014*abs((z-self.A)/(self.D-self.A)*2.-1.)**6
   return V(x*width,y,z)
  xs=thin(13,-1.,1.);zs=thin(11,self.A,self.D)
  self.grid([[roof(x,z) for z in zs] for x in xs],PA,Y)
  self.grid([[roof(x,z)-.033*Y for z in zs] for x in xs],VINYL,-Y)
  for s in [-1.,1.]:
   self.select("Hull")
   self.grid([[roof(s,z),roof(s,z)-Y*.031,self.side_hi(s,z,1.),self.side_hi(s,z,1.)-X*s*.034] for z in zs],PA,s*X)
   self.pipe([roof(s,z)+s*X*.009 for z in zs],.013,self.chrome,6)
   # Body pillars stay behind as the doors swing.
   self.window(s,self.N,self.opening,self.A,self.A+.067,'wall')
   high=[self.A+.068]+self.seams[1:]
   if self.saloon:high[-1]=min(self.D-.078,self.seams[-1])
   if self.truck:high[-1]=min(self.D-.078,self.seams[-1])
   for i in range(self.nrows):
    a,b=self.seams[i:i+2]
    self.select('Leaf'+str(i*2+int(s>0)))
    self.window(s,a+.003,b-.003,high[i]+.002,high[i+1]-.002,'vent' if self.key in ['mir','ward','ridge','wagon6','rail','tarp','mast','frame'] else 'flat')
    self.select('Hull')
    for z0,z1 in [(a,high[i]),(b,high[i+1])]:
     self.pipe([self.side_hi(s,mix(z0,z1,t),t,-.037) for t in thin(7,0.,1.)],.034,TRIM,7)
   a=self.seams[-1];c=high[-1]
   if self.bus:
    span=self.T-a-.119
    for j in range(6):
     self.window(s,a+span*j/6,a+span*(j+1)/6,c+(self.D-c-.073)*j/6,c+(self.D-c-.073)*(j+1)/6,'bus')
     self.pipe([V(s*(self.Wt-.018),self.base,c+span*j/6),V(s*(self.W-.066),self.line-.063,a+span*j/6)],.024,TRIM,6)
    self.window(s,self.T-.119,self.T,self.D-.073,self.D,'wall')
   elif self.van:
    for j in range(2):
     self.window(s,mix(a,self.T,j*.5),mix(a,self.T,.5+j*.5),mix(c,self.D,j*.5),mix(c,self.D,.5+j*.5),'wall')
    self.panel(V(s*self.W,self.line-.148,.694),Z,Y,2.648,.055,.019,TRIM,.009)
   elif self.off or self.key=='linen':
    self.window(s,a,self.T-.122,c,self.D-.093,'flat')
    self.window(s,self.T-.122,self.T,self.D-.093,self.D,'wall')
   else:self.window(s,a,self.T,c,self.D,'wall')
  for end in [0,1]:
   self.select("Hatch" if end and self.hatch else "Hull")
   sign=1. if end else -1.
   foot=self.T if end else self.N
   crown=self.D if end else self.A
   def wind(x,t):
    w=self.side_hi(1.,foot,.0)
    base=V(x*w[0],w[1]+.021*(1.-x*x),foot+sign*.037*(1.-x*x))
    p=mix(base,roof(x,crown),t)
    return p+sign*Z*.029*sin(t*pi)*(1-x*x)
   for a,b,c in [(0.,.069,PA),(.069,.911,GLASS),(.911,1.,PA)]:
    self.grid([[wind(x,t) for t in thin(6,a,b)] for x in xs],c,Z*sign)
   for side in [-1.,1.]:
    self.pipe([wind(side,t) for t in thin(6,0.,1.)],.037,PA,8)
    self.pipe([wind(side*.951,t) for t in thin(6,.069,.911)],.016,RUB,6)
   for t in [.069,.911]:
    self.pipe([wind(x,t) for x in xs],.018,RUB,6)
   if (self.bus or self.armor or self.truck) and not end:
    self.pipe([wind(0.,t) for t in thin(5,0.,1.)],.031,TRIM,7)
   if not end:
    for s in [-1,1]:
     p=wind(.43*s,.034)-Z*.033;q=wind(.43*s-.286,.144)-Z*.033
     self.pipe([p,q],.011,TRIM,6)
     self.pipe([q-X*.192,q+X*.192],.011,RUB,6)
     self.pin(p,Z,.022,.046,TRIM,8)
  self.select('Hull')
  if self.key=='ridge' or self.bus:
   for s in [-1.,1.]:
    for z in thin(5,self.A+.169,self.D-.168):
     p=roof(s*.86,z)
     self.pin(p+Y*.04,Y,.023,.084,TRIM,8)
    self.pipe([roof(s*.86,z)+Y*.086 for z in zs],.021,TRIM,8)
   for z in thin(4,self.A+.174,self.D-.174):
    p=roof(.86,z)+Y*.093
    self.pipe([p,p-1.72*width*X],.016,OLD,7)
  if self.bus:
   for z in [-1.984,.469,2.485]:
    self.panel(V(.0,h+.036,z),X,Z,.957,.668,.122,PALE,.068,.014)
    for j in range(9):self.box(V(.0,h+.102,z+(j-4)*.053),(.813,.021,.026),TRIM)

 def deck(self):
  # Pressed bonnet and inner return. On forward-control vehicles this is
  # a pull-up front service flap, leaving the windscreen and cab intact.
  self.select('Hull')
  a=self.hoodfront;b=self.N
  wide=self.W
  x0=.764 if self.short else .801
  def lid(x,z):
   y=self.crest(z)
   u=(z-a)/(b-a)
   return V(x*(self.section(z)-.013),y+(1.-x*x)*(.025-.044*(1.-u)**3)+.008*sin(x*3*pi)**2,z)
  for s in [-1.,1.]:
   self.grid([[lid(s*x,z) for z in thin(8,a,b)] for x in [x0,1.]],PA,Y)
   self.grid([[lid(s*x0,z),lid(s*x0,z)-Y*.167] for z in thin(8,a,b)],TRIM,-s*X)
  self.select('Bonnet',V(.0,self.line+.016,b))
  xx=thin(15,-x0,x0)
  self.grid([[lid(x,z) for z in thin(8,a,b)] for x in xx],PA,Y)
  self.grid([[lid(x,z)-.022*Y for z in thin(8,a,b)] for x in xx],JAMB,-Y)
  for s in [-1.,1.]:
   self.pipe([lid(x0*s,z) for z in thin(8,a,b)],.006,RUB,6)
   self.pipe([lid(s*.671,z)-.027*Y for z in thin(6,a+.033,b-.015)],.013,TRIM,6)
   if self.armor or self.truck:
    self.panel(lid(.524*s,b-.044),X,Z,.073,.149,.036,TRIM,.009)
    self.pin(lid(.524*s,b),X,.018,.102,OLD,7)
  for z in [a,b]:
   self.grid([[lid(x,z),lid(x,z)-.024*Y] for x in xx],PA,Z if z==b else -Z)
   self.pipe([lid(x,z)-Y*.003 for x in xx],.006,BASE,6)
  if self.armor or self.key in ['ridge','mir','riva']:
   q=lid(0.,b-.18)
   for s in [-1.,1.]:
    for j in range(12):
     self.panel(q+Z*(j-6)*.02+X*.26*s,X,Z,.353,.013,.02,TRIM,.004,.002)
  self.select('Hull')
  # Flange and removable service cradle.
  centre=(a+b)*.5
  zsize=b-a
  bottom=self.line-(.615 if not self.short_nose else .471)
  self.panel(V(0.,bottom,centre),X,-Z,wide*1.897,zsize+.016,.044,WELL,.023)
  for z in [a,b]:
   self.panel(V(0.,.5*(bottom+self.line),z),X,Y,wide*1.71,self.line-bottom-.034,.051,WELL,.017)
  unit=min(.884,(zsize-.078)/.799)
  self.mechanical=[(V(0.,bottom+.266*unit,centre+.05*unit),unit),
     (V(.0,bottom+.13*unit,a+.088*unit),unit*.927),
     (V(.612*wide,bottom+.102,centre-.061*unit),min(.807,unit)),
     (V(-.266*unit,bottom+.495*unit,centre+.193*unit),.62*unit),
     (V(-.612*wide,bottom+.115,centre-.071*unit),min(.878,unit))]
  # The front cover pivots on the front edge of a short forward-control cab.
  if self.short_nose:
   self.pivots['Bonnet']=V(.0,self.line+.006,self.N)
  if self.truck:
   self.panel(V(0.,self.line*.5+self.bottom*.5,self.end),X,Y,self.W*1.934,self.line-self.bottom,.056,PA,.021)
   return
  self.gate_liner()

 def gate_liner(self):
  l=self.L;w=self.W;y=self.bottom+.169;t=self.T
  z=self.end
  self.select("Hull")
  panel=self.line-.031
  self.panel(V(0.,y-.023,(t+z)*.5),X,-Z,w*1.907,max(.32,z-t+.107),.073,FLOOR,.012)
  if not self.long:
   self.panel(V(.0,(panel+y)*.5,min(t-.014,1.28+self.dz)),X,Y,1.387,panel-y,.058,FLOOR,.012)
  self.panel(V(.0,y*.5+self.bottom*.5,z),X,Y,w*1.888,y-self.bottom,.057,PA,.021)
  for s in [-1.,1.]:
   self.panel(V(w*s*.833,.5*(panel+y),z-.016),X,Y,w*.256,panel-y+.06,.088,PA,.033)
  self.select("Hatch",V(.0,self.H-.044,self.gate) if self.hatch else V(.0,panel+.035,t))
  self.panel(V(.0,.5*(panel+y)+.017,z+.009),X,Y,w*1.384,panel-y+.022,.061,PA,.032,.009,2)
  self.panel(V(.0,.5*(panel+y)+.011,z-.027),X,Y,w*1.374,panel-y-.012,.02,VINYL,.029)
  self.panel(V(.0,panel-.104,z+.037),X,Y,.308,.058,.056,TRIM,.013)
  self.pin(V(.0,panel-.106,z+.069),Z,.015,.018,AL,9)
  if self.saloon:
   self.panel(V(.0,panel+.029,(t+z)*.5),X,-Z,w*1.453,z-t+.031,.047,PA,.018)
   self.select("Hull")
   for s in [-1.,1.]:
    self.panel(V(s*w*.842,panel+.027,(t+z)*.5),X,-Z,w*.229,z-t+.014,.04,PA,.014)
  else:
   self.panel(V(.0,panel+.017,(t+z)*.5),X,-Z,w*1.89,z-t+.086,.068,PA,.026)
   self.panel(V(.0,self.H-.109,self.D+.026),X,Y,.321,.034,.047,RED,.011)
  self.select("Hatch")
  self.registration(V(.425 if self.off else .0,mix(y,panel,.37),z+.049),1.)
  self.select('Hull')
 def lights(self,point,s):
  # Deep separate bowls, metal bezels, dark gasket and stepped fluted lenses.
  p=point.copy()
  if self.key in ['mir','ridge','ward','rail','tarp','frame','mast','tram']:
   twin=self.key in ['mir','tram']
   r=.084 if twin else (.127 if self.truck else .096)
   for j in range(2 if twin else 1):
    c=p+X*s*(.5-j)*.191 if twin else p
    self.profile(c,-Z,[(-.065,r*1.35),(.007,r*1.27),(.03,r*1.17),(.031,r),(.046,r*.889),(.053,r*.366)],
                 [BASE,TRIM,self.chrome,LAMP,LAMP],18,True)
    for off in [-.52,-.24,.0,.24,.52]:
     q=c-Z*.052+X*r*off
     self.pin(q,Y,.0016,r*1.48,(8,'c9c9b7'),4)
    if self.armor or self.truck:
     for h in [-1.,1.]:
      self.pipe([c+V(x,r*h*.37,-.069) for x in [-.156,.156]],.009,TRIM,6)
  else:
   ww=.342 if self.short else .39
   h=.144 if self.short else .175
   self.panel(p,X,Y,ww+.046,h+.041,.071,RUB,.031)
   self.panel(p-Z*.039,X,Y,ww,h,.034,OLD,.018)
   self.panel(p-Z*.061,X,Y,ww-.017,h-.02,.024,LAMP,.016,.005,2)
   for j in range(11):
    self.pin(p-Z*.075+X*(j-5)*ww/12.,Y,.0013,h-.042,(8,'d5d6c9'),4)
   self.panel(p-Z*.077+X*s*ww*.233,X,Y,.0065,h-.015,.005,TRIM,.003)
  self.panel(p-Y*.174+X*s*.076,X,Y,.16,.044,.069,AMB,.009)
  self.panel(p-Y*.174-X*s*.059,X,Y,.089,.044,.066,LAMP,.009)

 def bumpers(self):
  self.select('Hull')
  w=self.W;L=self.L
  low=self.bottom
  front=-L+.083
  middle=self.line-.205
  capsule=.159 if not self.plain else .211
  if self.short_nose:
   for s in [-1.,1.]:
    self.panel(V(s*w*.759,(low+self.line)*.5,front),X,Y,w*.431,self.line-low-.02,.119,PA,.048,.013,3)
   self.panel(V(.0,(low+self.line)*.5,front+.461),X,Y,w*1.26,self.line-low,.036,WELL,.013)
   self.panel(V(.0,low+.067,front+.208),X,Z,w*1.77,.517,.153,TRIM,.026)
  else:
   self.panel(V(.0,(low+self.line)*.5,front),X,Y,w*1.888,self.line-low-.067,.133,PA,.093,.035,3)
  # Dark radiator aperture, slotted brightwork. Forward control: put
  # lamps and cowl outboard and pivot the grille with the service lid.
  if self.short_nose:
   self.select('Bonnet')
   self.pivots['Bonnet']=V(.0,self.line+.004,self.N)
   self.mechanical=[(V(0.,self.line-.268,front-.112),.682),
     (V(.0,self.line-.289,front-.244),.617),
     (V(.409,self.line-.212,front-.139),.489),
     (V(-.298,self.line-.155,front-.146),.463),
     (V(-.445,self.line-.238,front-.113),.487)]
  width=w*(1.091 if self.key not in ['mir','linen','riva'] else .777)
  height=.274 if self.short else .299 if not self.truck else .388
  if self.short_nose:
   # Vertical service cassette depth fits behind the nose. Metal at its
   # back separates the engine from the footwell.
   self.select("Hull")
   self.mechanical=[(p+Z*.304,f) for p,f in self.mechanical]
   self.select("Bonnet")
   height=self.line-low-.034
   middle=low+height*.5+.019
   self.panel(V(.0,middle,front-.055),X,Y,width+.11,height+.007,.039,PA,.019)
  p=V(0.,middle,front-.064)
  self.panel(p,X,Y,width+.027,height,.05,self.chrome,.031,.006,2)
  self.panel(p-Z*.018,X,Y,width,height-.021,.036,VENT,.019,.005)
  vertical=self.armor or self.key=='mir' or self.truck
  n=(12 if self.armor else 23) if vertical else 7
  for j in range(n):
   t=(j+.5)/n-.5
   if vertical:self.panel(p+X*(width-.016)*t-Z*.033,X,Y,.017 if self.armor else .011,height-.037,.024,PA if self.armor else self.chrome,.004)
   else:self.panel(p+Y*(height-.027)*t-Z*.042,X,Y,width-.013,.011,.011,self.chrome,.004)
  self.panel(p-Z*.056,X,Y,.094,.071,.021,TRIM,.015)
  self.band(p-Z*.068,X,-Y,.074,.051,.011,.006,AL)
  self.panel(p-Z*.071,X,Y,.044,.008,.008,AL,.002)
  self.select("Hull")
  base_y=self.bottom+(.113 if not self.plain else .096)
  for s in [-1.,1.]:
   self.lights(V((.704 if not self.short else .652)*w*s,self.line-.176,front-.051),s)
   self.panel(V(s*(self.W-.016),self.line-.178,front+.245),Z,Y,.109,.035,.012,AMB,.008)
  for end in [-1.,1.]:
   depth=L-.033
   y=base_y
   if self.truck and end==1:y=.633
   p=V(0.,y,end*depth)
   self.panel(p,X,Y,2*w+.018,capsule,.168,TRIM if self.key!='mir' else OLD,.048,.016,3)
   self.panel(p+Z*end*.079+Y*.018,X,Y,2*w-.062,.035,.022,OLD if self.key=='riva' else RUB,.011)
   if end<0. and self.short:
    self.panel(p+.167*Y-.032*Z,X,Y,.782,.098,.041,WELL,.032)
    for j in range(4):self.panel(p+Y*(.134+j*.021)-Z*.057,X,Y,.722,.007,.009,TRIM,.003)
    for s in [-1.,1.]:
     fog=p+X*s*w*.659-Z*.082
     self.panel(fog,X,Y,.239,.093,.038,RUB,.023)
     self.panel(fog-Z*.023,X,Y,.139,.057,.018,LAMP,.013)
   if end<0. or self.truck:self.registration(p+Z*end*.098,end)
   for s in [-1.,1.]:
    self.panel(p+X*s*(w-.024)-Z*end*.124,Z,Y,.384,capsule-.016,.093,TRIM,.028,.005)
    if (self.off or self.truck) and end<0:
     self.pipe([p+s*.546*X-Z*.078,p+s*.546*X-Z*.201,p+s*.473*X-Z*.201,p+s*.473*X-Z*.076],.014,(27,'804333'),7)
    if end>0.:
     q=V(w*s*.831,self.line-.139 if not self.truck else .818,self.end+.036 if not self.truck else depth-.067)
     if self.key in ['linen','dispatch','tram','ridge']:
      self.panel(q-Y*.117,X,Y,.168,.389,.091,TRIM,.028)
      for j,col in enumerate([AMB,RED,RED,LENS]):
       self.panel(q+V(0.,.009-j*.083,.047),X,Y,.139,.077,.019,col,.013)
      continue
     if self.key=='mir':
      for j in range(2):
       v=q+X*s*(.063-j*.134)
       self.pin(v,Z,.068,.097,OLD,12,.011)
       self.pin(v+Z*.051,Z,.059,.021,RED if not j else AMB,14,.008)
      continue
     self.panel(q,X,Y,w*.28,.186,.097,RUB,.024)
     for j,(c,ww) in enumerate([(AMB,.32),(RED,.49),(LENS,.19)]):
      self.panel(q+V(s*(.34 if not j else -.069 if j==1 else -.412)*w*.25,.0,.044),
                 X,Y,w*.25*ww-.003,.146,.027,c,.009)
     if not self.truck:
      self.panel(V(w*s*.854,y+.014,L+.057),X,Y,.119,.026,.011,RED,.007)
  if self.off:
   for x in [-.486,.486]:
    p=V(x,self.bottom+.269,-L-.036)
    self.pipe([p-Y*.148,p+.069*Y,p+.364*Y,p+.431*Y-X*.066*np.sign(x)],.024,TRIM,8)
   self.pipe([V(x,self.bottom+.701,-L-.036) for x in [-.43,.43]],.022,TRIM,8)
   for s in [-1.,1.]:self.pin(V(s*.239,self.bottom+.605,-L-.054),Z,.076,.068,LAMP,12)
   if self.armor:
    self.pipe([V(.797,1.08,-1.234),V(1.071,1.302,-1.151),V(1.031,1.371,-1.053),V(1.011,1.963,-.772)],.043,TRIM,9)
    self.pin(V(1.011,1.98,-.792),Y,.082,.082,RUB,12)
  if self.bus:
   self.panel(V(0.,self.H-.185,self.A-.109),X,Y,1.662,.196,.073,TRIM,.036)
   self.panel(V(0.,self.H-.185,self.A-.15),X,Y,1.587,.145,.017,VENT,.022)
   # Route 42, geometric amber service lamps.
   for j,mask in enumerate([0x66,0x5b]):
    for i,(x,y,w1,h1) in enumerate([(0,1,1,0),(1,.5,0,1),(1,-.5,0,1),(0,-1,1,0),(-1,-.5,0,1),(-1,.5,0,1),(0,0,1,0)]):
     if mask&(1<<i):self.box(V((j-.5)*.109+x*.035,self.H-.185+y*.054,self.A-.164),(.008+.054*w1,.008+.033*h1,.009),AMB)

 def cockpit(self):
  # Reuse the workshop instruments, upholstered front buckets and control
  # pivots; locate them relative to this floor pan, never via global scale.
  delta=V(.0,self.lift,self.dz)
  self.locals.append((np.eye(3),delta))
  h0,a0=self.H,self.A
  self.H=h0-self.lift;self.A=a0-self.dz
  self.cabin()
  self.H=h0;self.A=a0
  for node in ['Tacho','Speed','Steering']:self.pivots[node]+=delta
  self.locals.pop()
  self.select('Saloon')
  y=self.lift+.271
  z_front=self.dz-1.
  z_end=self.end-.063 if not self.truck else self.end
  self.panel(V(0.,y,(z_end+z_front)*.5),X,-Z,self.W*1.86,z_end-z_front,.066,FLOOR,.017)
  if self.nrows==1:
   # Load deck, passenger benches and tool lockers rise behind the front seats.
   start=self.dz+.369
   deck=max(.02,z_end-start-.171)
   if deck>.33:
    self.panel(V(.0,y+.054,start+deck*.5),X,-Z,self.W*1.631,deck,.116,TRIM,.033)
    if self.bus:
     for j in range(7):
      for s in [-1.,1.]:
       p=V(.688*s,y+.405,start+.311+j*.789)
       self.panel(p,X,Z,.831,.438,.11,(6,'634938'),.053,.013)
       self.panel(p+Z*.211+Y*.286,X,Y,.827,.591,.096,(6,'654733'),.047,.014)
       self.pin(p-Y*.176,Y,.04,.33,TRIM,7)
       self.pipe([p+Z*.224+Y*.47-X*.308,p+Z*.23+Y*.627-X*.301,p+Z*.23+Y*.627+X*.301,p+Z*.224+Y*.47+X*.308],.014,OLD,6)
       if j%2==0:self.pin(p-X*.405*s+Y*.59,Y,.021,1.72,OLD,8)
    else:
     for s in [-1.,1.]:
      self.panel(V(s*(self.W-.177),y+.197,self.b),Z,Y,1.02,.381,.244,TRIM,.065,.009)
     for j in range(8):self.box(V((j-3.5)*.148,y+.129,start+deck*.5),(.014,.021,deck),TRIM)
  self.select("Hull")
  h=self.r*.91
  for s in [-1.,1.]:
   self.panel(V(s*self.W*.488,h,(self.a+self.axles[-1])*.5),Z,Y,self.axles[-1]-self.a+.696,.131 if self.truck else .079,.092,WELL,.017)
  for z in self.axles:
   self.pin(V(0.,self.r,z),X,.054,self.wheelx*1.956,WELL,9)
   self.pin(V(0.,self.r,z),X,self.r*.283,.267,TRIM,10,.014)
  self.pipe([V(.327,h,self.a),V(.506,h-.031,self.b-.593),V(.456,h-.034,self.b+.292),V(.472,h,self.L+.137)],.026 if not self.truck else .044,OLD,7)
  self.pin(V(.458,h,self.L-.248),Z,.061,.548,TRIM,8)
  if self.truck or self.van:
   for s in [-1.,1.]:
    self.panel(V(s*(self.W-.217),h+.15,self.dz+.309),Z,Y,.425,.26,.371,TRIM,.041)
    if self.van:self.panel(V(s*(self.W-.114),self.lift+.003,self.dz+.118),Z,X,.434,.245,.055,TRIM,.02)
  return self

 def make(self):
  self.flanks()
  self.canopy()
  self.deck()
  self.bumpers()
  self.cockpit()
  self.wheel()
  self.details()
  if self.truck:self.loadbed()
  self.sculpt()
  assert all(n in self.objs for n in ['Hull','Wheel','Caliper','Leaf0','Leaf1','Hatch','Bonnet','Saloon','Steering','Tacho','Speed'])
  self.serialize("press_"+self.key,'art')
  return self.layout()

 def layout(self):
  # Hinges, sensors and seat anchors consumed directly in metre space.
  return dict(profile=[self.wheelx,self.r,self.a,self.b,-self.lift,COLORS[self.family]],
    size=V(self.W*2.,self.H-self.bottom,self.L*2),lift=self.lift,dz=self.dz,
    height=self.H,doors=[list(row[1:]) for row in sorted(self.door_marks)],
    bays=[list(row) for row in self.mechanical],axles=self.axles,
    hood=self.pivots['Bonnet'],rear=self.pivots['Hatch'],
    front=V(0.,self.line-.166 if self.short_nose else self.line,-self.L+.063),
    back=V(.0,.981 if self.truck else self.line-.106,self.L-.045),
    lights=V(.688*self.W,self.line-.18,-self.L-.132),
    fuel=self.filler,category='lorry' if self.truck else 'bus' if self.bus else 'van' if self.van else '4wd' if self.off else 'car')

 def details(self):
  self.select('Hull')
  w=self.W;l=self.L
  # Work vehicles carry reinforced ten-stud steel centres and an outer
  # annulus of blocks on the tread, not alloy sports-car wheels.
  if self.long or self.off:
   self.select('Wheel')
   r=self.r
   p=X*self.ty*.478
   rim=[.194,.185,.223,.214,.198][self.i]
   self.profile(p,X,[(-.018,r*.584),(.004,r*.56),(.006,r*.52),(-.002,r*.478)],OLD,22,False)
   self.pin(p,X,r*.461,.023,TRIM if self.armor else (5,'807f73'),22,.008)
   self.profile(p,X,[(.012,r*.29),(.031,r*.267),(.034,r*.253),(.047,r*.239)],PA if self.off else OLD,16,True)
   for t in thin(11,.0,tau)[:-1]:
    d=Y*cos(t)+Z*sin(t)
    self.pin(p+d*r*.209+X*.046,X,.015,.019,TRIM,6)
    self.pin(p+d*r*.387+X*.011,X,(.024,.019),.004,RUB,9)
   self.pin(p+X*.052,X,.064,.054,(5,'4a4a41'),12,.011)
   self.pin(p+X*.079,X,.042,.011,TRIM,9)
   if not self.van and not self.bus:
    for j in range(26):
     t=j*tau/26.
     for s in [-1.,1.]:
      k=t+s*.041
      tilt=rot(X,k)@rot(Y,.28*s)
      self.box(V(s*self.ty*.298,(r-.009)*cos(k),(r-.009)*sin(k)),(.383*self.ty,.021,.136*r),RUB,tilt)
  self.select('Hull')
  # Stamped filler flap is the interaction target. Below it hangs the
  # mud flap. The front badge is an original two-bar compass.
  z=min(self.b+.361,self.end-.133)
  if self.truck:self.filler=V(-1.112,.813,self.end+.836)
  else:
   q=self.skin(-1.,z,self.crest(z)-.143,.006)
   self.filler=q
   self.panel(q,Z,Y,.14,.118,.014,TRIM,.019,.003,2)
   self.panel(q-X*.006,Z,Y,.133,.11,.019,PA,.018,.002,2)
   self.pin(q-X*.017+Z*.039,X,.011,.009,OLD,7)
  if self.off:
   self.select('Hatch')
   s=.394 if self.armor else .319
   p=V(-.303,self.line-.034,self.end+.178)
   # Rear carrier is seated on two steel braces. Offset to keep the
   # lift lever accessible. The spare moves with the hatch.
   for side in [-1.,1.]:
    self.pipe([p+X*side*.224-Y*.153-Z*.177,p+X*side*.151-Z*.085,p],.026,TRIM,7)
   self.profile(p,Z,[(-.121,s*.75),(-.097,s*.927),(-.064,s),(.064,s),(.089,s*.958),(.099,s*.78),(.096,s*.564)],RUB,28,False)
   self.pin(p,Z,s*.562,.163,TRIM,24,.017)
   self.pin(p+.082*Z,Z,s*.452,.037,PA,24,.014)
   for k in range(7):
    self.pin(p+.108*Z+(X*cos(k*tau/7)+Y*sin(k*tau/7))*s*.354,Z,.034,.01,RUB,9)
   self.pin(p+Z*.111,Z,.074,.034,WELL,12)
   for t in thin(29,.0,tau)[:-1]:
    self.box(p+(Y*cos(t)-X*sin(t))*(s-.001),(.034,.026,.142),RUB,rot(Z,t))
   self.panel(V(.404,self.line-.099,self.end+.048),X,Y,.149,.051,.061,TRIM,.011)
  self.select('Hull')
  if self.truck:
   # Auxiliary diesel tank, air cleaner, ladder and high exhaust.
   q=V(-.974,1.19,self.end+.203)
   self.pipe([q+V(.12,-.677,.31),q+V(.06,-.473,.0),q+Y*1.74,q+Y*1.806+Z*.111],.044,WELL,12)
   self.pin(q+Y*.476,Y,.086,.927,OLD,12,.023)
   for k in range(8):self.pin(q+Y*(.152+.096*k),Y,.089,.016,TRIM,10)
   for s in [-1.,1.]:
    step_z=self.dz+(1.16 if self.key=='forge' else .02)
    for j in range(2):
     p=V(s*(w+.024),.473+j*.212,step_z)
     self.panel(p,Z,X,.431,.174,.045,TRIM,.016)
     self.panel(p+Y*.023,Z,X,.426,.163,.01,OLD,.011)
    self.pipe([V(s*w,.465,step_z+.227),V(s*w,.574,step_z+.241),V(s*w,.912,step_z+.241)],.021,TRIM,7)
   for j in range(5):
    p=V((j-2)*.428,self.H-.061,self.A-.016)
    self.panel(p,X,Y,.104,.051,.048,TRIM,.013)
    self.panel(p-Z*.027,X,Y,.087,.031,.019,AMB,.01)
  if self.long or self.armor:
   self.select("Saloon")
   # Separate heater controls and load placard on the passenger side.
   p=V(.331,.815+self.lift,-.604+self.dz)
   self.panel(p,X,Y,.381,.191,.049,TRIM,.016)
   self.panel(p+Z*.025,X,Y,.329,.157,.017,(3,'8b826b'),.009)
   for j in range(7):
    self.box(p+Z*.036+Y*(j-3)*.017,(.254 if j!=6 else .131,.004,.004),(3,'3f423f'))
   self.panel(V(-.66,.688+self.lift,self.dz-.65),X,Y,.138,.148,.116,TRIM,.023)
   for j in range(3):
    self.pin(V(-.66,.661+self.lift+j*.041,self.dz-.58),Z,.016,.069,OLD,8)
  self.select('Hull')

 def sculpt(self):
  # A rolling die bends the lower front apron, narrows the corners and
  # rounds the shoulder across panels in global metres before batching.
  # Artwork, glass and service pivots must stay in the same coordinates.
  A=.138 if self.key=='linen' else .107 if self.key=='riva' else .061 if self.key=='mir' else .089 if self.armor else .034
  k=.0 if self.short_nose else 1.
  for name,layers in self.objs.items():
   if name in ['Wheel','Caliper','Steering','Speed','Tacho','Saloon']:continue
   for p,n,uv,c,indices in layers:
    x,y,z=p.T
    xp=np.abs(x)/self.W
    q=np.clip((-z+self.N)/(self.L+self.N+.01),0.,1.)
    front=np.clip((q-.46)/.54,0.,1.)
    hood=np.clip((y-self.bottom)/(self.line-self.bottom),0.,1.)
    # Continuous crown and taper at the nose; lamps sit inside the return.
    if self.short or self.off:
     x*=1.-.042*front**3
     y-=A*front**1.67*hood*.89
     z+=front**3*((.094+.051*self.short)*xp**3+.034*np.maximum(.0,.48-hood))
     z+=k*front**2*(.094 if self.key in ['riva','linen'] else .056)*np.maximum(.0,1.-hood)
     y+=np.clip((z-.885)/(self.L-.885),.0,1.)*.041*hood if self.key=='riva' else 0.
    if self.family=='wagon6':
     # Armoured work wing returns below the pressed hood.
     q=np.clip((-z+self.N)/(self.L+self.N+.01),0.,1.)
     y-=.09*q*q*hood
     x*=1.-.087*q*hood
    if name=='Hull' and self.bus:
     z+=np.maximum(.0,(-z-self.L+.27)/.27)*xp**3*.061
  # Alterations are confined to the exterior. Engine clearances are
  # verified against the bonnet at max deployment and at rest.
 def loadbed(self):
  l=self.L;w=self.W-.06
  start=self.end+.162;end=l-.115
  deck=1.335 if self.key!='forge' else 1.373
  center=V(0.,deck,(start+end)*.5);depth=end-start
  self.select('Hull')
  style=BEDS.get(self.key,'tipper')
  for s in [-1.,1.]:
   self.panel(center+V(.48*s,-.587,.0),Z,Y,depth+.251,.193,.115,WELL,.018)
   for z in self.rear_axles:
    self.panel(V(s*.723,.456,z),Z,Y,1.157,.087,.085,TRIM,.014)
    self.panel(V(s*.744,.444,z),Z,Y,.698,.079,.092,OLD,.018)
    self.pin(V(s*.649,.754,z-.149),Y,.05,.437,TRIM,7)
    self.panel(V(s*self.wheelx,1.185,z),Z,X,1.252,.421,.07,TRIM,.017)
   self.panel(V(s*self.wheelx,.679,self.axles[-1]+.62),X,Y,.418,.749,.032,RUB,.013)
   self.panel(V(s*.839,.707,start+.708),Z,Y,1.163,.556,.476,TRIM,.081,.018,3)
   for a in [-.354,.354]:self.panel(V(s*.839,.707,start+.708+a),X,Y,.491,.57,.067,OLD,.081,.013,2)
   self.pin(V(s*1.069,.811,start+.674),X,.079,.079,BASE,10,.013)
   self.pin(V(s*1.11,.811,start+.674),X,.059,.019,OLD,10)
  self.panel(V(.0,.886,end),X,Y,1.79,.231,.134,TRIM,.019)
  if style=='chassis':
   for z in thin(6,start,end):
    self.panel(V(0,.713,z),X,Y,1.176,.157,.093,TRIM,.017)
   self.pin(center-.491*Y,Y,.483,.089,TRIM,18)
   self.pin(center-.491*Y,Y,.192,.194,RUB,16)
   self.panel(V(0.,1.016,end-.134),X,Y,.86,.246,.379,TRIM,.031)
   self.select('Hatch',V(.0,1.163,end))
   self.panel(V(0.,1.031,end+.041),X,Y,.878,.224,.058,PA,.014)
   self.panel(V(0.,1.049,end+.083),X,Y,.181,.039,.056,OLD,.009)
   return
  self.panel(center-Y*.072,X,-Z,w*2.,depth,.149,TRIM,.029)
  for j in range(10):
   self.panel(center+X*(j-4.5)*w*.198,X,Z,w*.195,depth-.02,.038,WOOD if style!='tipper' else VINYL,.009)
  h=.611 if style!='tipper' else 1.013
  self.panel(V(0.,deck+h*.5,start),X,Y,2*w,h,.091,PA,.021)
  for s in [-1.,1.]:
   outer=V(s*w,deck+h*.5,center[2])
   for j in range(4):
    self.panel(outer+Y*(j-1.5)*h*.249,Z,Y,depth,h*.247,.064,PA,.012)
   for z in thin(6,-depth*.5+.049,depth*.5-.049):
    self.panel(outer+Z*z+X*s*.061,Z,Y,.075,h+.084,.073,PA,.013)
    for y in [-h*.346,h*.371]:
     self.pin(outer+Z*z+Y*y+X*s*.104,X,.018,.025,OLD,6)
   for z in [-depth*.416,0.,depth*.416]:
    self.panel(outer+Z*z-Y*(h*.5+.082)+X*s*.056,Z,Y,.111,.057,.019,AMB,.012)
  if style=='canvas':
   cloth=(7,'68654e')
   arches=[]
   for z in thin(17,start-.027,end+.043):
    k=.067*sin(pi*4*(z-start)/depth)**2
    arches.append([V(x*w,deck+y-k,z) for x,y in [(-1.053,.557),(-1.047,.956),(-1.,1.486),(-.976,1.768),(-.86,1.874),(-.52,1.947),(0.,1.978),(.52,1.947),(.86,1.874),(.976,1.768),(1.,1.486),(1.047,.956),(1.053,.557)]])
   self.grid(arches,cloth,Y)
   for path0 in arches[::4]:self.pipe(path0,.021,(7,'4b4b3d'),6)
   self.poly(arches[0],cloth,-Z)
   self.poly(arches[-1],cloth,Z)
   for s in [-1.,1.]:
    self.pipe([V(s*w*1.064,deck+(.33 if j%2 else .694),z) for j,z in enumerate(thin(23,start,end))],.011,FAB,5)
    self.pipe([V(.796*s,deck+.678,end+.061),V(.796*s,deck+1.774,end+.061),V(.0,deck+1.78,end+.061)],.019,FAB,6)
   self.pin(V(.0,deck+1.729,end+.047),X,.094,1.712,FAB,14)
  if style=='signals':
   self.panel(center+Y*1.166,X,Y,2.01,1.517,depth-.168,PA,.201,.033,4)
   for s in [-1.,1.]:
    for z in [-1.256,.0,1.256]:
     p=center+V(s*1.012,1.238,z)
     self.panel(p,Z,Y,.714,.496,.041,TRIM,.059,.008,2)
     self.panel(p+X*s*.023,Z,Y,.658,.438,.039,(13,'435661'),.044,.009,2)
     for i in range(3):self.panel(p+X*s*.054+Y*(i-1)*.116,Z,Y,.695,.014,.034,OLD,.006)
   self.pin(center+Y*1.986,Y,.437,.159,TRIM,16)
   self.pin(center+X*.672+Y*2.441,Y,.012,1.198,TRIM,8)
  self.select('Hatch',V(0.,deck,end))
  for j in range(4):self.panel(V(.0,deck+(.5+j)*h*.248,end),X,Y,2*w,h*.244,.067,PA,.013)
  for x in [-w+.09,0.,w-.09]:
   self.panel(V(x,deck+h*.5,end+.051),X,Y,.083,h+.071,.062,TRIM,.009)
   self.pin(V(x,deck,end+.053),X,.036,.177,OLD,7)

def gd(v):
 if isinstance(v,np.ndarray):return 'Vector3('+','.join(gd(f) for f in v)+')'
 if isinstance(v,(tuple,list)):return '['+','.join(gd(f) for f in v)+']'
 if isinstance(v,dict):return '{'+','.join(gd(k)+':'+gd(f) for k,f in v.items())+'}'
 if isinstance(v,(float,np.floating)):return str(round(float(v),5))
 return json.dumps(v)

def emit(records):
 trg=Path('convoy_shapes.gd')
 existing={}
 if trg.exists():
  for line in trg.read_text(encoding='utf8').splitlines():
   if line.startswith('\t"'):existing[line.split('"')[1]]=line
 for k,layout in records.items():existing[k]='\t'+gd(k)+':'+gd(layout)+','
 text='extends RefCounted\n# Metres. Generated by pipeline/caravan.py with the mesh pivots and service points.\nconst MODELS={\n'
 text+='\n'.join(existing[k] for k in sorted(existing))+'\n}\n'
 trg.write_bytes(text.encode('utf8'))

if __name__=="__main__":
 keys=sys.argv[1:] or [k for k in D if k!='wagon6']+list(BEDS)
 emit({k:Caravan(k).make() for k in keys})
