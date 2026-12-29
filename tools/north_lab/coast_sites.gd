extends RefCounted
# All footprints and interaction points use site-local X/Z metres.
const FUEL_ROOFS=[Rect2(-10.,0.,20.,10.),Rect2(-6.4,-15.4,12.8,9.1)]
const PORT_ROOFS=[Rect2(-80.,-70.,38.,28.)]
const PUMP=Vector3(0,1,5)
const STORE_ENTRY=Vector3(0,0,-8)
const DEPOT_ENTRY=Vector3(-61,0,-43)
const DECK_Y=.145
const Props=preload("res://coast_props.gd")
var p
var rust
var trim
var ink
var iron
var slate
var ochre
var sea
var brick
var slab
var bark
var window
var frost
var pearl
var bulb
var beacon_red
var accent

static func build(g,parent:Node3D,kind:String,index:int):
	var site=new()
	site.p=Props.new()
	site.p.name="HarborWorks" if kind=="harbor" else "FuelStop"
	parent.add_child(site.p)
	site.p.setup(g.zone)
	site.palette(g.zone,index)
	if kind=="harbor":site.harbor(index)
	else:site.station(index)
	site.p.finish()
	if index==8:g.region.cedar.woodpile(g,parent)
	if index==11:
		preload("res://road_service.gd").build(g,parent)
		g.motor.wreck(g,parent)
		g.region.port.dispatch.platform(g,parent)

func palette(z,index):
	rust=z.surf("a04836","steel")
	trim=z.surf("d3c8a8","steel")
	ink=z.surf("292929","steel")
	iron=z.surf("59504a","steel")
	slate=z.surf("4f656b","steel")
	ochre=z.surf("cb903f","steel")
	sea=z.surf("3e7069","steel")
	brick=z.surf("ab8365","brick")
	slab=z.surf("b5afa1","concrete")
	bark=z.surf("88704e","wood")
	window=z.surf("25383c")
	frost=z.surf("c9d1cf","snow")
	pearl=z.surf("dfd8bd","plaster")
	bulb=z.surf("ffd394","",true)
	beacon_red=z.surf("dc4225","",true)
	accent=[sea,rust,slate][posmod(index,3)]

func box(x,y,z,w,h,d,mat,solid:="",yaw:=.0):
	p.box(Vector3(x,y,z),Vector3(w,h,d),mat,solid,yaw)

