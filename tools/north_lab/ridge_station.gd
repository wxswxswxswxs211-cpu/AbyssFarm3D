extends "res://coast_sites.gd"
# Rescue cabin on the dry shelf above the lip. The attic is reached from
# inside the open south porch, even in snow and without a jump.
const R=preload("res://ridge_plan.gd")
const A=R.ORIGIN+R.HUT
const FOOT=Rect2(-4.32,-4.05,8.64,8.1)
const PORCH=Rect2(-3.12,4.05,6.24,1.87)
const ROOF=Rect2(-4.806,-4.54,9.612,9.08)
const BASE=.129
const LOFT=3.009
const KEY="tang_ridge"
const CASE=Vector3(-.32,LOFT+.948,3.497)
const SEAT=Vector3(-2.09,.631,4.558)
const STOCK={
	KEY:["hengdao",A+CASE+Vector3(.0,.004,.0)],
	"pet_ridge":["pet",A+Vector3(-3.443,.982,-2.966)],
	"can_a_ridge":["can_a",A+Vector3(-3.082,.982,-2.958)]
}
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BOUNDS=Rect2(A.x-4.32,A.z-4.05,8.64,8.1)
var pine
var dark
var bronze
var oxide
var chalk
var wall
var wax
var felt
var tin
const OVEN=Vector3(-3.504,BASE,-.21)
var stove={"f":0.,"kind":false,"loaded":false,"on":false}
var heat=.0

func state():
	return {"fire":[stove.f,stove.kind,stove.on,stove.loaded],"heat":heat}

func valid(d):
	if not d.has("ridge_watch"):return not d.has("watch_fire")
	if not is_same(d.ridge_watch,true):return false
	var saved=d.get("watch_fire")
	if not saved is Dictionary or not saved.get("fire") is Array or saved.fire.size()!=4:return false
	if typeof(saved.get("heat")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(saved.heat)) or saved.heat<.0 or saved.heat>1.:return false
	return preload("res://life.gd").normalize_stoves([saved.fire],1)!=null

func restore(g,d):
	var saved=d.get("watch_fire",{"fire":[.0,false,false,false],"heat":.0})
	heat=saved.heat
	stove.f=saved.fire[0];stove.kind=saved.fire[1];stove.on=saved.fire[2];stove.loaded=saved.fire[3]
	g.life.sync_stove(stove)

func stream(g,where):
	var d=where.distance_squared_to(R.xz(A))
	if d>722.*722. and p:
		for key in ["light","logs","flame","p","smoke"]:stove.erase(key)
		p.free()
		p=null
	if p or d>669.*669.:return
	p=Props.new()
	p.name="UpperWatch"
	g.zone.add_child(p)
	p.position=A
	p.setup(g.zone)
	palette(g.zone,1)
	pine=g.zone.surf("a3855d","wood")
	dark=g.zone.surf("4b4137","wood")
	bronze=g.zone.surf("bfa674","steel")
	oxide=g.zone.surf("673933","wood")
	chalk=g.zone.surf("ded0ad","lime")
	wall=g.zone.surf("766449","wood")
	wax=g.zone.surf("efc077","",true)
	felt=g.zone.surf("672c28","cloth")
	tin=g.zone.surf("454f4b","steel")
	frame()
	roof()
	porch()
	stairs()
	inside()
	kettle(g)
	casework()
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roof_bounds(list,eye):
	if not p or eye.distance_squared_to(R.xz(A))>165.*165.:return
	list.append(Rect2(ROOF.position+R.xz(A),ROOF.size))
	list.append(Rect2(PORCH.position+R.xz(A),PORCH.size))

func shelter(pos):
	var off=pos-A
	var q=R.xz(off)
	return (ROOF.has_point(q) and off.y<7.75-absf(q.x)*.591) or (PORCH.has_point(q) and off.y<2.942-(q.y-4.)*.221)

func bench(g):
	if not p or (A+SEAT).distance_squared_to(g.pawn.position)>5.:return null
	return [A+SEAT,1.]

func lumber(at,ext,mat,angle,surface=""):
	p.bucket(mat).append(Transform3D(angle.scaled_local(ext),at))
	if surface:p.block(at,ext,surface,angle)

