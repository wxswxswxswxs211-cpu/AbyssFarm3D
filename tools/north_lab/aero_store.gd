extends "res://coast_sites.gd"
# The emergency depot at the south end of the apron. Each case is a
# physical table. Stock belongs to the ordinary inventory and outlives it.
const Line=preload("res://fireline.gd")
const CENTRE=Vector3(2950.,4.,735.)
const DRY=Rect2(2941.6,728.5,16.8,13.3)
const DOOR=Vector3(2950.,4.07,743.18)
const WHITE="dddbc2"
var moss
var edge
var steel
var ceiling
var cold
var red
var gypsum
var canvas
var felt
var pine
var rows=[]
func stream(g,pos):
	var dist=pos.distance_to(Vector2(CENTRE.x,CENTRE.z))
	if dist>620. and is_instance_valid(p):
		p.free()
		p=null
		rows.clear()
	if dist>=542. or is_instance_valid(p):return
	p=Props.new()
	p.name="Reserve_12"
	g.zone.add_child(p)
	p.position=CENTRE;p.setup(g.zone)
	var z=g.zone
	palette(z,2)
	moss=z.surf("59634d","steel")
	steel=z.surf("545e63","steel")
	edge=z.surf("7e886c","steel")
	ceiling=z.surf("777e80","steel")
	cold=z.surf("d8e1d9","",true)
	red=z.surf("803f35","steel")
	canvas=z.surf("9f945f","cloth")
	felt=z.surf("767964","cloth")
	pine=z.surf("887154","wood")
	gypsum=z.surf("a59d85","plaster")
	shed()
	var n=0
	for key in Line.RIG:
		var a=Line.post(key)-CENTRE
		cargo(a,[iron,moss,steel][n],"0"+str(1+n))
		rows.append(a);n+=1
	cabinet()
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,pos):
	if is_instance_valid(p) and (pos-DRY.get_center()).length_squared()<30000.:bounds.append(DRY)

func shed():
	box(0,-.058,0,17.,.226,13.7,slab,"concrete")
	box(0,2.23,-6.6,16.9,4.64,.22,gypsum,"concrete")
	box(0,1.03,-6.45,16.9,2.16,.115,slate)
	box(0,2.107,-6.38,16.9,.058,.055,trim)
	for s in [-1.,1.]:
		box(s*8.36,1.16,0,.29,2.55,13.38,slab,"concrete")
		box(s*8.24,.914,0,.13,1.855,13.38,slate)
		box(s*8.33,3.42,-.04,.06,1.87,13.3,window,"metal")
		for y in [2.47,3.38,4.28]:box(s*8.33,y,0,.212,.085,13.46,steel)
		for i in 14:
			var z=-6.47+i
			box(s*8.33,3.36,z,.186,.044,.048,iron)
			box(s*8.33,3.36,z,.114,1.85,.067,steel)
			if (i+int(s))%5==0:
				box(s*8.178,3.15,z+.47,.046,1.27,1.096,bark)
				for a in [-1.,1.]:p.strut(Vector3(s*8.15,3.15+a*.5,z),Vector3(s*8.15,3.15-a*.5,z+1.),.06,iron)
		box(5.41*s,2.12,6.6,6.1,4.49,.272,brick,"concrete")
		box(5.44*s,1.006,6.745,6.01,2.021,.098,slate)
		box(5.44*s,1.965,6.85,6.08,.114,.12,trim)
		box(2.41*s,1.96,6.6,.26,4.14,.4,iron)
		box(3.611*s,1.99,6.973,3.37,3.922,.211,steel,"metal")
		for j in 11:box(s*(2.068+.301*j),2.,7.1,.052,3.89,.143,iron)
		for y in [.38,1.79,3.55]:box(3.603*s,y,7.16,3.34,.12,.07,trim if y==1.79 else steel)
		p.strut(Vector3(2.02*s,.414,7.22),Vector3(5.145*s,3.52,7.22),.102,iron)
		p.sign_text("12",Vector3(3.716*s,2.48,7.244),.707,WHITE)
		box(6.88*s,2.55,6.82,1.06,.52,.125,ink)
		p.sign_text("Б - 04",Vector3(6.88*s,2.57,6.892),.201,"ddb35f")
		for z in [7.95,10.34]:
			p.tube(Vector3(3.11*s,.459,z),.116,.89,iron,true)
			for h in [.35,.63,.86]:p.tube(Vector3(3.11*s,h,z),.119,.087,ochre)
	# Pitched corrugated roof and continuous rafters, with visible returns.
	box(0,4.234,6.693,17.12,.518,.47,steel,"metal")
	box(0,4.02,6.873,12.12,.138,.229,ink)
	for z in [-6.337,-3.255,0.,3.255,6.337]:
		box(0,4.243,z,16.625,.143,.146,steel)
		for s in [-1.,1.]:
			box(s*8.082,2.256,z,.212,4.47,.192,steel,"metal")
			p.strut(Vector3(s*8.31,4.367,z),Vector3(0,6.573,z),.179,iron)
			p.strut(Vector3(s*8.028,3.451,z),Vector3(s*5.861,4.929,z),.097,iron)
			for j in 3:
				var a=2.106*j
				p.strut(Vector3(s*a,4.291,z),Vector3(s*(a+2.106),6.506-(a+2.106)*.258,z),.068,iron)
		box(0,5.407,z,.094,2.182,.172,steel)
	for s in [-1.,1.]:
		var axes=Basis(Vector3.BACK,-s*.261)
		var top=Vector3(4.276*s,5.567,0)
		p.bucket(ceiling).append(Transform3D(axes.scaled_local(Vector3(9.068,.2,14.29)),top))
		p.block(top,Vector3(9.068,.2,14.29),"metal",axes)
		p.bucket(frost).append(Transform3D(axes.scaled_local(Vector3(9.109,.067,14.32)),top+Vector3.UP*.129))
		for j in 13:
			var x=.335+j*.701
			box(x*s,6.852-.267*x,0,.091,.119,14.293,steel)
		for z in [-7.132,7.132]:
			p.strut(Vector3(s*8.694,4.39,z),Vector3(0,6.72,z),.173,steel)
	for k in range(-16,17):
		var x=k*.512
		var h=2.306-absf(x)*.267
		for z in [-6.6,6.6]:box(x,4.42+h*.5,z,.51,h,.164,slate)
	box(0,5.28,6.844,5.915,.932,.178,ink)
	p.sign_text("СКЛАД   •   12",Vector3(0,5.3,6.961),.504,WHITE)
	for z in [-2.85,2.89]:
		for x in [-4.36,2.82]:
			box(x,4.071,z,1.7,.144,.351,ink)
			box(x,3.988,z,1.492,.042,.19,cold)
			task_light(Vector3(x,3.813,z),Color("e9ecd9"),6.27,2.59)
	# Floor stripes lead to a clear central aisle.
	for s in [-1.,1.]:
		for j in 8:box(1.47*s,.061,5.53-j*1.55,.077,.009,1.018,trim)
	for i in 11:box(0,.061,5.216-i*1.046,16.1,.004,.021,iron)
	p.lamp(Vector3(0,3.68,6.),Color("ffd6a3"),7.1,1.53)