func station(index):
	# Keep weather on the apron. Only the covered pump bay has a dry floor.
	for i in range(-2,3):
		for j in 2:
			box(3.985*i,-.08,2.54+4.92*j,3.959,.207,4.88,slab)
	for x in [-8.83,-2.5,2.5,8.83]:
		for j in 4:box(x,.031,12.91+j*1.46,.117,.01,.98,ochre)
	for x in [-5.62,5.62]:
		box(x,.026,14.43,.257,.029,2.68,trim)
		for s in [-1.,1.]:
			box(x+s*.474,.03,13.59,.214,.026,1.51,trim,"",s*.726)
		box(x,.03,10.73,6.47,.03,.356,iron)
		for j in 27:
			box(x-3.07+.236*j,.05,10.73,.111,.02,.293,ink)
	for x in [-22.3,22.3]:
		for j in range(-2,4):
			box(x,.172,j*5.3,.52,.344,3.98,slab,"stone")
			box(x,.28,j*5.3,.553,.083,3.991,ochre if j%2 else ink)
	# Sheltered pumps. Side columns leave two full-height lanes.
	box(0,4.275,5,20.,.34,10.,iron,"metal")
	box(0,4.53,5,20.09,.216,10.07,trim)
	box(0,4.196,5,20.126,.393,10.127,accent)
	box(0,4.69,5,20.11,.116,10.14,frost)
	for x in [-8.61,-.91,8.61]:
		for z in [1.89,8.11]:
			box(x,2.07,z,.34,4.14,.34,trim,"metal")
			box(x,.44,z,.519,.88,.524,accent,"metal")
			for h in [.32,.66]:box(x,h,z,.525,.117,.533,ochre)
			for k in [-1.,1.]:
				p.strut(Vector3(x,3.36,z),Vector3(x+.845*k,4.1,z),.11,iron)
	for x in [-4.55,4.55]:
		box(x,3.978,5,.29,.064,5.57,ink)
		box(x,3.451,8.32,1.088,.604,.173,accent)
		p.sign_text("01" if x<0 else "02",Vector3(x,3.451,8.421),.47)
		for dx in [-.403,.403]:box(x+dx,3.786,8.32,.043,.159,.061,iron)
		for z in [3.63,6.38]:
			box(x,3.929,z,.221,.051,2.202,bulb if (x>0 or z>4.) else trim)
		p.lamp(Vector3(x,3.74,5),"ffdaa3",7.15,2.05)
	for z in [1.77,8.32]:
		box(0,3.871,z,19.62,.247,.214,iron)
	box(.0,4.34,10.09,7.87,.812,.115,accent)
	p.sign_text("С Е В Е Р   /   А З С",Vector3(0,4.34,10.162),.557)
	for side in [-1.,1.]:
		p.sign_text("А З С",Vector3(10.084*side,4.2,5),.347,"efeacc",side*PI*.5)
	box(0,.104,4.41,1.47,.208,2.94,slab,"stone")
	box(0,.16,4.41,1.51,.086,2.975,ochre)
	for z in [2.82,6.05]:
		for x in [-.644,.644]:
			p.tube(Vector3(x,.383,z),.073,.766,ochre,true)
			p.tube(Vector3(x,.637,z),.078,.127,ink)
	pump()
	kiosk(index)
	price_post(index)
	advance_signs(index)
	# Storage drums and a locked service panel by the back wall.
	p.prop("Metal_cabinet_1",Vector3(-7.5,.023,-11.4),1.58,PI*.47)
	p.prop("Barrel_1",Vector3(-8.1,.025,-9.5),.95,.8)
	p.prop("Palet_stack",Vector3(9.62,.024,-9.59),1.04,.124)
	p.prop("Barrel",Vector3(10.38,.025,-7.75),.92)
	p.prop("Box_wood",Vector3(9.72,1.07,-9.63),.71,-.23,false)
	for x in [-16.8,-14.94]:
		for z in [-9.,-7.2]:
			p.tube(Vector3(x,.18,z),.578,.358,slab,true)
			p.tube(Vector3(x,.389,z),.4,.096,iron)
			p.tube(Vector3(x,.472,z),.199,.088,rust)
	for x in [-18.49,-17.86,-17.26]:
		p.tube(Vector3(x,1.275,-11.24),.111,2.55,iron,true)
		p.tube(Vector3(x,2.531,-11.24),.235,.19,accent)
	# The yard can be entered either side of the price tower.
	for j in range(-3,4):
		box(5.57*j,.963,-19.44,5.46,1.926,.147,slab,"stone")
		box(5.57*j,1.97,-19.44,5.451,.091,.202,frost)
		box(5.57*j,1.113,-19.359,5.33,.089,.043,accent)

func pump():
	# Two mechanical meters, a blackout panel, dial, hanging hose and nozzle.
	box(0,.819,4.534,1.018,1.246,.718,rust,"metal")
	box(0,1.437,4.534,1.136,.752,.812,trim,"metal")
	box(0,1.86,4.534,1.178,.128,.923,iron)
	box(.0,1.452,4.958,.932,.49,.055,ink)
	for i in 2:
		var y=1.595-i*.204
		box(.096,y,4.993,.548,.163,.024,slate)
		p.sign_text("0 0 0 0" if i else "8 8 8 8",Vector3(.097,y,5.011),.128)
		p.sign_text("Л" if i else "РУБ",Vector3(-.319,y,4.997),.091)
	box(.0,.693,4.918,.713,.456,.078,trim)
	p.sign_text("АИ-92",Vector3(.0,.689,4.969),.206,"802b20")
	for x in [-.42,.42]:box(x,.693,4.908,.033,.612,.047,iron)
	var path=[Vector3(.522,1.677,4.466),Vector3(.798,1.54,4.466),
		Vector3(.916,.837,4.53),Vector3(.89,.404,4.702),
		Vector3(.785,.326,4.881),Vector3(.68,.429,5.031),Vector3(.581,1.133,5.031)]
	for j in range(1,path.size()):p.strut(path[j-1],path[j],.043,ink)
	p.strut(path.back(),Vector3(.533,1.463,4.914),.101,sea)
	p.strut(Vector3(.533,1.463,4.914),Vector3(.611,1.57,4.873),.048,iron)
	for z in [4.19,4.91]:
		for i in 4:box(.0,.89+.04*i,z,.602,.015,.048,iron)

