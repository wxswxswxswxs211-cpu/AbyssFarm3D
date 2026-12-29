"""Restoration of the North Coast cars. Local axes match park_skin and road_ride in metres."""
from smith import *
import ast
PA=(1,'faf9f6');RUB=(2,'27282b');TRIM=(3,'383b3e');OLD=(4,'adafa9');AL=(5,'d4d6d2');LEATHER=(6,'333536');FAB=(7,'53575a')
LAMP=(8,'e2e2d4');RED=(9,'b6392c');AMB=(10,'d18230');VENT=(11,'212326');GLASS=(12,'8eaaaa');GLINT=(13,'93a6ae')
FLOOR=(14,'2f3032');LENS=(15,'ced8d6');SIGN=(16,'d1d4c9');RUST=(17,'674d3c');BULB=(18,'f6e2bf');LED=(19,'c64e35')
THREAD=(20,'c1aea0');DIAL=(21,'25272a');WELL=(22,'25282a');PLATE=(23,'c9c8b0');TREAD=(24,'313133');JAMB=(25,'989590')
SIDEWALL=(26,'393737');BRAKE=(27,'8e2720');WOOD=(28,'764735');MIRROR=(29,'96abb2')
PALE=(3,'a6a39b');BLACK=(3,'17191b');VINYL=(3,'494b4b');BASE=(2,'191a1c')
NAMES=['car','quay_renault','quay_bmw','quay_porsche','quay_estate']
def read_dict(f,k):
 s=Path(f+'.gd').read_text(encoding='utf8').split('const '+k+'=')[1]
 return ast.literal_eval(s[:s.index('}')+1])
CUTS=read_dict('coach_skin','CUTS')
SIDES=read_dict('park_skin','PROFILE')
SIDES['quay_estate']=[1.526,[.755,.966,.966,2.173,.69,.0,.886],[.776,1.975,1.462,2.239,.516,0.,.561]]
CUTS['quay_estate']=[[.891,-.951,.11,.328,.923,1.42,.84,0.,0.,.56],[.891,.144,1.117,.328,.923,1.42,.0,.47,.29,.55]]
# Model-specific changes respect package axles, attachment pivots and rake.
# Length, wheel centres, tyre radius/section, width at shoulder, gutter,
# A/D-pillar roof landings, seat lowering and aft body profile.
SPECS=[
 (2.218,-1.309,1.141,.316,.209,1.005,.807,-.443,1.704,.013,.963),
 (2.219,-1.456,1.191,.321,.196,.897,.698,-.402,.843,.024,.935),
 (2.248,-1.458,1.171,.322,.24,.906,.675,-.372,.799,.122,.837),
 (2.102,-1.181,1.117,.311,.225,.829,.636,-.307,.449,.146,.803),
 (2.278,-1.39,1.39,.33,.218,.893,.712,-.376,1.863,.0,.922)]
def thin(n,a,b):return [float(t) for t in np.linspace(a,b,n)]
def split_sorted(arr,tol=.00005):
 values=[]
 for a in sorted(arr):
  if not values or a-values[-1]>tol:values.append(a)
 return values