func task_light(at,tint,reach,level):
	var lamp=OmniLight3D.new()
	p.add_child(lamp)
	lamp.position=at
	lamp.light_color=tint
	lamp.omni_range=reach;lamp.light_energy=level
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=24.;lamp.distance_fade_length=18.

func cargo(a,tone,number):
	p.box(a+Vector3(0,.382,0),Vector3(1.945,.648,.916),tone)
	p.block(a+Vector3(0,.425,0),Vector3(1.985,.744,.939),"metal")
	p.box(a+Vector3(0,.728,0),Vector3(1.996,.106,.959),edge)
	p.box(a+Vector3(0,.787,0),Vector3(1.926,.02,.902),felt)
	p.box(a+Vector3(-.161,.797,0),Vector3(1.491,.004,.565),canvas if tone!=steel else gypsum)
	for j in [-1.,1.]:
		p.box(a+Vector3(j*.813,.8,0),Vector3(.019,.005,.736),pine)
		p.box(a+Vector3(0,.8,j*.338),Vector3(1.768,.005,.019),pine)
	p.box(a+Vector3(-.616,.802,-.221),Vector3(.322,.004,.062),trim)
	for j in 11:p.box(a+Vector3(-.716+.016*j,.805,-.223),Vector3(.004+j%3*.003,.002,.044),steel)
	for dx in [-.886,.886]:
		p.box(a+Vector3(dx,.379,0),Vector3(.075,.646,.95),iron)
		p.box(a+Vector3(dx,.742,0),Vector3(.084,.098,.984),steel)
		for dz in [-.436,.436]:
			p.box(a+Vector3(dx,.38,dz),Vector3(.124,.645,.104),steel)
	for s in [-1.,1.]:
		for j in range(4):p.box(a+Vector3(0,.213+j*.106,s*.465),Vector3(1.492,.049,.031),moss if tone==iron else iron)
		p.box(a+Vector3(0,.404,s*.492),Vector3(.66,.316,.026),ink)
		p.sign_text("Р - "+number,a+Vector3(0,.401,s*.51),.132,WHITE,0. if s>0 else PI)
		for x in [-.682,.682]:
			p.box(a+Vector3(x,.63,s*.484),Vector3(.105,.262,.031),steel)
			p.box(a+Vector3(x,.671,s*.506),Vector3(.098,.103,.023),trim)
			p.box(a+Vector3(x,.671,s*.525),Vector3(.073,.056,.021),iron)
	# An open lid faces the aisle with a fitted rear cushion.
	p.box(a+Vector3(0,1.214,-.502),Vector3(1.982,.962,.092),tone)
	p.box(a+Vector3(0,1.225,-.451),Vector3(1.84,.84,.035),felt)
	for i in range(8):
		p.box(a+Vector3(.812-i*.229,1.107,-.423),Vector3(.025,.418,.019),tone)
	p.box(a+Vector3(0,1.7,-.4),Vector3(1.414,.046,.209),steel)
	p.box(a+Vector3(0,1.665,-.34),Vector3(1.31,.023,.053),cold)
	task_light(a+Vector3(.026,1.621,-.13),Color("ffecc9"),1.63,1.649)
	p.block(a+Vector3(0,1.218,-.491),Vector3(1.96,.946,.115),"metal")
	for x in [-.826,.826]:
		p.strut(a+Vector3(x,.771,-.208),a+Vector3(x,1.214,-.446),.021,steel)
	for x in [-.49,.115,.648]:p.box(a+Vector3(x,1.253,-.411),Vector3(.056,.693,.024),tone)
	p.sign_text("РЕЗЕРВ     "+number,a+Vector3(0,1.399,-.381),.092,"adad90")