func kiosk(index):
	preload("res://station_shop.gd").new().furnish(p,index)

func advance_signs(index):
	# At each approach the verge is level with the adjoining road sample.
	# Put the plate on the driver's right and face it back towards traffic.
	const PLAN=preload("res://coast_plan.gd")
	var site=PLAN.SITES[index]
	var height=PLAN.height(site[2],site[3])
	for s in [-1.,1.]:
		var x=s*120.
		var z=28.-s*6.48
		var y=PLAN.height(site[2]+x,site[3]+z)-height
		var yaw=s*PI*.5
		box(x,y+1.505,z,.13,3.27,.13,iron,"metal")
		box(x,y+2.65,z,.134,1.7,2.25,trim)
		box(x+s*.074,y+2.65,z,.022,1.545,2.109,slate)
		p.sign_text("АЗС  %02d"%index,Vector3(x+s*.092,y+2.925,z),.445,"f0e8d8",yaw)
		p.sign_text("120 м",Vector3(x+s*.092,y+2.274,z),.402,"f0e8d8",yaw)
		for k in 3:box(x,y+.37+k*.472,z,.153,.237,.153,trim)

func price_post(index):
	var x=15.76 if index%2==0 else -15.76
	box(x,.29,16.24,2.71,.58,1.185,slab,"stone")
	for side in [-1.,1.]:
		box(x+.89*side,2.755,16.24,.189,5.51,.193,iron,"metal")
	box(x,3.84,16.24,2.446,3.524,.351,trim,"metal")
	box(x,5.093,16.24,2.541,.991,.444,accent)
	box(x,5.69,16.24,2.576,.197,.497,frost)
	p.sign_text("АЗС %02d"%index,Vector3(x,5.075,16.481),.51)
	for i in 3:
		var y=4.137-.711*i
		box(x,y,16.435,2.244,.613,.08,ink)
		p.sign_text(["92    36.9","95    39.2","ДТ    34.1"][i],Vector3(x,y,16.494),.382)
	box(x,1.41,16.24,2.467,.495,.27,accent)
	p.sign_text("24 ЧАСА",Vector3(x,1.41,16.396),.288)

static func slip_index(index):
	return 2 if index==16 else -1

