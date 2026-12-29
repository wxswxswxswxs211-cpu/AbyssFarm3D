extends "res://coast_sites.gd"
# World metres. Permanent geography lives in coast_plan; this stop is disposable.
const BASE=Vector3(2780.,4.,735.)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const RUNWAY=Rect2(2312.,546.,946.,40.)
const APRON=Rect2(2564.,622.,532.,84.)
const HALL=Rect2(2755.,726.8,50.,16.4)
const DECK=Rect2(2817.7,727.36,8.61,11.28)
const AIRBRIDGE=Vector3(-36.,.046,-86.)
const HOLD=Rect2(2742.37,651.38,3.26,5.988)
const YARD=Rect2(2305.,513.,958.,292.)
const STANDS=[
	[2760.8,763.,"car",3.12],[2764.,763.,"quay_renault",.033],[2770.4,763.,"quay_bmw",3.166],
	[2792.8,763.,"quay_porsche",.057],[2799.2,763.,"quay_renault",3.127],[2802.4,763.,"car",.011],
	[2757.6,775.,"quay_bmw",3.08],[2760.8,775.,"car",3.142],[2767.2,775.,"quay_renault",-.084],
	[2789.6,775.,"car",3.16],[2796.,775.,"quay_bmw",.012],[2799.2,775.,"quay_renault",3.149]
]
const APRON_ROADS=[
	Rect2(2750.,743.64,60.,38.36),Rect2(2774.3,782.,11.4,33.5),
	Rect2(2752.,706.,56.,20.8),Rect2(2815.,706.,14.,23.),
	Rect2(2810.,752.,149.,8.),Rect2(2941.,741.64,18.,10.36),Rect2(2843.,706.,8.,46.),
	Rect2(2584.,586.,24.,36.),Rect2(3019.,586.,24.,36.),
	Rect2(2616.,707.,72.,46.)
]
const HANGAR=Rect2(2618.,710.,55.,39.)
var seats=[]
var ribbon=[]
var flasher
var age=.0
var deck
var lead
var grit
var glow
var signal_blue
var apron_line
var white
var chalk
var olive
var strip
var zinc
var root:
	get:return p

func stream(g,pos):
	var d=pos.distance_to(pos.clamp(YARD.position,YARD.end))
	if d>680. and is_instance_valid(p):
		p.free()
		p=null
		seats.clear()
		flasher=null
		ribbon.clear()
	if d>589. or is_instance_valid(p):return
	p=Props.new()
	p.name="Airfield"
	g.zone.add_child(p)
	p.position=BASE;p.setup(g.zone)
	p.set_meta("parking_offset",Vector2(BASE.x,BASE.z))
	palette(g.zone,2)
	var z=g.zone
	deck=z.surf("737672","aggregate")
	lead=z.surf("535856","aggregate")
	grit=z.surf("666763","concrete")
	glow=z.surf("e8d9a4","",true)
	signal_blue=z.surf("6896bc","",true)
	apron_line=z.surf("c79d48","slip")
	white=z.surf("c5c5b7","slip")
	chalk=z.surf("a2a299","aggregate")
	olive=z.surf("717260","steel")
	strip=z.surf("4c5354","roof")
	zinc=z.surf("898d87","zinc")
	paving()
	preload("res://air_hall.gd").new().furnish(p,seats)
	hangar()
	plane(AIRBRIDGE,.0,false)
	plane(Vector3(214.,.045,-80.),-1.132,true)
	streamer()
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,at):
	if not p:return
	for a in [HALL,DECK,HOLD,HANGAR,Rect2(2776.55,743.,6.9,3.3),Rect2(2776.55,723.62,6.9,3.3)]:
		if a.grow(135.).has_point(at):bounds.append(a)

func paved(point):
	if not p:return false
	var at=Vector2(point.x,point.z)
	if RUNWAY.has_point(at) or APRON.has_point(at):return true
	for area in APRON_ROADS:
		if area.has_point(at):return true
	return false

