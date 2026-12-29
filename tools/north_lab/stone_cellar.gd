extends "res://coast_sites.gd"
# The cellar is genuinely below the grade. The stairwell occupies the only
# hole in a four-piece ground slab with the same dimensions as the survey cut.
const A=Vector3(-4150.,16.,3960.)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const PLOW=Rect2(-4170.,3940.,40.,40.)
const VAULT=Rect2(-4155.6,3955.6,11.2,14.)
const SHED=Rect2(-4158.13,3987.75,16.26,12.5)
const STAIR=Rect2(-4151.24,3969.6,2.48,4.8)
const COVER=Rect2(-4152.24,3969.153,4.48,6.682)
const SEATS=[A+Vector3(-5.216,.565,41.361),A+Vector3(-4.06,.565,41.361),A+Vector3(5.046,.565,41.361),A+Vector3(6.184,.565,41.361)]
const LO=-2.658
const STORE=Rect2(-4162.574,3969.527,6.51,4.58)
const STOCK={
	"fruit0_grocer":["fruit00",A+Vector3(-3.204,.996,36.547)],
	"fruit1_grocer":["fruit10",A+Vector3(-2.393,.996,36.519)],
	"paring_farm":["paring",A+Vector3(3.15,1.056,33.3)],
	"pet_farm":["pet",A+Vector3(5.53,1.056,33.207)],
	"opener_farm":["opener",A+Vector3(-3.985,.977,30.594)],
	"can_c_farm":["can_c",A+Vector3(-2.858,.977,30.523)],
	"can_a_root":["can_a",A+Vector3(3.485,LO+.994,6.466)],
	"can_b_root":["can_b",A+Vector3(2.543,LO+.994,6.511)],
	"cleaver_root":["cleaver",A+Vector3(-3.197,LO+.895,-1.568)],
	"pet_root":["pet",A+Vector3(-2.2,LO+.895,-1.521)]
}
var timber
var cold
var charred
var yellow
var galvanic
var reed
var dust
var blue
var shade
var soil
var racks
var greens
var shoots
var figures

static func grade(x,z,h):
	# The survey mesh and its collider both use the same 10 m samples.
	if absf(x-A.x)>20. or absf(z-A.z)>20.:return h
	return lerpf(A.y-3.28,h,clampf((maxf(absf(x-A.x),absf(z-A.z))-10.)*.1,.0,1.))

func open(f):
	p=Props.new()
	p.name="Granary"
	f.p.add_child(p)
	p.position=A-f.OFFSET
	var z=f.p.zone
	p.setup(z)
	palette(z,2)
	timber=z.surf("805737","wood")
	cold=z.surf("8c8780","limestone")
	charred=z.surf("433729","wood")
	yellow=z.surf("c4a06e","wood")
	galvanic=z.surf("8b9894","zinc")
	reed=z.surf("7c8c68","wood")
	dust=z.surf("b5afa1","lime")
	blue=z.surf("486672","enamel")
	shade=z.surf("37312f","slip")
	soil=z.surf("948969","thresh")
	racks=z.surf("65483a","veneer")
	terrace()
	cellar()
	trade()
	monument()
	counters()
	greens=z.surf("789053","lime").duplicate()
	drying_yard()
	p.finish()
	for row in p.get_children():
		if row is MultiMeshInstance3D and row.material_override==greens:
			shoots=row;break
	season(z.shift.season)

func season(which):
	if not is_instance_valid(shoots):return
	shoots.visible=which!=3
	greens.albedo_color=Color(["889e56","65783d","ad723f","967564"][which])

func roofs(bounds,at,player):
	if not is_instance_valid(p):return
	if SHED.grow(135.).has_point(at):
		bounds.append(STORE)
		bounds.append(SHED)
		bounds.append(COVER)
		bounds.append(Rect2(-4158.46,4000.25,16.92,3.61))
		if player.y<A.y-.15:bounds.append(VAULT)

func shelter(at:Vector3):
	if not is_instance_valid(p):return false
	var plane=Vector2(at.x,at.z)
	if VAULT.has_point(plane) and at.y<A.y-.137:return true
	if at.y>=A.y+3.19:return false
	return STORE.has_point(plane) or SHED.has_point(plane) or COVER.has_point(plane) or Rect2(-4158.46,4000.25,16.92,3.61).has_point(plane)