# The openings are cuts in the wall, not quads covering solid material.
# Offsets are in local metres along the wall measured from the centre.
func panel(front,facing,level,windows):
	var a=-4.29 if front else -3.94
	var end=-a
	var base=BASE if level==0 else LOFT
	var top=LOFT if level==0 else 5.071
	var angle=Basis.IDENTITY if front else Basis(Y,PI*.5)
	var center=Z*facing*3.986 if front else X*facing*4.25
	var tone=wall if level==0 else pine
	for rect in windows:
		var left=rect[0]-rect[1]*.5
		var right=left+rect[1]
		var low=base+rect[2]
		var high=low+rect[3]
		var mid=center+angle.x*rect[0]
		if left>a:lumber(center+angle.x*((a+left)*.5)+Y*((base+top)*.5),Vector3(left-a,top-base,.15),tone,angle,"wood")
		if low>base:lumber(mid+Y*((base+low)*.5),Vector3(rect[1],low-base,.15),tone,angle,"wood")
		if top>high:lumber(mid+Y*((high+top)*.5),Vector3(rect[1],top-high,.15),tone,angle,"wood")
		for side in [-1.,1.]:
			lumber(mid+angle.x*(side*(rect[1]*.5+.041))+Y*((high+low)*.5),Vector3(.096,rect[3]+.191,.211),dark,angle)
		lumber(mid+Y*(high+.049),Vector3(rect[1]+.202,.103,.225),dark,angle)
		if low>base:
			lumber(mid+Y*(low-.033),Vector3(rect[1]+.258,.087,.306),pine,angle)
			lumber(mid+Y*((high+low)*.5),Vector3(.056,rect[3],.104),dark,angle)
			lumber(mid+Y*(high-.32),Vector3(rect[1],.059,.11),dark,angle)
			# Window frames block the capsule. Open panes leave a sightline.
			p.block(mid+Y*(high-.32),Vector3(rect[1],.065,.08),"wood",angle)
			lumber(mid+angle.z*(.116*facing)+Y*(low+.026),Vector3(rect[1]+.12,.054,.087),frost,angle)
			if front and level==0:
				for s in [-1.,1.]:
					var shutter=mid+angle.x*(s*(rect[1]*.5+.35))+angle.z*.117*facing+Y*((high+low)*.5)
					lumber(shutter,Vector3(.458,rect[3]+.085,.07),oxide,angle)
					for y in [-.348,.348]:lumber(shutter+angle.z*.047*facing+Y*y,Vector3(.501,.072,.042),dark,angle)
		a=right
	if end>a:lumber(center+angle.x*((a+end)*.5)+Y*((base+top)*.5),Vector3(end-a,top-base,.15),tone,angle,"wood")

func frame():
	box(0.,-.128,.0,8.82,.41,8.277,slab,"stone")
	box(0.,.103,.0,8.63,.052,8.058,pine,"wood")
	for i in range(-12,13):
		box(i*.336,.133,.0,.016,.008,7.96,wall)
	panel(true,1.,0,[[-2.37,1.336,.94,1.119],[.0,1.624,0.,2.347],[2.42,1.296,.94,1.119]])
	panel(true,-1.,0,[[-2.431,1.938,1.,1.2],[.373,1.246,1.05,1.15]])
	panel(true,1.,1,[[-2.556,1.053,.768,1.024],[2.412,1.07,.768,1.024]])
	panel(true,-1.,1,[[-.361,2.819,.638,1.179]])
	for side in [-1.,1.]:
		panel(false,side,0,[[-2.1,1.663,1.,1.073],[1.911,1.542,.962,1.11]] if side<0. else [])
		panel(false,side,1,[[-1.759,1.938,.712,1.094]] if side<0. else [[-2.62,1.666,.71,1.073]])
		for s in [-1.,1.]:
			box(side*4.239,2.589,s*3.951,.271,5.022,.279,dark)
		for y in [.246,2.851,4.979]:
			box(4.332*side,y,0.,.089,.172,8.185,dark)
			if side<0. or y>.5:box(0.,y,4.087*side,8.728,.172,.093,dark)
		for x in [-3.728,-1.293,1.284,3.752]:box(x,2.491,side*4.082,.112,4.648,.102,dark)
	# Upstairs floor and stairwell, one collider per unbroken span.
	box(-1.159,LOFT-.106,0.,6.232,.212,7.934,wall,"wood")
	box(3.086,LOFT-.107,-3.068,2.271,.214,1.816,wall,"wood")
	box(3.086,LOFT-.107,3.376,2.271,.214,1.162,wall,"wood")
	for z in [-3.316,-1.65,.14,1.765,3.34]:
		box(-1.102,LOFT-.292,z,6.232,.195,.188,dark)
		box(-1.102,LOFT+.005,z,6.232,.009,.029,dark)
	for z in [-2.932,2.766]:
		box(-2.32,1.476,z,.166,2.819,.166,dark,"wood")