func cabinet():
	for j in 4:
		var x=[-6.42,-3.282,3.238,6.296][j]
		for z in [-5.877,-5.221]:
			for s in [-1.,1.]:box(x+1.21*s,1.419,z,.097,2.718,.098,steel)
		for h in [.255,.972,1.689,2.407]:
			box(x,h,-5.548,2.498,.063,.744,iron)
			for i in 3:
				if (i+int(h*8)+j)%4==0:continue
				var mat=[moss,slate,bark][(i+j)%3]
				box(x+(i-1)*.766,h+.283,-5.571,.695,.503,.554,mat)
				box(x+(i-1)*.766,h+.278,-5.286,.267,.103,.028,trim)
				box(x+(i-1)*.766,h+.414,-5.276,.717,.059,.041,iron)
		p.block(Vector3(x,1.341,-5.57),Vector3(2.53,2.67,.843),"metal")
	# Manifest table, two transit skids and an unspooled strap.
	for sign_ in [-1.,1.]:
		var at=Vector3(sign_*6.695,0,-1.926)
		for z in [-.51,0.,.51]:p.box(at+Vector3(0,.134,z),Vector3(1.481,.121,.136),pine)
		for j in 7:p.box(at+Vector3(.636-j*.214,.227,0),Vector3(.182,.079,1.342),bark)
		p.block(at+Vector3(0,.183,0),Vector3(1.475,.195,1.315),"wood")
		for tier in (2 if sign_>0 else 3):
			for j in [0,1]:
				if tier==2 and j:continue
				var base=at+Vector3(j*.689-.344,.504+tier*.482,-.004)
				p.box(base,Vector3(.669,.463,1.206),[pine,moss,canvas][(tier+j)%3])
				for z in [-.417,.417]:p.box(base+Vector3(0,0,z),Vector3(.677,.472,.049),iron)
				p.box(base+Vector3(.158,.002,.612),Vector3(.198,.115,.009),trim)
				p.block(base,Vector3(.675,.461,1.214),"wood")
	for i in range(9):
		var a=Vector3(-6.7+.354*i,.067,1.6+sin(i*.81)*.423)
		box(a.x,a.y,a.z,.41,.011,.055,ochre,"",-.71*cos((i+.5)*.81))
	for i in 7:
		var a=Vector3(4.49+.212*i,.067+.0008*i,2.983+.36*cos(i*2.3))
		box(a.x,a.y,a.z,.202,.003,.286,pearl if i%3 else trim,"",i*2.247)
	# Small enamel numbered bays and the still-live breaker board.
	for s in [-1.,1.]:
		box(4.67*s,3.365,-6.35,3.735,.674,.119,moss)
		p.sign_text("ГРУЗ   •   01" if s<0 else "ГРУЗ   •   02",Vector3(4.67*s,3.411,-6.274),.306,WHITE)
	box(0.,1.48,-6.325,1.235,1.122,.121,steel)
	box(0.,1.48,-6.255,1.119,.985,.039,ink)
	for i in range(5):
		box(i*.191-.383,1.356,-6.223,.087,.338,.057,iron)
		box(i*.191-.383,1.519 if i%3 else 1.227,-6.161,.109,.093,.086,trim)
		box(i*.191-.383,1.771,-6.194,.132,.057,.015,bulb if i%3 else red)
	for j in 3:
		var at=Vector3(7.-.514*(j%2),.505,3.01+1.211*j)
		p.tube(at,.348,.938,iron if j%2 else red,true)
		for y in [-.443,-.201,.201,.443]:p.tube(at+Vector3.UP*y,.362,.031,steel)
		p.tube(at+Vector3(.178,.475,.115),.066,.04,ink)