func bench(foot):
	if p and HALL.has_point(Vector2(foot.x,foot.z)):
		var nearest=-1
		var dx=1.183
		for i in seats.size():
			var rel=foot-seats[i]
			if rel.z>.36 and rel.z<1.72 and absf(rel.x)<dx:
				nearest=i;dx=absf(rel.x)
		if nearest>=0:return seats[nearest]
	return null

func slab_at(area,surface):
	var a=area.get_center()-Vector2(BASE.x,BASE.z)
	box(a.x,-.028,a.y,area.size.x,.143,area.size.y,surface,"concrete")

func paving():
	slab_at(RUNWAY,lead)
	slab_at(APRON,deck)
	for i in APRON_ROADS.size():slab_at(APRON_ROADS[i],grit if i!=2 else chalk)
	for i in 31:
		var x=-446.+i*30.
		box(x,.06,-169.,15.5,.033,.536,white)
	for s in [-1.,1.]:
		box(5.,.06,-169.+17.5*s,939.,.033,.415,white)
		for i in 33:
			var x=-461.+i*29.25
			box(x,.16,-169.+19.66*s,.323,.279,.323,iron)
			box(x,.354,-169.+19.66*s,.268,.189,.263,glow)
		for i in 7:
			box(-449.,.06,-169.+s*(2.1+i*2.136),21.,.033,1.233,white)
			box(459.,.06,-169.+s*(2.1+i*2.136),21.,.033,1.233,white)
		for i in 11:
			box(5.+s*466.,.313,-184.+3.*i,.268,.431,.28,beacon_red)
		for i in 45:
			var x=-213.+11.91*i
			if absf(x+184.)>15.1 and absf(x-251.)>15.1:
				box(x,.126,-71.+41.706*s,.334,.259,.303,iron)
				box(x,.355,-71.+41.706*s,.266,.244,.211,signal_blue)
	# Expansion joints in the long pours.
	for i in 76:box(-213.+6.98*i,.048,-71.,.038,.014,83.82,lead)
	for i in 8:box(50.,.048,-110.34+i*11.38,531.78,.014,.041,lead)
	for x in [-184.,251.]:
		box(x,.059,-131.,.314,.027,35.71,apron_line)
		for s in [-1.,1.]:box(x+10.594*s,.062,-131.,.218,.026,35.87,white)
	box(49.78,.06,-103.,529.6,.029,.295,apron_line)
	for x in [-106.,-36.,34.,104.,174.]:
		box(x,.06,-79.708,.238,.025,46.19,apron_line)
		box(x,.075,-86.015,4.891,.031,.236,apron_line)
		for i in range(0,10,2):
			box(x-19.756,.062,-93.+4.39*i,.286,.026,5.23,white)
			box(x-17.554+i*4.391,.062,-50.,5.225,.026,.269,white)
	for x in [-59.5,79.5]:
		for i in 4:
			var a=x+i*1.51
			box(a,.077,-37.,.899,.047,7.117,white)
	# Pedestrian crossings, light poles and parking spaces, all off the through lane.
	for i in range(-8,9):
		if abs(i)<2:continue
		for cz in [28.,40.]:box(i*3.2+1.6,.059,cz,.129,.029,5.203,white)
		for cz in [24.73,43.21]:box(i*3.2,.064,cz,2.938,.046,.103,white)
	for i in 7:
		box(-2.496+i*.832,.064,18.2,.469,.041,8.15,white)
	for i in 6:box(.0,.062,49.45+5.528*i,.147,.037,2.739,white)
	for i in 24:box(32.67+6.114*i,.063,21.,3.044,.033,.154,white)
	for i in 8:box(67.,.063,-26.67+i*5.785,.163,.033,2.958,white)
	for i in range(-4,5):
		if abs(i)<2:continue
		box(i*5.,.147,12.488,4.688,.229,1.005,slab,"concrete")
		for s in [-1.,1.]:box(i*5.+s*1.813,.647,12.486,.104,.973,.123,iron)
		box(i*5.,1.071,12.478,3.718,.132,.157,zinc)
	for s in [-1.,1.]:
		for z in [22.,46.]:mast(Vector3(28.84*s,.0,z))
		for z in [-34.,-71.]:mast(Vector3(66.04*s,.0,z))
	for x in [53.,116.,181.]:mast(Vector3(x,.0,26.43))
	for row in STANDS:
		var id=row[2]
		p.prop(id,Vector3(row[0]-BASE.x,.056,row[1]-BASE.z),preload("res://park_skin.gd").PROFILE[id][0],row[3]+(PI*.5 if id=="car" else .0))
	# The long connection to the reserve is signposted from both sides.
	for a in [Vector3(21.,.0,15.5),Vector3(73.,0.,15.157),Vector3(162.6,.0,15.12)]:
		for dx in [-1.045,1.045]:p.box(a+Y*1.39+X*dx,Vector3(.078,2.78,.085),iron)
		p.box(a+Y*2.411,Vector3(2.907,.753,.131),slate)
		p.sign_text("СКЛАД  12    >",a+Y*2.449+Z*.091,.286)
	for x in [-9.32,9.32]:
		box(x,1.688,72.31,.092,3.425,.116,iron)
		box(x,2.494,72.31,5.015,1.334,.132,slate)
		p.sign_text("АЭРОПОРТ",Vector3(x,2.547,72.397),.544)