func ramp(index):
	var yard=p
	p=Props.new()
	p.name="Slipway"
	yard.add_child(p)
	p.position.z=9.81*slip_index(index)
	p.setup(yard.zone)
	# Local datum is 2.2 m above mean sea level. The concrete slip fits the
	# existing gap between mooring bollards. Its slope is also the collider.
	var angle=atan(.135)
	var frame=Basis(Vector3.BACK,-angle)
	var start=Vector3(30.48,.078,0.)
	var deck=Vector3(38.,.295,8.63)
	var at=start+frame*Vector3(19.,-deck.y*.5,0.)
	p.bucket(slab).append(Transform3D(frame.scaled_local(deck),at))
	p.block(at,deck,"stone",frame)
	box(29.07,.009,0.,2.83,.139,8.63,slab,"stone")
	for i in 29:
		var seam=start+frame*Vector3(.6+float(i)*.824,.005,0.)
		p.bucket(iron).append(Transform3D(frame.scaled_local(Vector3(.035,.011,7.89)),seam))
	for side in [-1.,1.]:
		for z in [3.79,4.156]:
			var line=start+frame*Vector3(14.,.011,z*side)
			p.bucket(ochre if z<4. else trim).append(Transform3D(frame.scaled_local(Vector3(28.,.026,.119)),line))
		for j in 5:
			var edge=start+frame*Vector3(j*6.96+.17,0.,4.09*side)
			var height=1.24+maxf(0.,-edge.y-2.05)
			p.tube(edge+Vector3.UP*height*.5,.079,height,iron,true)
			for k in 4:
				p.tube(edge+Vector3.UP*(height-.106-k*.201),.089,.197,trim if k%2 else rust)
		var warning=Vector3(24.79,0.,side*4.449)
		p.tube(warning+Vector3.UP*1.09,.062,2.18,iron,true)
		p.box(warning+Vector3.UP*1.87,Vector3(.09,.758,1.286),ink)
		p.box(warning+Vector3(-.05,1.874,0.),Vector3(.041,.672,1.201),rust if index==16 else sea)
		p.sign_text("СПУСК",warning+Vector3(-.076,1.94,0.),.227,"f4e6c9",-PI*.5)
		p.sign_text("13,5 %",warning+Vector3(-.076,1.692,0.),.179,"ffe2aa",-PI*.5)
		for i in 6:
			box(27.19,.037,side*(.456+.617*i),.367,.033,.326,ochre)
	# A painted rescue ring hung beside the port sign.
	var ring=Vector3(24.636,.934,4.447)
	for k in 20:
		var start_a=TAU*k/20.
		var end_a=TAU*(k+1)/20.
		p.strut(ring+Vector3(0.,cos(start_a),sin(start_a))*.29,ring+Vector3(0.,cos(end_a),sin(end_a))*.29,.085,trim if k%5==0 else rust)

	p.finish()
	p=yard

func harbor(index):
	# Lorry access stays clear down the centre. Everything on the sea
	# side of the quay is physically supported by the deck or its piles.
	for side in [-1.,1.]:
		box(15.,-.14,side*54.,15.48,.32,93.5,slab)
		for i in 15:
			box(-102.+9.*i,.03,side*5.39,7.37,.021,.138,ochre)
		for x in [9.,21.]:
			box(x,.046,side*53.7,.142,.09,92.,iron)
			for j in 49:box(x,.026,side*(8.3+1.88*j),1.24,.024,.217,bark)
	for i in range(-10,11):
		var z=i*9.81
		box(29.508,-1.925,z,1.283,3.964,9.802,slab,"stone")
		for k in range(-2,3):
			box(30.1,-1.548,z+k*1.91,.377,3.143,.761,iron)
		if i==0 or i==slip_index(index):continue
		box(29.62,.233,z,.496,.375,9.208,ochre if i%2 else ink,"metal")
		var b=Vector3(27.42,.35,z)
		p.tube(b,.231,.672,iron,true)
		p.tube(b+Vector3.UP*.313,.327,.144,ochre)
		p.tube(Vector3(30.417,-.862,z),.705,.302,ink,false,Vector3.RIGHT)
		p.tube(Vector3(30.582,-.862,z),.332,.055,iron,false,Vector3.RIGHT)
	ramp(index)
	warehouse(index)
	# Two weathered gantries frame the harbour opening.
	crane(Vector3(15.,0.,-24.),false)
	crane(Vector3(15.,0.,39.),true)
	for i in 3:
		for j in 4:
			var h=1+posmod(i*2+j+index,3)
			var base=Vector3(-32.+i*10.,.022,-16.-4.32*j)
			if i==1 and j==0:h=1
			for k in h:
				p.prop("Cargo_1_close",base+Vector3.UP*2.655*k,2.654,PI*(k%2),false)
			p.block(base+Vector3.UP*1.327*h,Vector3(7.078,2.654*h,2.654))
	for j in 4:
		var x=-29.3+4.46*j
		p.prop("Cargo_1_close",Vector3(x,.024,16.33),2.64,PI*.5)
		if j==0 or j==3:p.prop("Cargo_1_close",Vector3(x,2.664,16.33),2.64,-PI*.5)
	p.prop("Palet_stack",Vector3(-16.71,.022,24.9),1.418,.05)
	p.prop("Box_wood",Vector3(-18.51,.022,25.1),1.12,-.125)
	for i in range(3):
		var x=-75.5+17.8*i
		p.prop("Liquid_reservoir_1",Vector3(x,.026,51.7),8.45,.0,false)
		p.drum_body(Vector3(x,4.17,51.7),6.975,8.32)
		p.tube(Vector3(x,4.2,51.7),7.036,.826,accent)
		p.tube(Vector3(x,8.48,51.7),7.036,.176,frost)
		# Stencilled tank number faces the yard approach.
		p.sign_text("0%d"%(i+1),Vector3(x,4.1,44.6),.791,"f2e2bb",PI)
		p.strut(Vector3(x,2.2,44.96),Vector3(x,2.2,39.52),.32,iron)
		p.strut(Vector3(x,2.2,39.52),Vector3(x,.175,39.52),.32,iron)
	for z in [65.,-71.]:
		service_lamp(Vector3(-6.,0.,z))
	for x in [-99.,-70.,-42.,-8.,24.]:
		service_lamp(Vector3(x,0.,7.3))
	jetty()