func roof():
	# Filled gables with narrow vertical timber boards, enclosed by flashing.
	var pitch=.609
	var rise=2.655
	var peak=5.071+rise
	for s in [-1.,1.]:
		for i in range(-17,18):
			var x=i*.245
			var span=rise-pitch*absf(x)
			box(x,5.051+span*.5,3.99*s,.2455,span+.04,.149,[pine,wall,wall,pine][posmod(i,4)])
		box(0.,6.307,s*4.062,.193,2.624,.137,dark)
		p.block(Vector3(0.,5.85,3.976*s),Vector3(5.63,1.689,.134),"wood")
		p.block(Vector3(0.,7.086,3.976*s),Vector3(2.39,.913,.134),"wood")
		var frame_=Basis(Z,-s*atan(pitch))
		var at=Vector3(2.399*s,peak-pitch*2.399,.0)
		var size=Vector3(5.626,.143,9.103)
		lumber(at,size,tin,frame_,"metal")
		lumber(at+frame_.y*.098,Vector3(5.616,.075,9.073),frost,frame_)
		for i in range(-12,13):
			lumber(at+Z*(i*.355)+frame_.y*.084,Vector3(5.593,.054,.046),iron,frame_)
		for z in [-4.529,4.529,-3.065,-.613,1.711,3.59]:
			lumber(at+Z*z-frame_.y*.144,Vector3(5.642,.208,.154),oxide if absf(z)>4. else dark,frame_)
		box(s*4.759,4.741,0.,.154,.225,9.162,dark)
		box(s*4.788,4.811,0.,.194,.064,9.184,iron)
		box(0.,4.864,s*3.724,8.471,.21,.201,dark)
		for dx in [-1.,1.]:
			p.strut(Vector3(0.,6.845,s*3.731),Vector3(dx*1.976,4.855,s*3.731),.1,wall)
	box(0.,peak+.09,.0,.184,.168,9.19,iron)
	p.tube(Vector3(-3.741,5.116,-1.598),.126,4.672,ink)
	p.tube(Vector3(-3.741,7.409,-1.598),.214,.121,iron)
	# Small weather vane on the ridge.
	p.tube(Vector3(.0,8.416,-2.189),.034,1.324,iron)
	p.strut(Vector3(-.691,8.965,-2.189),Vector3(.721,8.965,-2.189),.044,bronze)
	for s in [-1.,1.]:
		p.strut(Vector3(.722,8.965,-2.189),Vector3(.46,8.965+s*.113,-2.189),.056,bronze)
		p.strut(Vector3(-.415,8.965,-2.189),Vector3(-.762,8.965+s*.21,-2.189),.057,oxide)

func porch():
	box(0.,.045,4.986,6.258,.164,1.875,wall,"wood")
	for x in [-2.917,2.917]:
		box(x,1.38,5.729,.177,2.744,.173,dark,"wood")
		p.strut(Vector3(x,2.62,4.167),Vector3(x,2.73,5.96),.089,dark)
		p.strut(Vector3(x,1.897,5.737),Vector3(x*.73,2.648,5.737),.113,wall)
	var pitch=Basis(X,.187)
	lumber(Vector3(0.,2.805,5.216),Vector3(6.62,.122,2.44),tin,pitch,"metal")
	lumber(Vector3(0.,2.919,5.216),Vector3(6.62,.132,2.44),frost,pitch)
	box(0.,2.474,6.377,6.624,.214,.116,oxide)
	box(0.,3.578,4.104,2.404,.508,.115,tin)
	p.sign_text("双针岭   /   巡护站",Vector3(.0,3.582,4.173),.207,"ead7ae")
	box(.0,2.61,4.608,.354,.083,.159,wax)
	p.lamp(Vector3(0.,2.275,4.793),Color("ffdfae"),5.6,1.149,.04)
	# An open door secured against the front wall, fitted with hinges.
	var leaf=Basis(Y,-.24)
	var q=Vector3(1.685,1.286,4.331)
	lumber(q,Vector3(1.542,2.269,.094),oxide,leaf,"wood")
	for d in [-.787,.786]:lumber(q+Y*d+leaf.z*.052,Vector3(1.548,.089,.026),iron,leaf)
	lumber(q+leaf.z*.108+leaf.x*.587-Y*.07,Vector3(.036,.253,.128),bronze,leaf)
	for i in 4:p.box(SEAT+Z*((i-1.5)*.132)-Y*.035,Vector3(1.565,.07,.123),pine)
	p.block(SEAT-Y*.25,Vector3(1.538,.5,.485),"wood")
	for s in [-1.,1.]:
		p.box(SEAT+X*(.642*s)-Y*.263,Vector3(.119,.494,.45),dark)
		p.box(SEAT+X*(.642*s)-Z*.21,Vector3(.112,.783,.092),dark)
	p.box(SEAT-Z*.213+Y*.219,Vector3(1.579,.229,.084),wall)