func mast(base):
	p.tube(base+Y*.54,.249,1.057,slab,true)
	p.tube(base+Y*4.828,.088,9.67,iron)
	p.box(base+Y*9.619,Vector3(3.276,.105,.142),iron)
	for s in [-1.,1.]:
		p.box(base+Y*9.568+X*(1.365*s),Vector3(.87,.175,.421),zinc)
		p.box(base+Y*9.456+X*(1.365*s),Vector3(.808,.088,.397),glow)
	p.lamp(base+Y*9.179,"f6d59e",15.,5.2)

func hangar():
	# Barrel vault with open north doors, exposed ribs and heavy running rails.
	var centre=Vector3(-134.5,6.88,-5.5)
	for sx in [-1.,1.]:
		var x=centre.x+sx*27.49
		box(x,3.499,-5.5,.48,6.944,39.,strip,"metal")
		box(x,.566,-5.5,.684,1.12,39.12,slab)
		box(x,6.872,-5.5,.762,.584,39.226,zinc)
		box(centre.x+sx*23.662,4.345,-25.2,7.702,8.646,.438,olive,"metal")
		box(centre.x+sx*21.86,4.318,-25.522,7.869,8.523,.138,zinc,"metal")
		box(centre.x+sx*18.018,4.418,-25.637,.227,8.43,.144,rust)
		p.sign_text("06",Vector3(centre.x+sx*21.7,5.53,-25.622),2.53,"313c44",PI)
	box(centre.x,4.39,13.719,55.,8.697,.423,strip,"metal")
	box(centre.x,8.749,-25.198,55.406,.711,.738,iron,"metal")
	for j in 16:
		var left=-PI*.5+PI*j/16.
		var right=left+PI/16.
		var a=centre+Vector3(sin(left)*27.84,cos(left)*7.45,0.)
		var b=centre+Vector3(sin(right)*27.84,cos(right)*7.45,0.)
		var mid=a.lerp(b,.5)
		var axes=Basis(Z,atan2(b.y-a.y,b.x-a.x))
		var size=Vector3(a.distance_to(b)+.056,.275,40.189)
		p.bucket(strip if j%2 else slate).append(Transform3D(axes.scaled_local(size),mid))
		p.block(mid,size,"metal",axes)
		if j>2 and j<13:
			p.bucket(frost).append(Transform3D(axes.scaled_local(size*Vector3(1.,.5,1.)),mid+Y*.211))
		for s in [-1.,1.]:
			var h=maxf(.1,minf(a.y,b.y)-8.565)
			box(mid.x,8.554+h*.5,-5.5+19.33*s,b.x-a.x+.038,h,.184,olive)
			if j>2 and j<13:
				p.bucket(olive).append(Transform3D(axes.scaled_local(Vector3(size.x,2.076,.224)),mid+Vector3(0,-.917,19.34*s)))
			p.strut(a+Z*19.836*s,b+Z*19.836*s,.286,zinc)
		for k in 7:
			var dz=Z*(k*6.193-18.579)-Y*.146
			p.strut(a+dz,b+dz,.179,iron)
			p.strut(a+dz,b+dz-Y*.736,.087,iron)
			p.strut(a+dz-Y*.736,b+dz-Y*.736,.083,iron)
	for i in 7:
		var z=-24.08+i*6.192
		box(centre.x,8.44,z,55.024,.257,.23,iron)
		if i%2:p.lamp(Vector3(centre.x,8.16,z),"dfdbc3",20.,4.16)
		for s in [-1.,1.]:
			var x=centre.x+26.988*s
			box(x,3.44,z,.294,6.84,.35,zinc,"metal")
			p.strut(Vector3(x,5.479,z),Vector3(x-s*5.927,8.44,z),.244,iron)
			box(centre.x+10.43*s,8.23,z,2.41,.173,.527,glow)
	for i in 4:
		p.prop("Cargo_1_close",Vector3(-155.07+12.02*i,.047,7.447),2.441,PI*.5)
		for j in 4:
			var at=Vector3(-158.04+i*12.141+2.069*j,.054,-.14)
			p.prop("Box_wood",at,1.07+.25*sin(j+i),.074*j)
	# A maintenance station at the east door with two real hand tools.
	box(-115.,.856,-17.838,2.774,.124,1.017,bark,"wood")
	box(-115.,.459,-18.159,2.61,.717,.233,iron,"metal")
	for x in [-116.23,-113.77]:
		for z in [-18.22,-17.43]:box(x,.446,z,.111,.81,.105,slate)
	box(-115.,1.441,-18.301,2.64,1.084,.154,slate,"metal")
	for i in 9:box(-116.+i*.251,1.84,-18.16,.057,.111,.141,trim)
	box(-115.,1.985,-18.18,2.67,.053,.076,glow)
	var light=OmniLight3D.new()
	p.add_child(light)
	light.position=Vector3(-115.,2.309,-17.809)
	light.omni_range=4.49;light.light_color=Color("ffe1a2");light.light_energy=1.18
	for j in 4:
		p.prop("Palet_stack",Vector3(-110.,.057,-19.0+3.582*j),1.151,sin(j)*.175)
		p.prop("Barrel_1",Vector3(-157.22,.049,-17.45+1.054*j),.945,.12*j)