func service_lamp(at):
	p.tube(at+Vector3.UP*4.05,.132,8.1,iron,true)
	p.tube(at+Vector3.UP*.5,.263,1.,ochre)
	var end=at+Vector3(0,8.47,-1.716)
	p.strut(at+Vector3.UP*8.,end,.129,iron)
	p.box(end,Vector3(.69,.33,.859),slate)
	p.box(end-Vector3.UP*.2,Vector3(.566,.101,.713),bulb)
	p.lamp(end-Vector3.UP*.34,"ffca87",12.4,3.5)

func warehouse(index):
	# Face south, with a central 7 metre opening under the roller shutter.
	box(-61.,-.14,-56.,35.74,.32,25.78,slab)
	box(-61.,4.5,-68.74,36.,9.,.486,brick,"stone")
	for k in [-1.,1.]:
		box(-61.+17.75*k,4.5,-56.,.5,9.,25.,brick,"stone")
		box(-61.+10.75*k,4.5,-43.26,14.5,9.,.52,brick,"stone")
		box(-61.+10.75*k,1.1,-43.,14.51,2.2,.146,accent)
		for i in 3:
			var x=-61.+k*(5.888+4.54*i)
			box(x,5.48,-42.943,3.605,2.926,.266,iron)
			for j in 4:
				var u=x+(j-1.5)*.882
				box(u,5.48,-42.769,.764,2.648,.092,window)
			box(x,5.551,-42.673,3.685,.114,.173,iron)
		box(-61.+3.46*k,2.939,-42.838,.337,5.872,.419,iron,"metal")
		for i in 5:box(-61.+3.46*k,.36+i*.714,-42.828,.376,.247,.465,ochre)
	box(-61.,7.282,-43.177,7.,3.45,.351,slate,"metal")
	for i in 10:box(-61.,5.71+i*.31,-42.936,6.968,.071,.239,iron)
	box(-61.,7.752,-42.591,10.76,1.829,.481,accent)
	p.sign_text("ПРИЧАЛ   %02d"%[posmod(index,19)+1],Vector3(-61.,7.752,-42.304),1.235)
	box(-61.,9.047,-56.,38.,.429,28.,iron,"metal")
	box(-61.,9.366,-56.,38.08,.218,28.11,frost)
	for j in 6:
		var x=-78.5+j*7.
		box(x,4.443,-68.225,.443,8.864,.733,slate)
		box(x,8.56,-56.,.489,.584,25.853,slate)
		for i in [-1.,1.]:
			p.strut(Vector3(x,8.43,-56.+i*8.61),Vector3(x,6.35,-56.+i*12.48),.234,iron)
		if j%2==1:
			box(x,8.204,-56.,.371,.125,4.43,bulb)
			p.lamp(Vector3(x,7.87,-56.),"ffdaae",10.,3.25)
	for k in range(4):
		var z=-45.36-k*6.86
		for x in [-75.,-47.]:
			var h=1.03+(posmod(k+index,3))*.29
			p.prop("Palet_stack",Vector3(x,.021,z),h,.041)
			p.prop("Box_wood",Vector3(x,h+.022,z),.877,-.02,false)
	for i in range(3):
		p.prop("Barrel_1",Vector3(-69.+1.18*i,.022,-40.2),.99)
	p.prop("Cargo_1_close",Vector3(-69.,.022,-62.8),2.63,PI*.5)
	p.prop("Ventilation_2",Vector3(-76.,7.606,-42.922),1.09,.0,false)
	p.prop("Ventilation_2",Vector3(-45.,7.606,-42.922),1.09,.0,false)
	for k in [-1.,1.]:
		var x=-61.+3.865*k
		box(x,5.771,-42.635,.83,.323,.512,ink)
		box(x,5.568,-42.562,.735,.094,.476,bulb)
		p.lamp(Vector3(x,5.247,-42.217),"ffdb9f",7.,2.498)