func bench(foot):
	if not is_instance_valid(p):return null
	var nearest=null
	var dx=1.184
	for seat in SEATS:
		var delta=foot-seat
		if delta.z>.36 and delta.z<1.72 and absf(delta.x)<dx:
			dx=absf(delta.x);nearest=seat
	return nearest

func desk(at,length,depth,finish):
	p.box(at-Y*.041,Vector3(length,.066,depth),finish,"wood")
	var floor=LO if at.y<.0 else .09
	var h=at.y-floor-.071
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var pt=at+X*side*(length*.5-.107)+Z*end*(depth*.5-.088)
			p.box(pt-Y*(.071+h*.5),Vector3(.108,h,.109),timber,"wood")
		p.box(at+Z*side*(depth*.5-.1)-Y*.137,Vector3(length-.146,.157,.065),charred)

func join(spot,axis,other,length,width,depth,mat):
	p.bucket(mat).append(Transform3D(Basis(axis,other,axis.cross(other)).scaled_local(Vector3(length,width,depth)),spot))

func end_roof(at,span,rise,length,mat):
	var slant=Vector2(span,rise).length()
	var tangent=Vector3(span,-rise,0.).normalized()
	for s in [-1.,1.]:
		var axis=Vector3(tangent.x*s,tangent.y,0.)
		var outward=Vector3(-tangent.y*s,tangent.x,0.)
		var mid=at+axis*slant*.5
		join(mid,axis,outward,slant+.039,.136,length,mat)
		join(mid+outward*.091,axis,outward,slant-.045,.089,length-.018,frost)
		for z in [-1.,1.]:
			join(mid+Z*z*(length*.5+.022),axis,outward,slant+.14,.206,.124,charred)
		for j in 7:
			var q=at+Z*(j/6.-.5)*(length-.25)
			p.strut(q-Y*.196,q+axis*slant-Y*.196,.124,timber)
	p.box(at+Y*.073,Vector3(.231,.162,length+.335),iron)
	p.box(at+Y*.183,Vector3(.237,.075,length+.344),frost)

func terrace():
	for item in [[.0,-5.2,40.,29.6],[-10.62,12.,18.76,4.8],[10.62,12.,18.76,4.8],[.0,17.2,40.,5.6]]:
		var x=item[0];var z=item[1];var w=item[2];var d=item[3]
		box(x,-.063,z,w,.197,d,soil,"earth")
		box(x,.044,z,w-.008,.033,d-.008,frost)
	# Recessed stone curb, stair canopy and a raised drainage hood.
	for s in [-1.,1.]:
		box(1.427*s,-1.075,12.,.374,3.2,4.82,brick,"stone")
		box(1.424*s,.555,12.,.464,.138,4.841,slab,"stone")
		for i in 4:
			box(1.428*s,1.52,9.66+i*1.5,.186,2.687,.183,timber,"wood")
			box(1.425*s,1.937,9.66+i*1.5,.211,.131,.2,iron)
		box(1.438*s,2.504,12.,.214,.263,5.719,charred)
		box(1.335*s,1.265,11.957,.102,.113,4.662,bark,"wood")
		p.strut(Vector3(1.128*s,-1.57,9.563),Vector3(1.128*s,1.012,14.117),.098,bark)
	end_roof(Vector3(.0,3.466,12.36),2.239,1.173,6.96,p.zone.surf("815042","roof"))
	for j in 11:
		var w=3.11-.266*j
		box(.0,2.648+j*.074,14.381,w,.079,.114,timber)
		box(.0,2.648+j*.074,9.448,w,.079,.115,timber)
	box(.0,2.559,14.496,3.298,.477,.167,reed)
	p.sign_text("ПОГРЕБ",Vector3(.0,2.532,14.591),.39)
	box(.0,2.241,14.132,.528,.093,.214,bulb)
	p.lamp(Vector3(.0,2.112,14.172),"ffcd8d",5.836,3.2)
	for j in 16:
		var z=14.25-.30*j
		var top=.0355-(j+1)*(.0355-LO)/16.
		var h=top+3.
		box(.0,top-h*.5,z,2.479,h,.299,slab if j%3 else cold,"stone")
		box(.0,top-.034,z+.151,2.404,.051,.011,dust)
	# The cutoff beneath the steps meets the soil at the upper landing.
	box(.0,-1.489,14.471,2.474,2.937,.134,brick,"stone")
	for i in [-1.,1.]:
		var pt=Vector3(i*3.92,.479,-2.36)
		p.box(pt,Vector3(1.077,1.156,1.282),brick,"stone")
		p.box(pt+Y*.59,Vector3(1.252,.092,1.425),slab)
		p.box(pt+Y*.67,Vector3(1.255,.082,1.428),frost)
		for j in 4:
			p.box(pt+Z*.641+Y*(.164*j-.121),Vector3(.751,.087,.047),ink)