func plane(pos,angle,damaged):
	var bay=Props.new()
	p.add_child(bay)
	bay.position=pos;bay.rotation.y=angle;bay.setup(p.zone)
	bay.add_child(preload("res://air_bridge.gd").new().construct(p.zone,damaged))
	bay.block(Vector3(0,1.819,5.334),Vector3(2.94,.126,6.18))
	bay.block(Vector3(0,4.545,5.334),Vector3(2.94,.155,6.272))
	bay.block(Vector3(0,3.111,3.157),Vector3(2.472,2.614,1.314))
	if not damaged:
		bay.box(Vector3(.856,2.114,5.518),Vector3(.608,.464,1.443),olive,"metal")
		for dz in [-.692,.692]:
			bay.box(Vector3(.852,2.114,5.518+dz),Vector3(.621,.479,.041),iron)
	bay.block(Vector3(-.948,2.286,5.478),Vector3(.53,.934,5.426))
	bay.block(Vector3(0,.944,11.453),Vector3(2.187,.126,6.46),"metal",Basis(X,.2869))
	bay.block(Vector3(0.,3.546,-2.963),Vector3(3.803,4.016,11.899))
	bay.block(Vector3(0.,3.241,-9.864),Vector3(3.194,3.196,2.161))
	bay.block(Vector3(0.,2.936,-11.561),Vector3(2.368,1.864,1.364))
	bay.block(Vector3(0.,1.041,-8.572),Vector3(1.148,2.122,1.053))
	bay.block(Vector3(.0,5.409,-1.54),Vector3(34.72,.831,4.114))
	bay.block(Vector3(.0,5.714,12.61),Vector3(12.24,.43,2.164))
	bay.block(Vector3(.0,7.393,12.61),Vector3(.441,4.864,3.764))
	for s in [-1.,1.]:
		bay.block(Vector3(1.537*s,3.208,5.492),Vector3(.697,2.824,5.803))
		bay.block(Vector3(1.93*s,1.111,.994),Vector3(1.419,2.202,2.124))
		bay.block(Vector3(5.42*s,4.013,-2.555),Vector3(2.233,2.117,5.928))
		if not damaged or s>0.:
			for i in 2:
				var r=i*PI*.5+(.602 if s>0. else .221)
				bay.block(Vector3(5.414*s,3.994,-5.843),Vector3(.334,4.793,.202),"metal",Basis(Z,r))
		for j in 2:
			bay.box(Vector3(1.964*s,.084,-.041+j*1.991),Vector3(1.117,.141,.261),ochre)
	for k in 2:
		var l=OmniLight3D.new()
		bay.add_child(l)
		l.position=Vector3(.0,4.118,4.211+3.1*k)
		l.light_color=Color("f3d1a4") if not damaged else Color("ad5141")
		l.light_energy=1.13 if not damaged else .42
		l.omni_range=4.39
	bay.finish()