func crane(at,second):
	var metal=rust if second else ochre
	for x in [-6.,6.]:
		for z in [-4.3,4.3]:
			var v=at+Vector3(x,0.,z)
			p.box(v+Vector3.UP*.918,Vector3(1.88,1.8,2.87),iron,"metal")
			p.box(v+Vector3.UP*4.757,Vector3(.984,6.152,1.16),metal,"metal")
			for i in 3:
				p.box(v+Vector3.UP*(.332+.574*i),Vector3(1.943,.181,2.922),ochre)
			p.strut(v+Vector3.UP*7.2,at+Vector3(x*.36,11.74,z*.42),.874,metal)
			p.strut(v+Vector3.UP*4.,at+Vector3(x*.32,7.3,z),.372,iron)
		p.box(at+Vector3(x,7.36,0),Vector3(1.58,1.09,10.5),metal)
		p.strut(at+Vector3(x,2.29,-4.3),at+Vector3(x,7.,4.3),.267,iron)
		p.strut(at+Vector3(x,2.29,4.3),at+Vector3(x,7.,-4.3),.267,iron)
		p.block(at+Vector3(x,4.522,.0),Vector3(.266,4.79,7.9))
	for z in [-4.3,4.3]:
		p.box(at+Vector3(0,7.36,z),Vector3(12.,1.04,.876),metal)
	p.box(at+Vector3.UP*11.69,Vector3(7.41,1.14,6.54),iron)
	p.tube(at+Vector3.UP*12.664,2.681,1.168,slate)
	var base=at+Vector3.UP*13.51
	var rot=.31 if second else -.26
	var basis=Basis(Vector3.UP,rot)
	var arm=basis.x
	var side=basis.z
	p.box(base-arm*1.81,Vector3(14.1,.886,5.278),metal,"",rot)
	p.box(base-arm*5.31+Vector3.UP*1.844,Vector3(6.84,2.879,4.92),slate,"",rot)
	p.box(base-arm*5.31+Vector3.UP*3.366,Vector3(7.119,.168,5.17),trim,"",rot)
	var cab=base+arm*3.58+side*1.184
	p.box(cab+Vector3.UP*2.041,Vector3(2.899,3.3,2.246),metal,"",rot)
	p.box(cab+Vector3.UP*2.369,Vector3(2.93,1.933,2.286),window,"",rot)
	p.box(cab+Vector3.UP*3.733,Vector3(3.25,.219,2.612),iron,"",rot)
	for a in [-1.,1.]:
		for s in [-1.,1.]:
			p.box(cab+arm*a*1.431+side*s*1.098+Vector3.UP*2.305,Vector3(.153,2.51,.129),trim,"",rot)
	# Counterweighted mast with converging truss, pulleys and twin cables.
	var tower=base-arm*2.16+Vector3.UP*13.52
	var tip=base+arm*(23.27 if second else 31.16)+Vector3.UP*(23.74 if second else 16.73)
	var start=base+arm*1.24+Vector3.UP*1.861
	for s in [-1.,1.]:
		var crown=tower+side*s*.82
		p.strut(crown,base+arm*.91+side*s*1.96,.477,metal)
		p.strut(crown,base-arm*7.14+side*s*1.96,.21,iron)
		p.strut(crown,tip+side*s*.418,.079,ink)
		p.strut(crown,start.lerp(tip,.67)+side*s*.418,.072,ink)
		var a=start+side*s*1.52
		var b=tip+side*s*.453
		p.strut(a,b,.363,metal)
		for j in 13:
			var foot=a.lerp(b,j/13.)
			var head=a.lerp(b,(j+1)/13.)
			var top=start.lerp(tip,(j+.5)/13.)+Vector3.UP*lerpf(3.15,1.18,j/13.)
			p.strut(foot,top,.148,metal)
			p.strut(head,top,.148,metal)
			if s>0.:p.strut(foot,foot.lerp(start.lerp(tip,j/13.),2.),.178,iron)
	p.strut(start+Vector3.UP*3.15,tip+Vector3.UP*1.08,.29,metal)
	p.box(tower,Vector3(1.281,.74,2.417),iron,"",rot)
	p.box(tip,Vector3(1.438,1.72,1.467),metal,"",rot)
	p.tube(tip+Vector3.UP*1.083,.171,.515,beacon_red)
	p.tube(tower+Vector3.UP*.727,.18,.695,beacon_red)
	var hook=tip-Vector3.UP*(24. if second else 21.)
	for s in [-1.,1.]:
		p.strut(tip+side*s*.41,hook+side*s*.26,.067,ink)
	p.box(hook,Vector3(.92,1.215,.991),metal,"",rot)
	p.strut(hook,hook-Vector3.UP*1.422,.19,iron)
	p.strut(hook-Vector3.UP*1.418,hook-Vector3.UP*1.401+arm*.688,.19,iron)