func stairs():
	var dy=(LOFT-BASE)/16.
	var width=1.628
	for i in 16:
		var z=2.667-(i+.5)*.302
		var y=BASE+dy*(i+1)
		box(3.052,y-.051,z,width,.102,.299,pine if i%3 else bark)
		box(3.052,y-.087,z+.12,width,.176,.059,dark)
	var slant=Basis(X,atan(dy/.302))
	var extent=Vector2(.302,dy).length()*16.
	lumber(Vector3(3.052,(BASE+LOFT)*.5-.081,.251),Vector3(width,.182,extent),dark,slant,"wood")
	for s in [-1.,1.]:
		var x=3.052+s*.804
		lumber(Vector3(x,(BASE+LOFT)*.5-.178,.251),Vector3(.092,.259,extent+.131),dark,slant)
		lumber(Vector3(x,(BASE+LOFT)*.5+.891,.251),Vector3(.082,.102,extent),wall,slant)
		for i in range(0,17,4):box(x,BASE+i*dy+.337,2.667-i*.302,.08,1.126,.077,wall)
		if s<0.:
			# Four upright spans end flush with the newels. A tilted rail-sized
			# box would project beyond both ends into the turning space.
			for i in 4:
				var at=Vector3(x,BASE+(i*4+2)*dy+.345,2.667-(i*4+2)*.302)
				p.block(at,Vector3(.107,1.15,1.208),"wood")
	# The landing above the stair remains a clear 1.7 m across.
	for i in 5:box(1.918,LOFT+.462,-2.107+i*1.18,.093,1.117,.081,dark)
	box(1.918,LOFT+.89,.247,.104,.124,4.902,wall)
	box(1.918,LOFT+.422,.247,.066,.068,4.902,wall)
	p.block(Vector3(1.918,LOFT+.488,.247),Vector3(.118,.984,4.836),"wood")
	box(3.02,LOFT+.462,2.882,2.177,.092,.095,wall)
	box(3.02,LOFT+.892,2.882,2.177,.134,.112,pine)
	p.block(Vector3(3.02,LOFT+.481,2.882),Vector3(2.177,.963,.117),"wood")
	for x in [2.095,3.922]:box(x,LOFT+.463,2.882,.092,1.111,.101,dark)

func kettle(g):
	# The same warm-up, ignition and fuel rules as the valley clinic. Keep
	# the fire state independent of district streaming and historical indices.
	box(-3.966,1.136,OVEN.z,.124,2.014,1.664,slab,"stone")
	box(-3.374,BASE+.009,OVEN.z,1.155,.021,1.65,iron)
	var pipe=OVEN-X*.154
	p.box(pipe+Y*4.566,Vector3(.445,3.459,.426),slab,"stone")
	p.box(pipe+Y*6.271,Vector3(.58,.141,.58),iron)
	p.tube(pipe+Y*6.481,.162,.34,tin)
	p.tube(pipe+Y*6.655,.187,.046,iron)
	stove.merge(g.life.furnace(A+OVEN,PI*.5,p,2.826),false)
	var smoke=preload("res://road_hut.gd").flue()
	smoke.position=pipe+Y*6.692
	p.add_child(smoke)
	stove.smoke=smoke
	g.life.sync_stove(stove)