func cellar():
	box(.0,LO-.118,2.44,11.48,.236,14.36,p.zone.surf("989086","flags"),"stone")
	for side in [-1.,1.]:
		box(side*5.59,LO+1.238,2.46,.357,2.723,14.282,brick,"stone")
		box(side*3.507,LO+1.222,9.421,4.534,2.657,.336,brick,"stone")
		box(side*1.338,LO+1.221,9.21,.275,2.669,.305,cold,"stone")
		for j in 12:
			box(side*1.325,LO+.105+.208*j,9.162,.272,.205,.265,slab if j%3 else cold)
	box(.0,LO+1.247,-4.522,11.368,2.717,.374,brick,"stone")
	# Spring line carried by short brick piers. The crown leaves a clear
	# walking height of over 2.1 m from the stair through the central aisle.
	for z in [-3.6,.3,4.287,8.593]:
		for side in [-1.,1.]:
			var pier=side*2.023
			box(pier,LO+.889,z,.369,1.921,.536,brick,"stone")
			for h in [.204,1.673]:
				box(pier,LO+h,z,.501,.231,.633,cold,"stone")
			for k in 8:
				var t=k*.122+.059
				var a=Vector3(2.031*cos(t*1.61)*side,.683*sin(t*1.61),.0)
				var tangent=Vector3(-2.031*sin(t*1.61)*side,.683*cos(t*1.61),.0)
				var extent=tangent.length()*.2
				tangent=tangent.normalized()
				join(Vector3(0.,LO+1.794,z)+a,tangent,Vector3(-tangent.y*side,tangent.x*side,.0),extent,.265,.366,slab if k%4 else cold)
			box(3.785*side,LO+2.197,z,3.226,.28,.308,charred)
	for i in 2:
		var z=2.31+4.13*i
		box(.0,-.288,z,5.937,.041,.046,iron)
		box(.0,-.409,z,.257,.288,.224,ink)
		box(.0,-.6,z,.314,.193,.198,bulb)
		box(.0,-.703,z,.338,.035,.243,iron)
		for j in 5:box(j*.067-.134,-.6,z+.105,.021,.235,.019,iron)
		var light=OmniLight3D.new()
		p.add_child(light)
		light.position=Vector3(.0,-.891,z)
		light.omni_range=5.594;light.light_energy=2.51 if i else 3.32
		light.light_color=Color("ffd3a0")
		light.distance_fade_enabled=true
		light.distance_fade_begin=18.
		light.distance_fade_length=9.
	desk(Vector3(3.401,LO+.997,6.39),2.613,.881,timber)
	desk(Vector3(-3.216,LO+.897,-1.586),2.648,.793,bark)
	for side in [-1.,1.]:
		for k in 3:
			var z=6.-3.96*k
			var x=side*4.932
			for offset in [-1.,1.]:
				for sx in [-1.,1.]:
					box(x+.335*sx,LO+1.,z+offset*1.526,.072,2.112,.072,charred,"wood")
			for h in [.237,.862,1.459,2.006]:
				box(x,LO+h,z,.772,.085,3.22,timber,"wood")
			for j in 3:
				for h in 3:
					if (k+h*2+int(side)+j)%5<=1:continue
					basket(Vector3(x,LO+[.289,.911,1.505][h],z-1.+j),.74)
	for j in 6:
		var q=Vector3(-4.01+j*1.436,LO,-3.53)
		if j in [1,2,5]:
			p.prop("Barrel_1",q,1.04,.61*j)
		else:
			p.prop("Box_wood",q,.947,.08*j)
			basket(q+Y*.958,.818)
	for j in 2:
		var at=Vector3(-3.627+.337*j,LO,5.448+j*1.344)
		p.prop("Box_wood",at,1.096,.287+j*.436)
		if j:p.prop("Box",at+Y*1.097,.486,-.334)
	# Sacks on dunnage near the dry side. Free aisle along the entire vault.
	for j in range(-2,3):
		box(3.42,LO+.078,2.244+j*.211,1.785,.141,.206,bark)
	p.block(Vector3(3.42,LO+.076,2.244),Vector3(1.799,.152,1.057),"wood")
	for i in 4:
		var y=.158 if i<3 else .509
		var m=Vector3(2.895+i*.516 if i<3 else 3.265,LO+y,2.144)
		p.prop("Bags_1",m,.356,.22*i)
	p.sign_text("1936",Vector3(0.,LO+1.543,-4.325),.462,"c7b798")
	box(.0,LO+1.876,-4.216,1.472,.062,.216,charred)
	box(.0,LO+1.914,-4.118,.39,.079,.056,bulb)