func jetty():
	# A full-width central walking surface avoids gaps over the water.
	box(57.7,-.1675,0,55.85,.625,8.,slab,"stone")
	for s in [-1.,1.]:
		box(57.7,-.46,3.741*s,55.88,.459,.463,iron)
		for j in 11:
			var x=30.99+j*5.13
			p.tube(Vector3(x,-3.23,3.16*s),.433,5.682,iron)
			p.tube(Vector3(x,-.779,3.16*s),.618,.66,slab)
			box(x,.701,3.803*s,.103,1.162,.125,iron)
			if j<10:
				for y in [.531,1.247]:
					box(x+2.565,y,3.803*s,5.13,.098,.106,ochre)
		p.block(Vector3(56.63,.704,3.803*s),Vector3(51.423,1.136,.122))
	for i in 10:box(33.578+i*5.13,.155,.0,.069,.022,7.62,iron)
	box(84.43,.614,0,.321,.934,7.982,iron,"metal")
	var a=Vector3(81.,.145,0)
	p.tube(a+Vector3.UP*.525,2.443,1.05,slab,true)
	for i in 4:
		p.tube(a+Vector3.UP*(2.05+i*2.),1.767-.13*i,2.,rust if i%2 else trim,true)
	p.tube(a+Vector3.UP*9.196,2.117,.294,iron)
	p.tube(a+Vector3.UP*10.114,.734,1.692,beacon_red)
	p.tube(a+Vector3.UP*11.017,1.15,.238,iron)
	p.tube(a+Vector3.UP*11.85,.059,1.614,iron)
	for i in 12:
		var n=Vector3(cos(i*PI/6.),0.,sin(i*PI/6.))
		p.box(a+n*1.964+Vector3.UP*9.795,Vector3(.06,.953,.06),iron)
		p.box(a+n*1.942+Vector3.UP*10.274,Vector3(.069,.063,1.053),iron,"",-i*PI/6.)
	p.lamp(a+Vector3.UP*10.37,"ff3e20",5.1,4.6)