func streamer():
	var org=Vector3(-63.,.0,-67.)
	for j in 8:p.tube(org+Y*(j+.5),.116,.999,trim if j%2==0 else rust)
	p.tube(org+Y*.571,.337,1.157,slab,true)
	p.tube(org+Y*8.123,.131,.184,beacon_red)
	for j in 6:
		var inst=MeshInstance3D.new()
		var sleeve=CylinderMesh.new()
		sleeve.top_radius=.512-j*.051
		sleeve.bottom_radius=.461-j*.051
		sleeve.height=.69;sleeve.radial_segments=9;sleeve.rings=0
		sleeve.cap_top=false;sleeve.cap_bottom=false
		inst.mesh=sleeve
		inst.material_override=(rust if j%2==0 else trim).duplicate()
		inst.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		p.add_child(inst);ribbon.append(inst)
	flasher=Props.new()
	p.add_child(flasher);flasher.setup(p.zone)
	flasher.position=Vector3(42.,21.717,-1.419)
	flasher.box(Vector3.ZERO,Vector3(2.334,1.12,1.055),iron)
	for s in [-1.,1.]:
		flasher.tube(X*(1.176*s),.51,.251,glow if s>0. else beacon_red,false,X)
	flasher.tube(Vector3(.0,.82,.0),.17,.34,beacon_red)
	flasher.finish()
	pose(.45)

func pose(cloud):
	flasher.rotation.y=fmod(age*.838,TAU)
	var tip=Vector3(-63.,7.621,-67.)
	var wind=.371+.49*cloud+.096*sin(age*1.39)+.111*cos(.77*age)
	var angle=-.761+.322*sin(age*.632)+.084*sin(age*1.369)
	for j in ribbon.size():
		var elevation=(wind-1.)*(.51+.189*j)+.12*sin(age*4.11-j)
		var dir=X.rotated(Z,elevation).rotated(Y,angle+.066*cos(age*2.344-j*.723))
		ribbon[j].transform=Transform3D(Basis(Quaternion(-Y,dir)),tip+dir*.311)
		tip+=dir*.622

func tick(g,dt):
	if not p or g.frozen:return
	age+=dt
	pose(g.zone.shift.overcast)