func basket(base,width):
	var depth=.564*width
	var span=.716*width
	p.box(base+Y*.028,Vector3(span,.054,depth),timber)
	for s in [-1.,1.]:
		for j in 3:
			var q=base+Y*(.069+.119*j)*width
			p.box(q+X*(span*.5-.022)*s,Vector3(.042,.093*width,depth),bark if j!=1 else timber)
			p.box(q+Z*depth*.5*s,Vector3(span,.09*width,.036),yellow if j==2 else bark)
		for z in [-1.,1.]:
			p.box(base+X*(span*.5-.067)*s+Z*(depth*.5-.031)*z+Y*.176*width,Vector3(.057,.377*width,.052),charred)
	p.box(base+Y*.069*width,Vector3(span-.079,.091,depth-.032),charred)

func trade():
	# Open front and rear entrances. A sheltered stall on one side,
	# trimming board and wash stand beside the service entrance on the other.
	box(.0,-.014,34.,16.32,.208,12.633,bark,"wood")
	box(.0,-.016,42.15,16.92,.197,3.609,timber,"wood")
	box(.0,3.317,34.,16.267,.179,12.564,timber,"wood")
	box(.0,3.188,42.119,16.97,.157,3.707,charred,"wood")
	box(.0,3.284,42.144,16.92,.078,3.691,frost)
	for s in [-1.,1.]:
		box(8.021*s,1.678,34.,.234,3.186,12.64,reed,"wood")
		box(4.51*s,1.679,27.774,6.966,3.194,.19,dust,"wood")
		box(4.53*s,.526,40.151,6.949,.932,.219,reed,"wood")
		box(4.53*s,2.931,40.151,6.949,.611,.219,reed,"wood")
		for k in 3:
			var x=s*(1.233+k*3.286)
			box(x,1.581,40.137,.339,3.116,.308,charred,"wood")
			box(x,1.597,43.741,.216,3.119,.21,timber,"wood")
			box(x,.279,43.741,.342,.479,.373,cold)
			for dir in [-1,1]:
				p.strut(Vector3(x,2.206,43.735),Vector3(x+dir*.731,3.021,43.735),.166,bark)
		for j in 2:
			var x=s*(2.882+3.285*j)
			box(x,1.85,40.151,3.187,1.824,.041,glass_surface(),"glass")
			box(x,.996,40.167,3.342,.113,.448,dust,"wood")
			for k in [-1.,0.,1.]:
				box(x+k*.739,1.841,40.165,.063,1.657,.109,timber)
			box(x,2.007,40.162,3.283,.093,.138,bark)
		box(s*1.064,1.555,27.775,.196,3.173,.328,charred,"wood")
		for z in [27.775,40.122]:
			box(s*1.057,1.595,z,.124,3.073,.388,timber)
			if s>0:box(.0,2.789,z,2.115,.842,.237,reed,"wood")
		for x in [-.578,.578]:
			make_bench(Vector3((-4.638 if s<0 else 5.615)+x,.565,41.361))
		for j in 3:
			var x=(2+j*2.552)*s
			box(x,1.106,28.244,.153,2.186,.178,charred)
	for j in 6:
		box(.0,3.075,28.532+j*2.216,16.034,.229,.213,charred)
	end_roof(Vector3(.0,5.81,34.),8.949,2.397,13.63,p.zone.surf("694337","roof"))
	for j in 16:
		for z in [27.774,40.12]:
			box(.0,3.396+j*.143,z,16.084-j*1.017,.142,.154,reed if z>30 else timber)
	box(.0,4.241,40.217,7.641,1.144,.18,blue)
	for s in [-1.,1.]:box(.0,4.241+s*.54,40.329,7.757,.071,.116,yellow)
	p.sign_text("ЯБЛОНЕВЫЙ САД",Vector3(0.,4.182,40.324),.841,"ebd7b0")
	box(.0,2.805,43.809,6.66,.666,.251,reed)
	p.sign_text("ФРУКТЫ   ·   МЁД",Vector3(0.,2.769,43.959),.484)
	for x in [-4.5,0.,4.5]:
		box(x,2.912,37.311,1.193,.124,.236,bulb)
		p.lamp(Vector3(x,2.617,37.271),"ffdfad",5.311,2.81)
	desk(Vector3(4.526,1.06,33.164),4.643,1.035,yellow)
	desk(Vector3(-3.523,.982,30.432),3.217,.953,bark)
	for j in 3:
		var q=Vector3(2.912+j*1.61,.119,28.68)
		p.prop("Box_wood",q,.97,j*.075)
		basket(q+Y*.972,.981)
	for j in 2:
		var x=-6.813+j*3.812
		desk(Vector3(x,.897,36.088),1.793,2.116,timber)
		for row in 2:
			for col in 2:
				var pt=Vector3(x+(col-.5)*.812,.91,36.132+(row-.5)*.811)
				if x> -5. and row==1:
					p.box(pt+Y*.032,Vector3(.742,.087,.596),yellow,"wood")
				else:basket(pt,1.077)
	for i in 4:
		var q=Vector3(7.342,.112,34.113+i*1.235)
		p.prop("Barrel_1",q,1.023,.145*i)
	box(4.61,1.167,33.185,.646,.191,.616,sea)
	p.tube(Vector3(4.61,1.314,33.185),.256,.155,galvanic)
	p.tube(Vector3(4.61,1.43,33.185),.44,.076,slate)
	p.tube(Vector3(4.61,1.183,33.501),.096,.043,trim,false,Z)
	p.strut(Vector3(4.61,1.183,33.527),Vector3(4.572,1.223,33.527),.013,rust)
	p.prop("Metal_cabinet_1",Vector3(-6.77,.097,29.013),1.971,.165)
	p.prop("desk_phone",Vector3(-4.807,.986,30.284),.143,.34,false)
	p.sign_text("СКЛАД",Vector3(.0,2.796,27.91),.443,"ddd2ba")