func inside():
	# A ranger's table facing the back window. The western work surface
	# carries physical supplies. A topographic field sketch sits beside it.
	box(-2.364,.921,-3.19,3.062,.117,1.052,pine,"wood")
	for x in [-3.692,-1.013]:
		for z in [-3.554,-2.81]:box(x,.512,z,.11,.781,.113,dark,"wood")
	p.prop("desk_phone",Vector3(-1.129,.985,-3.33),.231,.53,false)
	box(-2.055,.988,-3.131,1.02,.015,.678,chalk)
	for i in 7:
		p.strut(Vector3(-2.541+i*.155,1.,-3.459),Vector3(-2.541+i*.155,1.,-2.794),.0054,slate)
	for i in 4:
		p.strut(Vector3(-2.55,1.,-3.392+i*.177),Vector3(-1.558,1.,-3.392+i*.177),.0054,slate)
	for i in 15:
		var a=Vector3(-2.25+.097*cos(i*.912),1.009,-3.414+i*.0396)
		var b=Vector3(-2.25+.097*cos((i+1)*.912),1.009,-3.414+(i+1)*.0396)
		p.strut(a,b,.016,slate)
	box(-2.572,1.014,-3.032,.017,.021,.185,oxide,"",-.458)
	p.prop("Box_wood",Vector3(-3.523,BASE,1.59),.681,.084)
	p.prop("Box",Vector3(-3.648,.812,1.602),.331,-.068,false)
	# Lamps at the map, the stair and the desk in the attic.
	for q in [Vector3(-1.829,2.49,-2.511),Vector3(2.731,4.497,-3.435),Vector3(-.292,5.211,2.619)]:
		p.tube(q+Y*.081,.209,.099,tin)
		p.tube(q-Y*.048,.123,.174,wax)
		p.lamp(q-Y*.211,Color("ffdaaa"),6.855,1.759,.611)
	p.strut(Vector3(2.872,4.615,-3.722),Vector3(2.731,4.609,-3.435),.054,iron)
	p.strut(Vector3(-1.829,2.705,-2.511),Vector3(-1.829,2.518,-2.511),.038,dark)
	p.strut(Vector3(-.292,5.213,2.619),Vector3(-.292,7.51,2.619),.034,iron)
	box(1.102,1.722,3.844,.726,.244,.036,tin)
	p.sign_text("阁 楼    →",Vector3(1.102,1.722,3.808),.106,"e1dbb4",PI)
	box(.341,1.761,-3.861,.836,.233,.047,tin)
	p.sign_text("值 班 室",Vector3(.341,1.761,-3.832),.11)
	p.prop("file_cabinet_large_open",Vector3(-3.641,LOFT,-2.51),1.556,1.484)
	p.prop("Box_wood",Vector3(-1.8,LOFT,-3.084),.706,-.156)
	box(-3.178,LOFT+.128,1.67,.916,.247,1.572,dark,"wood")
	box(-3.178,LOFT+.297,1.67,.936,.094,1.598,slate)
	for i in 4:
		var q=Vector3(-2.34+i*.326,LOFT+.628,3.682)
		p.box(q,Vector3(.225,.198,.233),wall)
		p.box(q+Vector3(.0,.082,-.126),Vector3(.161,.039,.027),bronze)
	# A tied stack of survey rods on the north wall.
	for i in 5:
		var q=Vector3(-1.89+i*.081,.141,-3.651)
		p.strut(q,q+Vector3(-.32,1.661+i*.136,-.132),.055,pine)
		for u in [1.25,1.4]:p.box(q+Vector3(-.242,u,-.095),Vector3(.081,.063,.09),rust)

func casework():
	# Dark rim, velvet bed, two catches, old survey seal. The blade is
	# spawned solely through the save-aware pickup, never baked into the box.
	var q=CASE
	p.box(q-Y*.12,Vector3(1.93,.176,.627),dark)
	p.box(q-Y*.016,Vector3(1.856,.032,.586),felt)
	p.block(q-Y*.107,Vector3(1.93,.214,.627),"wood")
	for side in [-1.,1.]:
		p.box(q+X*side*.843-Y*.553,Vector3(.163,.775,.486),wall,"wood")
		p.box(q+X*side*.941,Vector3(.041,.117,.606),pine)
		p.box(q+X*side*.567-Z*.318-Y*.07,Vector3(.079,.118,.033),bronze)
		p.box(q+Z*side*.292+Y*.013,Vector3(1.87,.052,.027),bark)
		p.box(q+X*side*.779+Z*.271+Y*.215,Vector3(.036,.41,.025),iron)
	p.box(q+Z*.295+Y*.282,Vector3(1.908,.566,.05),dark)
	p.box(q+Z*.258+Y*.29,Vector3(1.821,.474,.036),oxide)
	p.box(q+Z*.227+Y*.291,Vector3(.776,.212,.027),bronze)
	p.sign_text("唐  横  刀",q+Z*.207+Y*.296,.119,"2f2821",PI)
	p.box(q-Y*.766,Vector3(1.631,.19,.41),wall)
	for i in 11:
		var mat=[oxide,wall,tin,dark,slate][i%5]
		var h=.202+.142*(.5+.5*cos(i*2.76))
		p.box(q+Vector3(.411-i*.087,-.673+h*.5,.012),Vector3(.08,h,.247),mat)
		p.box(q+Vector3(.411-i*.087,-.611,-.114),Vector3(.075,.016,.01),bronze)
	p.box(q-Y*.931-Z*.818,Vector3(2.745,.012,.876),felt)
	for s in [-1.,1.]:
		p.box(q-Y*.924-Z*(.818+.358*s),Vector3(2.633,.005,.041),bronze)