class Coach(Craft):
 def __init__(self,i):
  super().__init__()
  self.i=i;self.key=NAMES[i];self.estate=(i==0 or i==4);self.p911=i==3;self.coupe=i==2
  self.L,self.a,self.b,self.r,self.ty,self.W,self.Wt,self.A,self.D,self.drop,self.B=SPECS[i]
  self.height,self.hood,self.tail=SIDES[self.key]
  self.H=self.height-.029
  self.rows=CUTS[self.key]
  self.N=-self.hood[1];self.T=self.tail[1]
  self.wheelx=self.W-.5*self.ty-.033
  self.J=self.L-.092
  if self.estate:self.J=self.tail[3]
  self.trim=[(6,'423e38'),(6,'534941'),(6,'303539'),(6,'463b31'),(6,'3d4849')][i]
  self.inset=[(7,'766e5e'),(7,'92816d'),(7,'50555c'),(6,'856349'),(7,'65706c')][i]
  self.pipework=[(6,'52483a'),(6,'918072'),(6,'694340'),(6,'976c54'),(6,'576871')][i]
 def door_name(self,side,i):
  return 'Leaf'+str(2*i+(1 if side>0 else 0))
 def width(self,z):
  val=self.W
  if self.p911:val+=.026*exp(-((z-self.b)/.64)**2)-.031*exp(-((z+.22)/.781)**2)
  elif self.coupe:val+=.016*exp(-((z-self.b)/.63)**2)-.012*exp(-((z+.32)/.91)**2)
  end=abs(z)/self.L
  return val-(.057 if self.p911 else .028)*smooth(.70,1.,end)-(.096 if self.p911 else .057)*smooth(.912,1.,end)
 def lip(self,z):
  q=min(abs(z-self.a),abs(z-self.b))
  R=self.r+.064
  arch=self.r+sqrt(max(0.,R*R-q*q)) if q<R else .167
  base=.21 if self.i!=0 else .241
  if self.coupe or self.p911:base=.176
  return max(base,arch)
 def hoodY(self,z):
  rim=self.hood if z<0. else self.tail
  t=clamp((abs(z)-rim[1])/(rim[3]-rim[1]))
  h=mix(rim[2],rim[6],t)
  if self.p911 or self.coupe:h+=sin(pi*t)*(.023 if z<0 else .041)
  elif not self.estate:h+=sin(pi*t)*.016
  else:h+=sin(pi*t)*.009
  return h
 def waist(self,z):
  rz=abs(z)
  if z<self.N:
   f=smooth(self.N,self.N-.468,z)
   if self.p911:return mix(self.B,.792,f)-.135*smooth(-1.47,-self.L,z)
   return max(.716 if self.coupe else .811,self.hoodY(z)-.031)+.015*exp(-((z-self.a)/.38)**2)
  if z>self.T and not self.estate:
   return max(.713 if self.p911 else .847,self.hoodY(z)-.035)
  if self.estate:return mix(self.hood[2]-.097,self.B-.029,smooth(self.N,.749,z))
  u=clamp((z-self.N)/(self.T-self.N))
  return mix(self.hood[2]-.044,self.tail[2]-.037,u)-.021*sin(pi*u)
 def belt(self,z):
  z=min(self.T,max(self.N,z))
  return self.B+.024*smooth(.29,self.T,z)+(.012 if self.p911 else .006)*z
 def topSide(self,z):
  h=self.waist(z)
  if self.estate and z>=self.T:h=self.belt(z)-.018
  if self.N-.465<z<self.T+.241:
   return mix(h,self.belt(z),smooth(self.N-.465,self.N,z)*smooth(self.T+.24,self.T,z))
  return h
 def edge(self,z):
  return max(self.lip(z)+.04,self.topSide(z))
 def side(self,s,z,h,offset=0.):
  low=.225 if self.i in (0,1,4) else .156
  t=clamp((h-low)/(self.edge(z)-low))
  v=self.width(z)-.045*(1.-t)**2-.018*t**8+.009*sin(t*pi)
  if self.i in (2,3):v-=.028*(1.-t)**2
  return V(s*(v+offset),h,z)
 def topW(self,z):
  t=clamp((z-self.A)/(self.D-self.A))
  return self.Wt+(.016 if not self.p911 else .027)*sin(pi*t)-(.037 if self.p911 else .015)*t
 def roofY(self,z):
  t=clamp((z-self.A)/(self.D-self.A))
  return self.H+(.025 if self.coupe or self.p911 else .012)*sin(pi*t)-(.03 if self.p911 else .009)*t
 def head(self,s,z,t,offset=0.):
  z0=min(self.D,max(self.A,z))
  y=mix(self.belt(z),self.roofY(z0),t)
  w=mix(abs(self.side(s,z,self.belt(z))[0])-.018,self.topW(z0),t)+.016*sin(t*pi)
  return V(s*(w+offset),y,z)
 def seams(self):
  return [x for row in self.rows for x in row[1:3]]
 def sideProfile(self):
  R=self.r+.064
  a=[-self.L+.054,-self.hood[3],self.N,self.T,self.L-.06,self.A,self.D,*self.seams()]
  if self.tail[3]<self.L:a.append(self.tail[3])
  for z in [self.a,self.b]:
   a.extend([z-R-.052,z-R-.004,z+R+.004,z+R+.052])
   a.extend(z+R*cos(t) for t in np.linspace(0.,pi,17))
  a.extend(np.linspace(-self.L+.117,self.L-.12,20))
  return split_sorted(a)
 def edge_strip(self,pts,r,col,n=5,up=None):
  z=[pts[0]]
  for p in pts[1:]:
   if np.linalg.norm(p-z[-1])>.001:z.append(p)
  if len(z)>1:self.pipe(z,r,col,n,up=up,caps=False)

 def sills(self):
  R=self.r+.064
  long=self.sideProfile()
  for s in [-1,1]:
   self.select("Hull")
   for mid in (self.a,self.b):
    curve=[(mid-R,.224)]+[(mid-R*cos(t),self.r+R*sin(t)) for t in np.linspace(0,pi,17)]+[(mid+R,.224)]
    def corner(z,y,o=0.):return self.side(s,z,y,o)
    rim=[corner(z,y,.002) for z,y in curve]
    inner=[p-X*s*(self.ty+.117) for p in rim]
    # Wheelhouse inside, real cut line on all adjacent sections.
    self.grid([rim,inner],WELL)
    self.poly(inner,WELL,X*s)
    for j in range(len(curve)-1):
     a,b=curve[j:j+2]
     z=(a[0]+b[0])*.5
     leaf=self.panel_id(s,z)
     self.select(leaf)
     v=[]
     for off,height in [(0.,-.007),(.012,.006),(.034,-.001)]:
      v.append([corner(z+(z-mid)/R*off,y+max(0.,(y-self.r)/R)*off,height) for z,y in (a,b)])
     self.grid(v,PA if self.i in (2,3) else TRIM,X*s)
     self.grid([v[0],[q-X*s*.03 for q in v[0]]],RUB)
    self.select("Hull")
   # Low sills and shadowed door jambs.
   for start,end in [(-self.L+.064,self.a-R),(self.a+R,self.b-R),(self.b+R,self.L-.061)]:
    if start>=end:continue
    cuts=split_sorted([start,end]+[z for z in long if start<z<end])
    for u,v in zip(cuts,cuts[1:]):
     ya,yb=self.lip(u+.00001),self.lip(v-.00001)
     lo=.177 if self.i in (2,3) else .238
     self.grid([[self.side(s,z,lo,k) for z in (u,v)] for k in [-.14,.006]],BASE)
     self.grid([[self.side(s,z,h,o) for z in (u,v)] for h,o in [(lo,-.018),(lo+.03,.01),(lo+.065,.0)]],PA if self.coupe or self.p911 else TRIM,X*s)
   for j in range(len(long)-1):
    u,v=long[j:j+2]
    z=.5*(u+v)
    who=self.panel_id(s,z)
    self.select(who)
    def line(t):
     points=[]
     for edge in [u,v]:
      lower=self.lip(edge)
      top=self.edge(edge)
      if who!="Hull":lower=max(self.rows[int(who[-1])//2][3],lower)
      points.append(self.side(s,edge,mix(lower,top,t)))
     return points
    bottom=line(0.)
    # Match a fixed-section highlight across the wheel opening.
    lows=[p[1] for p in bottom]
    data=[[self.side(s,w,max(lo,min(self.edge(w),h))) for w,lo,h in zip([u,v],lows,hs)] for hs in [[.24,.24],[.34,.34],[.52,.52],[.674,.674],[self.edge(u)-.057,self.edge(v)-.057],[self.edge(u),self.edge(v)]]]
    for k in range(1,len(data)):
     for i in range(2):
      if data[k][i][1]<data[k-1][i][1]:data[k][i]=data[k-1][i]
    self.grid(data,PA,X*s,mod=np.repeat([.54,.75,.849,.951,.985,1.],2))
    if who!="Hull":
     # Pressed door return and lower seam.
     self.grid([bottom,[p-X*s*.059 for p in bottom]],JAMB,-Y)
     self.select("Hull")
     self.grid([[self.side(s,w,mix(self.lip(w),lo,t),-.007) for w,lo in zip([u,v],lows)] for t in [0.,1.]],PA,X*s,mod=[.48,.48,.655,.655])
     self.select(who)
    if min(lows)<.604 and max(lows)<.619 and not self.p911:
     h=.622 if self.i==0 else .574 if self.coupe else .604
     if max(lows)<h-.024:
      self.grid([[self.side(s,z,h+step,out) for z in (u,v)] for step,out in [(-.027,0.),(-.022,.008),(.014,.008),(.019,0.)]],RUB if not self.coupe else TRIM,X*s)
      self.grid([[self.side(s,z,h+step,.011) for z in (u,v)] for step in [.007,.013]],OLD if self.i in (0,1) else VINYL,X*s)
    # Keyline below the windows.
    band=[self.side(s,w,self.edge(w)-.049,.0016) for w in [u,v]]
    self.grid([band,[p+Y*.006 for p in band]],tone(PA,.713),X*s)
    if who!="Hull":
     self.grid([line(.985),[q-X*s*.064 for q in line(.985)]],TRIM,Y)
   self.select("Hull")
   for i,row in enumerate(self.rows):
    low=row[3]
    cols=thin(6,row[1],row[2])
    for z in row[1:3]:
     seam=[self.side(s,z,h,.002) for h in thin(7,max(low,self.lip(z)),self.edge(z))]
     self.pipe(seam,.0049,BASE,5,up=X)
     self.grid([seam,[p-X*s*.095 for p in seam]],JAMB)
    self.edge_strip([self.side(s,z,max(low,self.lip(z)),.001) for z in cols if self.lip(z)<=low+.015],.0048,RUB,5,X)
    self.select(self.door_name(s,i))
    for side,end in enumerate(row[1:3]):
     join=[self.side(s,end,h,-.005) for h in thin(5,max(low,self.lip(end)),self.edge(end))]
     self.grid([join,[p-X*s*.068 for p in join]],JAMB)
    self.handle(s,row)
    self.select("Hull")
   self.pin(self.side(s,min(self.b+.117,self.T-.071),self.edge(min(self.b+.117,self.T-.071))-.109,.004),X*s,.079,.009,tone(PA,.811),16) if s<0 else None
   if s<0:
    pos=self.side(s,min(self.b+.117,self.T-.071),self.edge(min(self.b+.117,self.T-.071))-.109,.011)
    self.pin(pos,X*s,.073,.008,PA,16)
   self.panel(V(s*(self.W-.073),.28,(self.b+self.a)/2),-s*Z,Y,self.b-self.a-.818,.1,.129,tone(PA,.68),.017,.007)
  self.select("Hull")
  self.box((0.,.235,.046),(self.W*1.265,.087,2*self.L-.257),WELL)
  self.box((0.,.238,-.06),(self.W*1.82,.067,self.b-self.a-.94),FLOOR)
 def panel_id(self,s,z):
  for idx,row in enumerate(self.rows):
   if row[1]<z<row[2]:return self.door_name(s,idx)
  return 'Hull'
 def handle(self,s,row):
  z=row[2]-.148;h=row[4]-.083
  p=self.side(s,z,h,.009)
  self.panel(p,-Z*s,Y,.186,.061,.017,TRIM,.018,.004)
  self.panel(p+X*s*.011,-Z*s,Y,.133,.041,.015,BLACK,.009,.002)
  if self.i==0 or self.i==1:self.pin(p+.117*Z,X*s,.012,.022,OLD,8)
  self.pipe([p+Z*k+X*s*d+Y*.009 for k,d in [(-.073,.008),(-.062,.036),(.054,.036),(.073,.013)]],.0125,OLD if self.i in (0,1) else PA,7,up=Y)
 def rim(self,p,s,idx):
  # Door moulding, a real seal, and a moving inner pull handle.
  row=self.rows[idx];z0,z1=row[1]+.044,row[2]-.045
  if idx:z1=min(z1,self.b-.353)
  w=z1-z0;x=-.082
  base=row[3]+.03;belt=self.belt((z0+z1)/2)-.043
  vol=self.side(s,(z0+z1)*.5,(base+belt)/2,x)
  self.panel(vol,Z*s,Y,w,belt-base,.046,self.trim,.047,.009)
  self.panel(vol+Y*.053-X*s*.028,Z*s,Y,w*.867,(belt-base)*.378,.021,self.inset,.044,.009)
  self.panel(vol-Y*.023-X*s*.059,Z*s,Y,w*.646,.063,.087,self.trim,.018,.005)
  self.panel(vol+Y*.099-Z*.157-X*s*.049,Z*s,Y,.132,.056,.027,BASE,.019,.003)
  self.pipe([vol+Y*.098-X*s*.066+Z*k for k in [-.199,-.124]],.011,OLD,7)
  self.pin(vol-X*s*.027-Z*(w*.352)-Y*.123,-X*s,.065,.018,VENT,12)

 def glasshouse(self):
  estate=self.estate
  for s in [-1,1]:
   self.select("Hull")
   # A longitudinal arch through both rain rails and the edge of the roof.
   p0=self.N;p1=self.A
   aft=self.D-.05
   back=2.073 if estate and self.i==0 else 2.194 if estate else self.T
   for i,row in enumerate(self.rows):
    pin=V(row[0]*s,row[4]-.165,row[1]) if self.i!=4 else V(.891*s,0.,-.951 if not i else .144)
    a,b=row[1:3]
    a1= a+.017 if i else max(a+.184,self.A+.044)
    b1= b-.032 if not i else min(b-.104,aft-.034)
    if self.p911:b1=min(.386,b-.034)
    if b1-a1<.25:b1=a1+.25
    self.select("Hull")
    self.span(s,p0,a,p1,a1,PA if not i else TRIM,0.)
    self.select(self.door_name(s,i),pin)
    self.rim(pin,s,i)
    self.window(s,a,b,a1,b1)
    p0=b;p1=b1
    if not i:self.mirror(s,a)
   self.select('Hull')
   if back-p0>.326 and self.D-p1>.214:
    self.span(s,p0,p0+.049,p1,p1+.045,TRIM)
    self.window(s,p0+.049,back-.08,p1+.045,self.D-.066,quarter=True)
    self.span(s,back-.08,back,self.D-.066,self.D,PA)
   else:self.span(s,p0,back,p1,self.D,PA)
   if estate:
    ridge=[self.head(s,mix(self.D,back,t),1.-t,-.006) for t in np.linspace(0.,1.,7)]
    self.edge_strip(ridge,.024,PA,8,Z)
   # Dark vertical pillars against the interior when the door is open.
   for k in range(len(self.rows)-1):
    z=self.rows[k][2]+.017
    seam=[self.head(s,z,t,-.041) for t in np.linspace(0,1,7)]
    self.pipe(seam,.031,BASE,8,up=Z)
   for sign,root,top in [(-1,self.N,self.A),(1,back,self.D)]:
    seam=[self.head(s,mix(root,top,t),t,-.014) for t in np.linspace(0,1,7)]
    self.pipe(seam,.034 if sign<0 else .049,PA,9,up=X)
    self.pipe([q-X*s*.032 for q in seam],.027,TRIM,7,up=X)
   eaves=[self.head(s,z,1.) for z in thin(12,self.A,self.D)]
   self.pipe(eaves,.024,PA,8,up=Y)
   self.pipe([v+X*s*.023-Y*.007 for v in eaves],.008,OLD if self.i in (0,1) else TRIM,6,up=Y)
   if estate:
    # Low-profile roof rails with two cast anchors.
    points=[V(s*(self.Wt-.098),self.roofY(z)+.038,z) for z in thin(6,self.A+.111,self.D-.094)]
    self.pipe(points,.014,TRIM,7)
    for k in (0,2,5):self.pin(points[k]-Y*.019,Y,.025,.053,TRIM,7)
  self.select('Hull')
  roof=[[V(self.topW(z)*u,self.roofY(z)+.029*(1.-u*u),z) for u in thin(11,-1.,1.)] for z in thin(11,self.A,self.D)]
  self.grid(roof,PA,Y)
  self.grid(np.array(roof)-Y*.029,tone(PALE,.83),-Y)
  for j in (0,-1):self.grid([roof[j],np.array(roof[j])-Y*.032],PA)
  # Glazing sits just below its continuous rubber extrusion.
  self.wind(-1,self.N,self.A)
  if not estate:self.wind(1,self.T,self.D)
  else:self.hatch()
 def span(self,s,a,b,c,d,color,delta=.0):
  if abs(b-a)+abs(d-c)<.004:return
  def build(off):return [[self.head(s,mix(a,c,t),t,off),self.head(s,mix(b,d,t),t,off)] for t in thin(6,0.,1.)]
  band=build(delta);inside=build(delta-.026)
  self.grid(band,color,X*s)
  self.grid(inside,TRIM,-X*s)
  for i in range(2):self.grid([[k[i] for k in strip] for strip in [band,inside]],TRIM)
 def window(self,s,a,b,c,d,quarter=False):
  def point(u,t,off=0.):
   return self.head(s,mix(mix(a,c,t),mix(b,d,t),u),t,off)
  x=thin(6,0.,1.)
  # Strong glass curve with a shallow crown and real inner and outer beads.
  self.grid([[point(u,t,-.002+.009*sin(t*pi)*sin(u*pi)) for u in x] for t in x],GLASS,X*s)
  trim=TRIM if (self.i in (2,3) or quarter) else PA
  for v in [0.,1.]:
   self.span(s,a+(b-a)*v,a+(b-a)*v+(.024 if not v else -.021),c+(d-c)*v,c+(d-c)*v+(.025 if not v else -.023),trim,.002)
   band=[point(.037 if not v else .963,t,.001) for t in x]
   self.pipe(band,.0105,BASE,6,up=X)
   self.pipe([point(u,v,.0) for u in x],.013,RUB,6,up=X)
  self.pipe([point(u,0.,.009) for u in x],.008,OLD if self.i in (0,1,4) else VINYL,6,up=X)
  self.grid([[point(u,.0,off) for u in x] for off in [-.089,.022]],TRIM,Y)
  if not quarter and self.i==1 and a<0.:
   self.pipe([point(.154,t) for t in x],.011,RUB,6,up=X)
 def wind(self,s,foot,crown):
  low= (self.hood if s<0 else self.tail)[2]
  def pt(u,t,out=0.):
   z=mix(foot,crown,t)
   side=self.head(1,z,t)
   height=mix(low,self.roofY(crown)+.029,t)
   dy=side[1]-height
   depth=(.019 if s<0 else .017)*sin(t*pi)+(1.-t)*.018
   return V(u*side[0],height+dy*u*u+t*out,z+s*((1.-u*u)*depth+out))
  us=thin(15,-1.,1.)
  self.grid([[pt(u,t) for u in us] for t in thin(6,.0,1.)],GLASS,Z*s)
  # Scuttle bridges the bottom of the curved windscreen to the bulkhead.
  lower=[pt(u,.0,-.006) for u in us]
  self.grid([lower,[V(v[0],v[1]-.039,v[2]-.112*s) for v in lower],[V(v[0],v[1]-.205,v[2]-.124*s) for v in lower]],TRIM,Y)
  self.grid([lower,[v-Y*.198+Z*.002*s for v in lower]],WELL,Z*s)
  for t in [0.,1.]:
   self.pipe([pt(u,t) for u in us],.019,RUB,7,up=Y)
   self.pipe([pt(u,t,.014) for u in us],.0065,OLD if self.i==1 else TRIM,6,up=Y)
  for u in [-1.,1.]:
   self.pipe([pt(u,t) for t in thin(6,.0,1.)],.025,RUB,8,up=X)
  if s<0:
   for u in (-.277,.531):
    pivot=pt(u,.046,.033)
    self.pin(pivot,Z,.018,.037,TRIM,8)
    self.pipe([pivot,pt(u-.276,.134,.028),pt(u-.413,.131,.026)],.009,RUB,6,up=Z)
    self.pipe([pt(u-.413+j,.128+j*.064,.017) for j in thin(6,-.263,.273)],.008,TRIM,6,up=Z)
 def hatch(self):
  self.select("Hatch")
  back=self.tail[3]-.031
  width=self.tail[0]
  u=thin(11,-1.,1.)
  def pt(q,t,delta=0.):
   return V(q*(width-.012)*mix(1.,.944,t),mix(self.belt(self.T)-.025,self.tail[2],t)+.015*(1.-q*q),mix(back,self.T,t)+delta+.033*(1.-q*q)*(1.-t))
  self.grid([[pt(q,t) for q in u] for t in thin(5,.0,1.)],GLASS,Z)
  for v in [0.,1.]:
   self.pipe([pt(q,v) for q in u],.022,BASE,7,up=Y)
   self.pipe([pt(q,v,.01) for q in u],.009,TRIM,6,up=Y)
  for q in [-1.,1.]:
   self.pipe([pt(q,t) for t in thin(5,0.,1.)],.033,PA,8,up=X)
  self.pipe([pt(q,1.,-.021) for q in u],.042,PA,10,up=Y)
  self.grid([[pt(q,1.,-.017) for q in u],[V(self.topW(self.D)*q,self.roofY(self.D)+.029*(1.-q*q),self.D) for q in u]],PA,Y)
  self.grid([[V(q*width,self.tail[6],back-.004) for q in u],[pt(q,0.) for q in u]],PA,Z)
  self.pipe([pt(q,.112,.062) for q in [.0,.21,.451,.76]],.011,RUB,6,up=Z)
  self.panel(V(0.,.784,back+.018),X,Y,.32,.064,.042,TRIM,.021,.005)
  self.registration(V(0.,.669,back+.027),1)
  self.select("Hull")
 def mirror(self,s,z):
  base=self.side(s,z+.128,self.belt(z)-.019)
  self.pipe([base,base+X*.086*s+Y*.034,base+X*.121*s+Y*.079],.032,RUB,8,up=Z)
  ctr=base+X*.139*s+Y*.085
  u=unit(X+.179*s*Z)
  self.panel(ctr,u,Y,.21,.126,.095,TRIM if self.i==0 else PA,.044,.017,3)
  self.panel(ctr+Z*.048,u,Y,.199,.109,.019,BASE,.038,.004,2)
  self.panel(ctr+Z*.061,u,Y,.181,.094,.009,MIRROR,.029,.002,2)

 def covers(self):
  for s in [-1,1]:
   rim=self.hood if s<0 else self.tail
   key='Bonnet' if s<0 else 'Hatch'
   anchor=V(0.,rim[2],rim[1]*s)
   self.select(key,anchor)
   if self.estate and s>0:
    self.select('Hull')
    for side in [-1.,1.]:
     limit=self.tail[3]-.042
     a=self.tail[0]-.012
     b=self.topW(self.D)*.941
     self.grid([[V(side*mix(a,b,t),mix(self.belt(self.T)-.025,self.tail[2],t),mix(limit,self.T,t)),self.head(side,mix(limit-.117,self.D,t),t)] for t in thin(6,0.,1.)],PA,side*X)
     self.grid([[self.side(side,z,self.edge(z)),V(side*a,self.edge(z),z)] for z in thin(7,self.T,limit+.041)],PA,Y)
     self.grid([[self.side(side,z,self.edge(z)),self.head(side,z,.0)] for z in thin(7,self.T,limit)],PA,Y)
    continue
   start,end=rim[1],rim[3]
   def pt(u,z):
    t=(z-start)/(end-start)
    wing=1.-.041*smooth(.61,1.,t)
    h=self.hoodY(z*s)+(.034 if self.p911 else .023)*(1.-u*u)*sin(.127+2.848*t)
    if self.coupe:h+=.016*exp(-((abs(u)-.44)/.097)**2)*sin(t*pi)
    if self.estate:h+=.006*exp(-((abs(u)-.806)/.072)**2)*sin(t*pi)
    return V(u*(rim[0]*wing-.004),h,z*s)
   us=thin(15,-1.,1.);zs=thin(11,start,end)
   cover=np.array([[pt(u,z) for u in us] for z in zs])
   self.grid(cover,PA,Y)
   self.grid(cover-Y*.017,tone(JAMB,.667),-Y)
   for row in [cover[0],cover[-1],cover[:,0],cover[:,-1]]:
    self.grid([row,row-Y*.017],JAMB)
    self.edge_strip(row,.0042,RUB,5)
   if s>0 and self.coupe:
    for hand in [-1.,1.]:
     self.pipe([pt(.806*hand,end-.136),pt(.806*hand,end-.136)+Y*.148+Z*.028],.017,TRIM,7)
    self.panel(V(0.,rim[6]+.189,end-.111),X,-Z,1.602,.188,.028,PA,.032,.009)
    for hand in [-1.,1.]:self.panel(V(.796*hand,rim[6]+.184,end-.113),Y,Z,.089,.208,.012,TRIM,.026,.003)
   if s>0 and self.p911:
    t=.4
    for z in thin(13,start+.108,end-.162):
     self.pipe([pt(u,z)+Y*.011 for u in thin(6,-.872,.872)],.009,RUB,5,up=Y)
   if s<0:
    for x in [-1.,1.]:
     self.pin(pt(x*.584,start+.141),Y,.012,.011,TRIM,7)
   self.select('Hull')
   # Shoulders run from the painted side into a beaded lid.
   for side in [-1.,1.]:
    seam=[]
    for z in zs:
     p=pt(side,z)
     a=self.side(side,s*z,self.edge(s*z))
     mid=mix(a,p,.496)
     mid[1]=max(a[1]+.025,p[1]-.022)
     if self.p911:mid[1]+=exp(-((z-(1.33 if s<0 else 1.182))/.445)**2)*(.086 if s<0 else .023)
     seam.append([a,mix(a,mid,.34)+Y*.017,mid,mix(mid,p,.836)+Y*.001,p-X*.003*side-Y*.006])
    self.grid(seam,PA,Y)
    # Roll the compound wing down to the exact nose pressing. Closing
    # only the two end points left a slit under the raised wheel crown.
    out=s*(self.L-.061);width=self.width(out)
    endrow=[]
    for v0 in seam[-1]:
     u=clamp(abs(v0[0])/width)
     endrow.append(V(v0[0],rim[6]-.023,out-s*(.014+.045*u*u)))
    crown=[mix(aa,bb,.718)+.008*Y for aa,bb in zip(seam[-1],endrow)]
    self.grid([seam[-1],crown,endrow],PA,Y)
    self.grid([endrow,[p-Y*.068-Z*s*.022 for p in endrow]],tone(PA,.8),Z*s)
    self.grid([seam[0],[p+Z*(-s)*.043-Y*.073 for p in seam[0]]],PA,-s*Z)
    self.grid([[q[0] for q in seam],[q[0]-X*side*.009-Y*.047 for q in seam]],PA,X*side)
    seam=[pt(side,z)-Y*.013 for z in zs]
    self.grid([seam,[p-Y*.058 for p in seam]],TRIM,X*side)
   for v in [0,1]:
    z=zs[-1 if v else 0]
    if not v:
     wf=self.width(z*s)-.043
     self.grid([[pt(u,z)-Y*.007 for u in us],[V(u*wf,mix(rim[2],self.belt(z*s),u*u),s*z) for u in us]],PA,Y)
     continue
    w=self.width(s*(self.L-.058))
    self.grid([[pt(u,z)-Y*.003 for u in us],[V(u*rim[0]*.973,self.hoodY(s*end)-.024,s*(self.L-.062)) for u in us]],PA,Y)

 def bumpers(self):
  self.select("Hull")
  for s in [-1,1]:
   # A continuous wrap-around nose with a stepped bumper and lower apron.
   z=s*(self.L-.061);W=self.width(z)
   front=s<0
   base=.237 if self.i in (0,1,4) else .182
   tip=self.hood[6] if front else self.tail[6]
   cap=(self.B-.033 if self.estate and not front else tip-.022)
   mid=min(.55,cap-.214) if front else (.452 if self.estate else min(.507,cap-.143))
   if self.p911:mid=.38 if front else .415
   u=thin(21,-1.,1.)
   def shell(u,y,d=0.):
    return V(W*u,y,z+s*(d-.045*u*u))
   top=[[shell(q,y,d) for q in u] for y,d in [(base+.01,-.073),(base+.056,-.006),(mid-.08,.012),(mid+.028,.005),(cap-.044,.005),(cap,-.014)]]
   if not front and self.estate:
    self.grid(top[:4],PA,s*Z)
    for side in [-1.,1.]:
     self.grid([[shell(side*u,y) for u in [.88,.962,1.]] for y in [mid,cap]],PA,s*Z)
    self.grid([[shell(q,y) for q in u] for y in [mid-.038,self.tail[6]]],PA,s*Z)
   else:self.grid(top,PA,s*Z)
   for side in [-1,1]:
    def at(y):return self.side(side,z,y)
    side_end=[(base+.01,-.073),(base+.056,-.006),(mid-.08,.012),(mid+.028,.005),(cap-.044,.005),(cap,-.014)]
    self.grid([[shell(side,y,d),at(y),self.side(side,z-.071*s,min(self.edge(z-.071*s),y),-.01)] for y,d in side_end],PA,side*X)
    # Return behind the end caps of the bumper.
    edge=[self.side(side,z-.061*s,h,-.005) for h in [base+.015,mid,cap]]
    self.grid([edge,[V((W-.08)*side,p[1],z+.002*s) for p in edge]],PA,side*X)
    self.grid([[V((W-.065)*side,h,z-.081*s),V((W-.018)*side,h,z-.056*s)] for h in [base+.01,cap]],TRIM,Z*s)
    if front or not self.estate:
     v9=edge[-1]
     self.grid([[V(W*side,cap,z-.053*s),v9],[V((W-.117)*side,cap,z-.05*s),v9-X*side*.11]],PA,Y)
    if not front and self.estate:
     self.panel(V((self.tail[0]+.044)*side,.713,z+.003),X,Y,.173,.423,.086,BASE,.024,.009,2)
     self.panel(V((self.tail[0]+.042)*side,.907,z-.018),X,Y,.181,.059,.154,PA,.021,.006,2)
    self.panel(V((W-.032)*side,mid-.045,z-s*.006),Z*s,Y,.158,.164,.106,TRIM,.031,.011,2)
   self.grid([[shell(q,base+.012,-.07),V(q*W,.222,z-.296*s)] for q in thin(9,-1.,1.)],WELL,-Y)
   if front or not self.estate:
    self.grid([[shell(q,cap,-.014) for q in u],[V(q*W,cap+.005,z-.065*s) for q in u]],PA,Y)
   else:
    for sd in [-1.,1.]:self.grid([[shell(q*sd,cap,-.014),V(q*sd*W,self.B,z-s*.124)] for q in [.861,1.]],PA,Y)
   bumper=TRIM if self.i in (0,1,4) else PA
   for h,d,col in [(mid,.115,bumper),(mid+.012,.028,RUB)]:
    self.panel(V(0.,h,z+.018*s),s*X,Y,2*W+.094,d,.157 if d>.035 else .184,col,.019 if d>.035 else .008,.009 if d>.035 else .003,3)
   for sd in [-1.,1.]:
    self.panel(V(sd*(W+.036),mid,z-.153*s),Z,Y,.419,.11,.081,bumper,.022,.007,2)
    self.panel(V(sd*(W+.071),mid+.012,z-.148*s),Z,Y,.391,.028,.031,RUB,.01,.003)
   if front:
    self.nose(z,W,cap,mid)
   else:self.tails(z,W,cap,mid)
   if front or not self.estate:
    pos=V(0.,mid-.043 if front else max(mid-.048,cap-.115),z+s*(.115 if front or self.p911 else .028))
    if self.p911 and not front:pos[1]=mid-.012
    self.panel(pos,s*X,Y,.476,.139,.043,BLACK,.016,.005)
    self.registration(pos+Z*s*.022,s)
   if not front:
    for x in ([-.492,.492] if self.coupe or self.p911 else [-.512]):
     point=V(x,base+.014,z+.061)
     self.profile(point,Z,[(-.241,.046),(-.052,.051),(.05,.052),(.057,.045),(.049,.036),(.0,.036)],[RUST,OLD,AL,RUB,BASE],12,False)
     self.pin(point,Z,.035,.002,BLACK,10)
 def nose(self,z,w,cap,mid):
  if self.p911:
   for s in [-1,1]:
    d=unit(-Z+.683*Y+X*s*.128);p=V(.589*s,.774,-1.851)
    # Recessed round lamps on independent raised front fenders.
    self.profile(p,d,[(-.245,.188),(-.128,.181),(0.,.147),(.023,.138),(.028,.122),(.033,.114)],[PA,PA,PA,TRIM,AL],22,False)
    self.profile(p,d,[(.028,.119),(.048,.103),(.058,.073),(.065,.021)],LAMP,22,True)
    self.pin(p+d*.062,d,.024,.007,BULB,13)
    self.panel(V(s*.587,.469,z-.012),-X,Y,.226,.059,.053,AMB,.022,.007)
  else:
   tall=clamp((cap-mid-.009)/.17)*.151
   if self.coupe:tall=.117
   y=cap-tall*.55-.023
   for s in [-1.,1.]:
    d=unit(-Z+s*X*.129);u=unit(-X-Z*s*.129)
    w0=w*.505 if not self.coupe else w*.54
    p=V(w*s*.704,y,z-.013)
    self.panel(p,u,Y,w0+.05,tall+.029,.053,TRIM,.022,.005,2)
    self.panel(p+d*.017,u,Y,w0+.02,tall+.009,.029,OLD if not self.coupe else BASE,.021,.005,2)
    if self.coupe:
     for k in [-1,1]:
      q=p+u*k*.083+d*.028
      self.pin(q,d,.065,.031,OLD,14,.006)
      self.profile(q,d,[(.018,.061),(.034,.061),(.036,.054),(.041,.048),(.043,.033),(.045,.017)],[BASE,AL,RUB,LAMP,LENS],18,False)
      self.pin(q+d*.044,d,.016,.005,BULB,10)
    else:
     self.panel(p+d*.029-X*s*.029,u,Y,w0-.052,tall,.043,LAMP,.022,.007,2)
     for k in [-1,1]:
      bulb=p+d*.052+u*k*w0*.201-X*s*.029
      self.profile(bulb,d,[(-.002,tall*.438),(.005,tall*.413),(.009,tall*.323),(.012,tall*.205),(.011,tall*.083)],[LENS,OLD,LAMP,LENS],16,False)
      self.pin(bulb+d*.011,d,.009,.005,BULB,9)
     self.panel(p+d*.047+Y*tall*.482-X*s*.029,u,Y,w0-.044,.008,.009,OLD,.002,.001)
     self.panel(p+d*.047-Y*tall*.482-X*s*.029,u,Y,w0-.044,.007,.008,TRIM,.002,.001)
    self.panel(p+d*.038+X*s*(w0*.5-.021),u,Y,.062,tall,.045,AMB,.012,.005)
    self.panel(self.side(s,-self.L+.34,self.edge(-self.L+.34)-.107,.011),Z,Y,.084,.029,.015,AMB,.013,.002,2)
   # Model-specific grille with inset louvres, badge and thin bright edge.
   groups=[(0.,.735)] if self.estate else [(0.,.682)] if self.i==1 else [(-.152,.265),(.152,.265)]
   for cx,w0 in groups:
    p=V(cx,y,z-.021)
    self.panel(p,-X,Y,w0+.036,tall+.05,.047,OLD if self.i!=1 else RUB,.022,.006,2)
    self.panel(p-Z*.021,-X,Y,w0,tall+.019,.024,VENT,.018,.004)
    if self.coupe:
     for x in thin(8,-w0*.441,w0*.441):self.box(p+X*x-Z*.039,(.009,tall,.016),TRIM)
    else:
     for v in thin(6,-tall*.412,tall*.441):self.box(p+Y*v-Z*.039,(w0-.022,.008,.015),VINYL)
    if self.estate:self.pipe([p+X*x*w0*.47+Y*x*tall*.49-Z*.048 for x in (-1.,1.)],.009,OLD,6,up=Z)
    if not self.coupe:
     self.pin(p-Z*.059,-Z,.049,.027,OLD,10)
     self.pin(p-Z*.077,-Z,.037,.013,(3,'3c5261'),9)
  # Cooling duct, lower fog lamps, tow cover.
  lower=.335 if self.i in (0,1,4) else .247
  self.panel(V(0.,lower,z-.013),-X,Y,.89,.093,.056,VENT,.023,.005)
  for s in [-1.,1.]:
   p=V(w*.735*s,lower,z-.023)
   self.panel(p,-X,Y,.185,.084,.041,TRIM,.022)
   self.panel(p-Z*.024,-X,Y,.144,.061,.027,LENS,.019)
 def tails(self,z,w,cap,mid):
  for s in [-1,1]:
   if self.estate:
    x=self.tail[0]+.062
    for j,(h,col) in enumerate([(.583,RED),(.674,LENS),(.761,RED),(.846,AMB)]):
     self.panel(V(s*x,h,z+.022),X,Y,.119,.083,.076,col,.011,.005,2)
   else:
    t=.123 if not self.p911 else .079
    p=V(w*s*.681,cap-t*.5-.024,z+.007)
    self.panel(p,X,Y,.416,t+.018,.041,BLACK,.022,.006)
    for x,width,c in [(-.119,.132,RED),(.008,.109,LENS),(.13,.116,AMB)]:
     self.panel(p+X*s*x+Z*.021,X,Y,width,t,.028,c,.009,.003)
    if self.p911:
     self.panel(V(.182*s,p[1],z+.032),X,Y,.361,t+.001,.022,BRAKE,.014,.004)

 def wheel(self):
  self.select("Wheel")
  # Wheel space. A single shared tyre, cast rim, rotor, raised studs and hub.
  n=28 if self.i in (0,1,4) else 32
  r=self.r;w=self.ty*.5
  rim=[.194,.185,.223,.214,.198][self.i]
  ring=oval(n)
  # Use a UV strip over the crown with the seam at the valve, so the
  # herringbone traverses the tyre rather than being projected through it.
  def crown(rows,mat):
   phase=thin(n+1,0.,1.)
   quads=[[V(x*w,rad*cos(t*tau),rad*sin(t*tau)) for t in phase] for x,rad in rows]
   uv=[[(.5+x*.5,t) for t in phase] for x,rad in rows]
   self.grid(quads,mat,uv=uv)
  crown([(-1,r-.046),(-.974,r-.029),(-.908,r-.013),(-.762,r-.003),(0.,r),(.762,r-.003),(.908,r-.013),(.974,r-.029),(1.,r-.046)],TREAD)
  self.profile(O,X,[(-w,r-.046),(-.901*w,rim+.008),(-.803*w,rim-.024)],RUB,n,False)
  self.profile(O,X,[(w,r-.046),(1.013*w,mix(rim,r,.44)),(.948*w,rim+.019),(.855*w,rim-.001)],SIDEWALL,n,False,u=Y)
  self.profile(O,X,[(-w*.8,rim-.007),(w*.79,rim-.003),(.934*w,rim+.003),(.944*w,rim-.003),(.85*w,rim-.014),(.442*w,rim-.02)],OLD,n,False)
  self.profile(O,X,[(-w*.8,rim-.011),(-w*.67,rim-.011),(.47*w,rim-.017)],BASE,n,True)
  self.pin(X*w*.51,X,rim*.715,.018,(5,'68645e'),n)
  self.pin(X*w*.613,X,rim*.475,.025,(4,'4b4a48'),14)
  self.select('Caliper')
  self.panel(V(w*.673,-.009,.595*rim),Z,Y,.061,.116,.043,BRAKE if self.i in (2,3) else TRIM,.017,.003)
  self.select('Wheel')
  spokes=[6,9,10,5,5][self.i];spread=[.259,.144,.082,.268,.291][self.i]
  # A deep dish on the coupe and painted steel petals on the sedan.
  for t in range(spokes):
   theta=t*tau/spokes
   rims=[]
   for rr0,u,d,shear in [(.278,1.16,.809,0.),(.589,.766,.913,.11),(.894,.868,.863,.306),(.966,1.231,.775,.44)]:
    k=theta+shear*spread if self.coupe or self.p911 else theta
    p=X*(d*w)+rim*rr0*(Y*cos(k)+Z*sin(k))
    blade=(Y*-sin(k)+Z*cos(k))*rim*spread*u
    rims.append([p-.034*X-blade,p-.034*X+blade,p+blade*.88,p+.004*X-blade*.88])
   self.grid(rims,AL if self.i in (0,2,3) else OLD,cyclic=True)
  self.profile(O,X,[(.438*w,.068),(.833*w,.081),(.925*w,.073),(.975*w,.052)],OLD,16)
  self.pin(X*w*.979,X,.037,.013,TRIM,14)
  self.pin(X*(w*.979+.008),X,.026,.004,OLD,12)
  for j in range(5):
   hub=X*w*.915+(Y*cos(j*tau/5)+Z*sin(j*tau/5))*.058
   self.pin(hub,X,.014,.009,VENT,8)
   self.pin(hub+X*.006,X,.009,.011,OLD,6)
  self.pin(X*w*.905+Y*(rim-.015),X,.005,.026,RUB,6)

 def cabin(self):
  self.select("Saloon")
  dz=self.drop
  # Soft-sprung bucket bolsters, central patterned pads, shoulders, adjustable
  # headrests. The sitting plane is shared with the player leg and spine IK.
  self.box((0.,.298-dz*.62,-.051),(1.58,.067,1.693),FLOOR)
  self.box((0.,.436-dz*.7,.892),(1.462,.213,.576),self.trim)
  if not self.estate:self.panel(V(0.,.768-dz*.43,(self.T+1.084)*.5),X,-Z,self.W*1.739,max(.114,self.T-1.043),.053,self.trim,.041)
  for s in [-1,1]:
   for row in range(len(self.rows)):
    z=-.16 if row==0 else .824
    w=.568 if row==0 else .631
    cx=s*.425
    self.locals.append((np.eye(3),V(cx,-dz,z)))
    def sling(x,t,back=False):
     lip=smooth(.501,.932,abs(x))-.25*smooth(.959,1.,abs(x))
     if back:
      y=.456+t*(.603 if not row else .511)
      return V(x*w*(.51-.063*t),y,.149+t*.102-lip*(.061+.033*sin(t*pi))-.022*exp(-((t-.248)/.17)**2)+.02*t*t)
     return V(x*w*.5,.447-.025*t+(.033 if not self.coupe else .062)*lip-.016*sin(t*pi),-.337+.52*t)
    us=[-1.,-.935,-.804,-.63,-.585,.0,.585,.63,.804,.935,1.]
    for mode in [False,True]:
     ts=sorted(set([.0,.065,.962,1.]+thin(7,.1,.887)))
     grid=np.array([[sling(x,t,mode) for x in us] for t in ts])
     push=-Z if mode else Y
     self.grid(grid,self.trim,push)
     self.grid([[sling(u,t,mode)+push*.003 for u in [-.636,0.,.636]] for t in ts],self.inset,push)
     if not row:
      for t in [.231,.401,.571,.741]:
       self.grid([[sling(x,k,mode)+push*.004 for x in [-.628,.628]] for k in [t,t+.016]],tone(self.inset,.721),push)
      for i in (2,-3):
       self.pipe(grid[:,i]+push*.002,.0038,self.pipework,4,up=X,caps=False)
     offset=push*-.106
     for a in (0,-1):
      for pts in [grid[a],grid[:,a]]:self.grid([pts,pts+offset],self.trim)
     self.grid([grid[:,0]+offset,grid[:,-1]+offset],self.trim)
    if not row or self.i!=1:
     top=.981 if row else 1.078
     for u in [-1.,1.]:self.pin(V(u*.077,top,.316),Y,.009,.163,OLD,7)
     self.panel(V(.0,top+.081,.299),-X,Y,.294,.177,.136,self.trim,.057,.021,2)
     self.panel(V(.0,top+.083,.229),-X,Y,.231,.122,.019,self.inset,.042,.007,2)
    self.box((s*-.311,.46,.022),(.036,.107,.068),RUB)
    self.box((s*-.311,.513,.022),(.029,.007,.051),RED)
    self.locals.pop()
    side=self.W-.129
    if row==0:
     pts=[V(s*side,.442-dz,.079),V(s*(self.Wt-.023),1.127-dz,.199),V(s*(self.Wt-.063),1.213-dz,.212)]
     self.grid([[p+Z*j for p in pts] for j in [-.021,.021]],TRIM,X)
     self.pin(pts[-1],X*s,.029,.044,TRIM,9)
  self.locals.append((np.eye(3),-dz*Y))
  # Tunnel and hand controls.
  self.panel(V(.0,.384,-.237),X,-Z,.284,.878,.198,self.trim,.049,.026,2)
  self.panel(V(.0,.483,-.352),X,-Z,.206,.368,.027,TRIM,.023,.004)
  self.locals.append((rot(X,.174),V(.0,.495,-.339)))
  self.profile(O,Y,[(0.,.079),(.011,.078),(.024,.061),(.035,.069),(.047,.044),(.063,.052),(.078,.033),(.087,.031)],LEATHER,10)
  self.pin(Y*.107,Y,.014,.072,OLD,8)
  self.profile(O,Y,[(.132,.021),(.145,.033),(.175,.04),(.198,.036),(.203,.024)],WOOD if self.i in (1,3) else TRIM,12)
  self.locals.pop()
  self.pipe([V(-.066,.476,.077),V(-.071,.528,.0),V(-.071,.543,-.158)],.015,RUB,7)
  self.pin(V(-.071,.536,-.086),unit(Z-.084*Y),.021,.127,TRIM,8)
  # Landed dash top, broad glove box, sculpted brow, separate fascia.
  top=self.hood[2]+dz-.036
  top=min(top,1.014)
  half=self.W-.119
  self.box((.0,.688,-.922),(half*2,.453,.176),WELL)
  self.panel(V(0.,.756,-.909),X,Y,half*2,.347,.301,self.trim,.081,.036,2)
  self.panel(V(.0,top-.057,-.928),X,-Z,half*2.074,.472,.093,LEATHER,.101,.026,3)
  for s in [-1,1]:
   self.panel(V(.392*s,.772,-.74),X,Y,half-.069,.02,.083,WOOD if self.i in (1,3) else TRIM,.006)
   for i in range(3):
    self.panel(V(-.448+(i-1)*.112,.394,-.842),X,Y,.067,.113,.057,TRIM,.009)
  self.panel(V(.396,.691,-.748),X,Y,.469,.121,.077,self.trim,.024,.009)
  self.panel(V(.397,.719,-.699),X,Y,.117,.029,.023,VENT)
  self.panel(V(.397,.714,-.687),X,Y,.091,.013,.012,OLD,.004)
  # HVAC vents with vanes and a centre register.
  def vent(p,w,h):
   self.panel(p,X,Y,w+.012,h+.015,.047,TRIM,.014,.004)
   self.panel(p+Z*.02,X,Y,w,h,.023,VENT,.007)
   for j in range(4):
    self.box(p+Z*.037+Y*(j-1.5)*(h*.216),(w-.009,.004,.013),VINYL)
   self.box(p+Z*.04-X*(w*.169),(.018,h*.429,.019),OLD)
  for s in [-1.,1.]:
   vent(V(s*.079,.879,-.686),.136,.078)
   vent(V(s*(half-.058),.863,-.719),.084,.088)
  # Driver's binnacle.
  for j in range(4):
   strip=V((j-1.5)*.299,top-.007,-.978)
   self.panel(strip,X,-Z,.276,.041,.007,VENT,.012,.001)
   for i in range(7):self.box(strip+(i-3)*.038*X+.003*Y,(.004,.004,.03),TRIM)
  for i in range(5):
   self.panel(V(-.478+i*.026,.966,-.652),X,Y,.019,.008,.005,(19,'b0783a') if i==1 else VINYL,.002,.0006)

  self.panel(V(-.425,.902,-.793),X,Y,.475,.247,.249,TRIM,.061,.019,3)
  self.panel(V(-.425,.897,-.679),X,Y,.431,.191,.033,BLACK,.043,.009,3)
  self.panel(V(-.425,1.004,-.69),X,-Z,.462,.161,.025,LEATHER,.042,.006)
  for j,(cx,cy,r) in enumerate([(-.494,.86,.061),(-.356,.86,.061),(-.595,.837,.026),(-.255,.837,.026)]):
   p=V(cx,cy+.044,-.65)
   self.profile(p,Z,[(-.014,r+.006),(.008,r+.005),(.011,r),(.004,r-.003)],[TRIM,OLD,RUB],20,False)
   points=oval(24)
   self.poly([p+Z*.005+r*(X*u+Y*v) for u,v in points],(31+j,'ffffff'),Z,[(u*.5+.5,.5-v*.5) for u,v in points])
   pivot=p+.012*Z
   if j<2:self.select(["Speed","Tacho"][j],pivot-dz*Y)
   self.poly([pivot-X*.003-Y*.004,pivot+X*.003-Y*.004,pivot+Y*(r*.84)+X*.00069,pivot+Y*(r*.84)-X*.00069],LED,Z)
   self.pin(pivot+Z*.002,Z,r*.108,.007,TRIM,8)
   self.select("Saloon")
  self.panel(V(.0,.708,-.712),X,Y,.313,.427,.178,self.trim,.039,.013,2)
  self.panel(V(.0,.78,-.604),X,Y,.266,.082,.061,TRIM,.008,.003)
  for s in [-1.,1.]:self.pin(V(s*.097,.786,-.569),Z,.024,.027,OLD,10,.004)
  self.panel(V(.0,.79,-.568),X,Y,.121,.027,.029,VENT,.005)
  self.panel(V(.0,.79,-.552),X,Y,.083,.006,.002,(19,'9d6330'),.002,.0)
  for j in range(5):self.box(((j-2)*.026,.756,-.567),(.018,.009,.014),VINYL)
  for j in range(3):
   p=V((j-1)*.091,.679,-.609)
   self.pin(p,Z,.038,.044,VENT,12)
   self.pin(p+Z*.019,Z,.028,.036,VINYL,12,.004)
   self.pin(p+Z*.038+Y*.018,Z,.004,.004,SIGN,6)
  self.panel(V(.0,.579,-.623),X,Y,.265,.069,.111,VENT,.014)
  self.panel(V(.0,.561,-.593),X,Y,.267,.035,.09,TRIM,.013)
  # The same hand targets used in wagon_pose.gd, including rake.
  center=V(-.425,.865,-.535)
  self.pin(center-.094*Z-Y*.033,unit(Z+Y*.351),.037,.193,RUB,12)
  for s in [-1.,1.]:
   self.pipe([center-Z*.053,center+X*s*.166-Z*.072+Y*.012],.009,TRIM,6)
   self.pin(center+X*s*.16-Z*.072+Y*.012,X,.014,.047,RUB,7)
  self.select('Steering',center-Y*dz)
  self.locals.append((rot(X,-.287),center))
  self.pipe([X*x*.174+Y*y*.174 for x,y in oval(36)],.015,LEATHER if self.i!=1 else TRIM,9,True,Z)
  for s in [-1.,1.]:
   self.panel(V(s*.099,-.021,-.012),X,Y,.147,.033,.021,TRIM,.012,.004)
   self.panel(V(s*.105,-.019,.0),X,Y,.092,.009,.005,OLD,.004,.001)
  self.panel(V(.0,-.093,-.009),X,Y,.039,.148,.024,TRIM,.011,.003)
  self.panel(V(.0,-.018,.0),X,Y,.147,.072,.066,LEATHER,.028,.011,3)
  self.pin(-Y*.018+Z*.039,Z,.022,.011,OLD,12)
  self.pin(-Y*.018+Z*.046,Z,.015,.006,TRIM,12)
  self.locals.pop()
  self.locals.pop()
  self.select("Saloon")
  # Roof liner, visors, rear view mirror and trim.
  h=self.H-.055
  for s in [-1,1]:
   self.panel(V(s*.385,h,self.A+.122),X,Z,.381,.154,.024,tone(PALE,.83),.019,.006)
  p=V(0.,h-.083,self.A+.025)
  self.pipe([p,Y*.056+p-Z*.039,V(.0,h+.023,self.A+.0)],.012,TRIM,6)
  self.panel(p,X,Y,.244,.083,.037,TRIM,.022,.006,2)
  self.panel(p+Z*.018,X,Y,.226,.066,.008,MIRROR,.017,.002,2)

 def registration(self,p,s):
  self.panel(p,X*s,Y,.447,.111,.008,TRIM,.009,.003)
  c=p+Z*s*.0046
  self.poly([c+X*s*(u-.5)*.434+Y*(.5-v)*.102 for u,v in [(0,0),(1,0),(1,1),(0,1)]],PLATE,Z*s,[(0,0),(1,0),(1,1),(0,1)])
  for side in [-1.,1.]:self.pin(c+X*side*.157+Y*.033,s*Z,.006,.003,OLD,6)
 def well(self):
  self.select('Hull')
  if self.i!=4:return
  # Frame and shelves on the field-repair wagon. Real removable parts
  # remain separate, leaving empty trays when equipment is missing.
  self.panel(V(0.,.307,-1.552),X,-Z,1.594,1.186,.058,WELL,.064,.017)
  self.panel(V(0.,.591,-.999),X,Y,1.511,.643,.057,TRIM,.054,.011)
  for s in [-1,1]:
   p=V(s*.567,.623,-1.317)
   self.profile(p,Y,[(-.319,.16),(.061,.142),(.129,.12),(.201,.08)],TRIM,12)
   self.pin(p+.206*Y,Y,.083,.019,JAMB,12)
   self.pin(p+.218*Y,Y,.038,.027,BASE,11)
   for i in range(3):
    q=p+Y*.223+(.061*X*cos(tau*i/3)+.061*Z*sin(tau*i/3))
    self.pin(q,Y,.011,.021,OLD,6)
   self.panel(V(s*.613,.487,-1.811),X,-Z,.251,.427,.046,VINYL,.024,.006)
   if s>0:
    self.panel(V(s*.586,.627,-1.775),X,-Z,.207,.278,.223,RUB,.018,.009)
    self.panel(V(s*.586,.742,-1.775),X,-Z,.218,.29,.036,TRIM,.016,.004)
    for j in [-1.,1.]:
     terminal=V(s*.51,.762,-1.775+j*.101)
     self.pin(terminal,Y,.025,.033,RED if j>0 else TRIM,10)
     self.pipe([terminal,terminal-X*.056+Y*.011,terminal-X*.098-Y*.042,terminal-X*.101-Y*.213],.012,BASE,6)
   else:
    self.panel(V(s*.597,.638,-1.775),X,-Z,.185,.195,.208,(3,'bdb5a1'),.042,.011)
    self.profile(V(s*.597,.751,-1.775),Y,[(-.014,.058),(.008,.049),(.022,.063),(.041,.063)],TRIM,11)
   self.grid([[V(s*.75,h,z),V(s*.838,h-.02,z)] for h,z in [(.842,-2.122),(.919,-1.023)]],JAMB,Y)
   self.panel(V(s*.735,.609,-1.554),Z,Y,1.104,.502,.046,WELL,.037,.011)
   self.pipe([V(s*.572,.759,-1.17),V(s*.588,.791,-1.07),V(s*.493,.808,-1.059),V(s*.233,.81,-1.056)],.017,BLACK,7)
   self.panel(V(s*.734,.591,1.714),Z,Y,.926,.587,.093,self.trim,.035,.009)
  self.panel(V(.0,.446,1.643),X,-Z,1.591,1.162,.113,FLOOR,.039,.013)
  for j in range(7):
   self.panel(V((j-3)*.181,.506,1.658),X,-Z,.026,.928,.013,TRIM,.01,.002)
  self.panel(V(.0,.524,2.199),X,Y,1.569,.091,.083,VINYL,.022,.004)

 def make(self):
  self.sills();self.glasshouse();self.covers();self.bumpers();self.cabin();self.wheel();self.well()
  self.serialize("press_"+self.key,"art")
if __name__=="__main__":
 for arg in sys.argv[1:]:Coach(int(arg)).make()