func glass_surface():
	if not figures:
		figures=StandardMaterial3D.new()
		figures.albedo_color=Color(.487,.645,.68,.194)
		figures.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		figures.roughness=.32
		figures.metallic_specular=.576
	return figures

func make_bench(at):
	p.box(at-Y*.056,Vector3(1.143,.119,.628),bark,"wood")
	for x in [-.409,.409]:
		p.box(at+X*x-Y*.272,Vector3(.127,.496,.507),charred,"wood")
	for k in 3:
		p.box(at-Z*(.284+k*.021)+Y*(.191+.147*k),Vector3(1.141,.116,.093),timber,"wood")

func monument():
	var at=Vector3(19.721,.0,48.361)
	p.tube(at+Y*.165,2.307,.33,cold,true)
	p.tube(at+Y*.487,1.61,.361,slab,true)
	p.box(at+Y*1.104,Vector3(2.291,1.264,1.774),cold,"stone")
	p.box(at+Y*1.774,Vector3(2.55,.266,1.996),slab,"stone")
	p.box(at+Y*1.924,Vector3(2.587,.07,2.021),frost)
	p.box(at+Y*1.162+Z*.909,Vector3(1.659,.715,.089),iron)
	p.sign_text("ВЕСНА",at+Vector3(0.,1.226,.964),.306)
	p.sign_text("1964",at+Vector3(.0,.962,.964),.176)
	preload("res://crane_stone.gd").new().make(self,at+Y*1.858,.53,1.328)
	for s in [-1.,1.]:
		p.tube(at+X*s*2.725+Z*.99+Y*.391,.177,.781,iron,true)
		p.tube(at+X*s*2.725+Z*.99+Y*.821,.168,.19,bulb)
		p.lamp(at+X*s*2.725+Z*1.197+Y*.969,"ffdfa4",6.4,2.71)

func glow(pt,energy,reach,hex):
	var light=OmniLight3D.new()
	p.add_child(light)
	light.position=pt
	light.light_energy=energy;light.omni_range=reach
	light.light_color=Color(hex)
	light.distance_fade_enabled=true;light.distance_fade_begin=23.
	light.distance_fade_length=11.

func counters():
	for x in [-5.06,3.75]:
		var tab=Vector3(x,1.17,37.225)
		if x>0.:tab=Vector3(6.0,1.24,34.076)
		else:tab.x=-3.212
		p.box(tab-Y*.446,Vector3(.056,.879,.073),timber)
		p.box(tab,Vector3(.681,.319,.041),charred)
		p.box(tab+Z*.025,Vector3(.635,.284,.026),p.zone.surf("35413d","oil"))
		p.sign_text("1 КГ 20" if x<.0 else "МЁД",tab+Z*.042,.144)
	for x in [-4.437,4.477]:
		box(x,2.941,42.619,.142,.357,.132,iron)
		p.tube(Vector3(x,2.73,42.617),.243,.091,blue)
		p.tube(Vector3(x,2.623,42.617),.123,.19,bulb)
		p.lamp(Vector3(x,2.42,42.614),"ffc18a",5.666,4.11)
	for i in 3:
		var x=-4.55+4.55*i
		glow(Vector3(x,2.319,36.36),1.781,5.519,"ffedc3")
		glow(Vector3(x+.391,2.13,30.811),1.422,4.851,"ebe2c8")
		box(x,2.938,30.581,.917,.086,.164,bulb)
		box(x,3.024,30.581,1.052,.094,.235,galvanic)
	glow(Vector3(-2.913,-.829,-1.284),1.29,3.912,"ffc679")
	box(-2.904,-.362,-1.273,.388,.095,.199,bulb)
	# A striped mat at the porch, small repairs, notices, and a handcart
	# beside the goods entrance keep the passage open.
	box(.0,.094,42.397,2.196,.021,1.42,p.zone.surf("6d4b3c","linen"))
	for s in [-1.,1.]:
		for j in 2:box(.0,.108,42.397+s*(.48+.083*j),2.124,.009,.053,trim if j else iron)
		for x in [2.031,6.764]:
			var at=Vector3(x*s,1.818,40.341)
			p.box(at,Vector3(.481,.595,.034),p.zone.surf("cfbf9e","paper"))
			for j in 5:p.box(at+Z*.021+Y*(.038+.112*(1.-j*.51)),Vector3(.319 if j%2 else .367,.024,.015),rust if j==0 else iron)
			p.box(at+Z*.021-Y*.147,Vector3(.146,.081,.018),blue)
	var mid=Vector3(5.268,.679,25.537)
	p.box(mid,Vector3(2.416,.147,1.34),timber,"wood")
	for s in [-1.,1.]:
		var hub=mid+Z*.779*s-Y*.23
		p.tube(hub,.428,.155,ink,true,Z)
		p.tube(hub+Z*.081*s,.268,.056,iron,false,Z)
		p.tube(hub+Z*.147*s,.096,.074,trim,false,Z)
		p.box(mid+Z*.595*s+Y*.235,Vector3(2.414,.269,.116),reed)
		p.strut(mid+X*.427+Z*.377*s,mid+X*2.427+Z*.529*s+Y*.26,.109,bark)
	basket(mid+Y*.092-X*.517,1.452)
	p.box(mid+X*1.07-Y*.341,Vector3(.156,.64,.114),timber,"wood")
	# South access track to the grocery. Keep it continuous across the
	# transition to the 10 m terrain samples without covering the asphalt.
	for side in [-1.,1.]:
		for j in 3:
			var at=Vector3(side*(2.815+2.314*j),.127,45.137)
			p.box(at,Vector3(1.88,.258,.449),bark,"wood")
			p.box(at+Y*.12,Vector3(1.811,.056,.392),charred)
			p.box(at+Y*.187,Vector3(1.869,.071,.424),frost)
			for k in 13:
				var pos=at+X*(-.832+.142*k)+Z*(.088*cos(j*2.4+k))
				var top=pos+Y*(.356+.203*sin(k*1.92))
				p.strut(pos,top,.031,reed)
				p.strut(top-Y*.082,top+X*.092+Y*.056,.045,reed)

func drying_yard():
	# Keep the 2.7 m entrance and the path to the packing bench open.
	for i in 13:
		box(.0,.047,15.182+i*.976,1.983,.027,.912,slab if i%4 else cold,"",.012*sin(i*1.672))
	for side in [-1.,1.]:
		var bg=side*15.226
		for j in 5:
			var q=Vector3(bg,.036,-7.13+5.81*j)
			p.box(q+Y*.76,Vector3(.147,1.511,.146),charred,"wood")
			p.box(q+Y*1.52,Vector3(.184,.055,.193),frost)
			if j==4:break
			for k in 3:
				var a=q+Y*(.419+k*.474)
				var mid=a+Z*2.905-Y*.082
				p.strut(a,mid,.032,iron);p.strut(mid,a+Z*5.81,.032,iron)
			var tilt=.267*cos(j*2.)
			for i in 3:
				var pt=q+Z*(1.129+i*1.57)
				var top=pt+Vector3(tilt,1.612-.123*i,.568)
				p.strut(pt,top,.069,bark)
				for k in 5:
					var x=pt.lerp(top,.335+.133*k)
					var y=x+Vector3((.19+k*.058)*(-1. if k%2 else 1.),.131,.131)
					p.strut(x,y,.049,timber)
					for n in 3:
						var d=y+Vector3(.221*cos(n*2.562),.053,.124*n)
						p.strut(y,d,.172,greens)
	# Lug boxes under a pitch roof. Taut diagonal braces keep both ends open.
	var shed=Vector3(-9.324,.033,11.797)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var q=shed+X*2.573*i+Z*1.914*j
			p.box(q+Y*1.413,Vector3(.204,2.798,.236),timber,"wood")
			p.strut(q+Y*1.849,q-X*.816*i+Y*2.533,.155,bark)
			p.strut(q+Y*1.601,q-Z*.872*j+Y*2.628,.146,bark)
		p.box(shed+Z*1.913*i+Y*2.574,Vector3(5.766,.234,.244),timber)
	end_roof(shed+Y*3.671,3.266,1.03,4.634,p.zone.surf("72837a","roof"))
	for j in 3:
		var a=shed+X*(j-1)*1.648-Z*.492+Y*.016
		p.prop("Palet_stack",a,.695,.057*j)
		if j!=1:basket(a+Y*.692,1.533)
	p.prop("Bags_1",shed+Z*1.146+X*1.45,.648,.52)
	# Raised vegetable beds frame the kitchen-garden entrance.
	for i in 3:
		for j in 3:
			var at=Vector3(6.14+3.451*i,.195,5.915+3.429*j)
			p.box(at,Vector3(2.648,.32,2.715),timber,"wood")
			p.box(at+Y*.145,Vector3(2.516,.064,2.587),soil)
			p.box(at+Y*.21,Vector3(2.539,.091,2.633),frost)
			for k in 3:
				var hub=at+Z*(k-.97)*.773
				p.box(hub+Y*.205,Vector3(2.274,.104,.465),charred)
				for n in 4:
					var b=hub+X*(n-1.52)*.59+Y*.245
					for h in 3:
						var leaf=(X.rotated(Y,h*2.4+k+n)+Y*.773).normalized()
						p.strut(b,b+leaf*(.221+.105*sin(h+i+k)),.104,greens)
