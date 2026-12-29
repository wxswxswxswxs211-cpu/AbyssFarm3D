extends RefCounted
# Northern heating network, repair bay 04. Static details use the existing
# MultiMesh batches. Only the two gates, lamps and loose items are dynamic.
const PLAN=preload("res://service_plan.gd")
var line
var z
var oxide
var moss
var white
var amber
var slab
var black
var yellow
var timber
var rust

static func build(tools):
	var a=new()
	a.line=tools
	a.z=tools.z
	a.palette()
	a.fences()
	a.portal()
	a.freight()
	a.gantry()
	a.workshop()
	a.scrap()
	tools.finish()

func palette():
	oxide=z.surf("8d4033","steel")
	moss=z.surf("416566","steel")
	white=z.surf("d0c7a9","steel")
	amber=z.surf("f6bf74","",true)
	slab=z.surf("8e8778","concrete")
	black=z.surf("252b2c","steel")
	yellow=z.surf("cb903d","steel")
	timber=z.surf("966844","wood")
	rust=z.surf("70473b","steel")

func solid(p,size,mat,surface="metal"):
	line.piece(p,size,mat)
	z.collide(z,p,size).set_meta("surface",surface)

func fences():
	# Cast panels have recessed diamonds, low plinths and exposed footings.
	# Only the continuous concrete is solid. Do not bridge the gate mouths.
	for span in PLAN.WALLS:
		var start=PLAN.ground(span[0])
		var end=PLAN.ground(span[1])
		var axis=start.direction_to(end)
		var front=Vector3.FORWARD if axis.x else Vector3.RIGHT
		var length=start.distance_to(end)
		var n=ceili(length/3.12)
		var w=length/n
		var full=axis*length+front.abs()*.189
		z.collide(z,(start+end)*.5+Vector3.UP*.977,full+Vector3.UP*1.954).set_meta("surface","stone")
		for i in n:
			var top=1.92-.022*(i%3)
			var at=start+axis*(i+.5)*w
			var panel=axis*(w-.029)
			var broad=abs(front)
			line.piece(at+Vector3.UP*(top*.5),panel+broad*.163+Vector3.UP*top,slab)
			for h in [.18,.46,top-.135]:
				line.piece(at+Vector3.UP*h,panel+broad*.219+Vector3.UP*.108,slab)
			line.piece(at+Vector3.UP*(top+.044),panel+broad*.214+Vector3.UP*.091,line.frost)
			for s in [-1.,1.]:
				for j in 2:
					var p=at+axis*(j-.5)*w*.5+front*.083*s+Vector3.UP*1.122
					for k in [-1.,1.]:
						for v in [-1.,1.]:line.rod(p+axis*w*.224*k,p+Vector3.UP*.58*v,.057,slab)
			var foot=at-axis*w*.5
			line.piece(foot+Vector3.UP*.98,Vector3(.132,1.96,.227) if axis.x else Vector3(.227,1.96,.132),slab)
			line.piece(foot+Vector3.UP*.104,Vector3(.292,.208,.307),slab)
	# Corroded banner hung on the roadside, legible above the wreck.
	var header=Vector3(-131.986,1.12,-212.347)
	line.piece(header,Vector3(5.98,1.21,.066),rust)
	line.piece(header+Vector3.FORWARD*.04,Vector3(5.86,1.085,.033),moss)
	line.lettering("ТЕПЛОСЕТЬ   /   04",header+Vector3.FORWARD*.067,.48,"e0ca9e")
	for i in 4:
		line.piece(Vector3(-139.+i*.5,.78,-212.33),Vector3(.19,1.04,.08),oxide)

func lamp(p,dir):
	line.rod(p,p+dir*.48,.07,line.iron)
	line.piece(p+dir*.47,Vector3(.43,.096,.4),black)
	line.piece(p+dir*.47-Vector3.UP*.094,Vector3(.29,.131,.25),z.glass)
	var glow=z.light(p+dir*.57-Vector3.UP*.23,0.,6.6,"ffb769")
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=38.
	glow.distance_fade_length=14.
	z.streetlights.append(glow)

func plaque(at,angle,text,width,col):
	var dir=Vector3.BACK.rotated(Vector3.UP,angle)
	line.piece(at,Vector3(width,.638,.093),line.iron,angle)
	line.piece(at+dir*.052,Vector3(width-.071,.571,.031),col,angle)
	line.lettering(text,at+dir*.078,.347,"f5d79f",angle)

func portal():
	for i in 3:
		var center=PLAN.ground([PLAN.EAST,PLAN.NORTH,PLAN.WEST][i])
		var yaw=[PI*.5,PI,-PI*.5][i]
		var right=Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var out=Vector3.BACK.rotated(Vector3.UP,yaw)
		var half=1.55 if i==2 else PLAN.CLEAR
		for s in [-1.,1.]:
			var foot=center+right*s*(half+.097)
			solid(foot+Vector3.UP*1.535,Vector3(.19,3.07,.19),moss)
			for k in 4:
				line.piece(foot+Vector3.UP*(.26+k*.381),Vector3(.201,.165,.201),yellow)
			line.piece(foot+Vector3.UP*3.097,Vector3(.222,.094,.22),line.frost)
		var sign=center+Vector3.UP*2.74
		line.piece(sign,Vector3(half*2.48,.159,.211),rust,yaw)
		plaque(sign+out*.127,yaw,"ДВОР 04" if i!=2 else "КОТ. 3",half*2.36,oxide)
		plaque(sign-out*.126,yaw+PI,["КОТ. 3","ШОССЕ","ДОМ  14"][i],half*2.36,moss)
		lamp(sign+Vector3.UP*.41,out if i<2 else -out)
		for k in range(-1,2):
			line.piece(center+out*k*.94-Vector3.UP*.042,Vector3(half*2.,.096,.922),slab,yaw)
	# One exit cannot be closed. Connect the painted hanging sign to the
	# playground with a pale, chipped service path.
	for i in 13:
		var p=Vector3(-154.8-i*.881,-.032,-203.45-maxf(i-6.,0.)*.14)
		line.piece(p,Vector3(.866,.082,1.56),slab,.027*(i%3))
	for i in 5:
		var p=Vector3(-127.96,-.044,-213.5-i*.667)
		line.piece(p,Vector3(2.93,.103,.655),slab)

static func gate(z,index):
	var frame=Node3D.new()
	frame.name="WorksGate"+str(index)
	frame.rotation.y=PI*.5 if index==0 else PI
	frame.position=PLAN.ground(PLAN.EXITS[index])
	z.add_child(frame)
	var body=StaticBody3D.new()
	body.set_meta("surface","metal")
	frame.add_child(body)
	var w=PLAN.SPAN
	body.position=Vector3(-w*.5,0,0)
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(w,2.073,.103)
	collision.position=Vector3(w*.5,1.045,0)
	body.add_child(collision)
	z.box(collision.position,Vector3(w,2.07,.065),"365655","steel",false,body)
	for i in 10:
		z.box(Vector3(.091+i*.18,1.05,0),Vector3(.059,1.96,.082),"476465","steel",false,body)
	for h in [.145,1.08,1.981]:
		z.box(Vector3(.5*w,h,0),Vector3(w,.11,.117),"724d40","steel",false,body)
	for x in [.059,w-.059]:
		z.box(Vector3(x,1.058,0),Vector3(.099,2.046,.105),"684537","steel",false,body)
	for h in [.359,1.776]:
		z.box(Vector3(.009,h,0),Vector3(.19,.124,.164),"473735","steel",false,body)
	for s in [-1,1]:
		z.box(Vector3(w-.272,1.082,.09*s),Vector3(.303,.078,.094),"b58a4e","steel",false,body)
		z.box(Vector3(.91,1.534,.07*s),Vector3(.589,.39,.047),"c5b88b","steel",false,body)
		z.box(Vector3(.91,1.534,.097*s),Vector3(.51,.318,.016),"913e2b","steel",false,body)
		for mark in [-1.,0.,1.]:
			var strip=z.box(Vector3(.91+mark*.141,1.534,.117*s),Vector3(.073,.214,.027),"dcc391","steel",false,body)
			strip.rotation.z=-.4*s
	return {"body":body,"open":false,"width":w}

# The dark throats and octagonal rims point down the line of travel.
func pipe_row(foot,length,y,depth,finish):
	var left=foot+Vector3(0.,y,depth)
	var right=left+Vector3.RIGHT*length
	for i in 10:
		var spoke=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/10.)
		var p=left+spoke*.295
		var tangent=spoke.cross(Vector3.RIGHT)
		# Long shell facets, no filled front caps.
		var basis=Basis(Vector3.RIGHT,spoke,tangent*-1.)*Basis.from_scale(Vector3(length,.077,.205))
		line.parts_for(finish).append(Transform3D(basis,p+Vector3.RIGHT*length*.5))
		for end in [left,right]:
			line.rod(end+spoke*.299,end+spoke.rotated(Vector3.RIGHT,TAU/10.)*.299,.077,rust)
	for end in [left+Vector3.RIGHT*.218,right-Vector3.RIGHT*.218]:
		line.piece(end,Vector3(.091,.529,.552),black)

func freight():
	for box in PLAN.RACKS:
		var frame=PLAN.ground(box.position)
		var w=box.size.x
		for dx in [.619,w-.619]:
			line.piece(frame+Vector3(dx,.117,1.05),Vector3(.246,.224,2.31),timber)
			for dz in [.016,2.084]:
				line.piece(frame+Vector3(dx,.644,dz),Vector3(.121,1.288,.119),line.iron)
		for i in 3:
			for j in 3-i:
				var y=.533+i*.558
				var v=.395+i*.33+j*.655
				pipe_row(frame,w,y,v,rust if (i+j)%3 else moss)
				if j==0 and i==2:
					line.piece(frame+Vector3(w*.5,y+.325,v),Vector3(w-.13,.109,.277),line.frost)
		z.collide(z,frame+Vector3(w*.5,.56,1.05),Vector3(w,1.12,2.086)).set_meta("surface","metal")
		z.collide(z,frame+Vector3(w*.5,1.27,1.05),Vector3(w,.43,1.41)).set_meta("surface","metal")
		z.collide(z,frame+Vector3(w*.5,1.683,1.05),Vector3(w,.583,.724)).set_meta("surface","metal")
	var a=PLAN.SHIELDS[0]
	var at=PLAN.ground(a.get_center())
	solid(at+Vector3.UP*.959,Vector3(a.size.x,1.919,a.size.y),timber,"wood")
	for dx in [-1.134,0.,1.134]:
		var p=at+Vector3.RIGHT*dx
		for s in [-1.,1.]:
			for h in [.16,1.05,1.82]:
				line.piece(p+Vector3(0,h,s*.748),Vector3(1.118,.113,.069),line.metal)
			for x in [-.473,.473]:
				line.piece(p+Vector3(x,.96,s*.74),Vector3(.091,1.93,.057),line.iron)
			line.rod(p+Vector3(-.473,1.8,s*.748),p+Vector3(.473,.177,s*.748),.085,line.metal)
		line.piece(p+Vector3.UP*1.958,Vector3(1.115,.087,a.size.y),line.frost)
	var b=PLAN.SHIELDS[1]
	for s in [-1.,1.]:
		var p=PLAN.ground(b.get_center())+Vector3.RIGHT*s*1.226
		solid(p+Vector3.UP*.199,Vector3(2.425,.397,.71),slab,"stone")
		solid(p+Vector3.UP*.687,Vector3(2.425,.606,.351),slab,"stone")
		for k in 7:
			for d in [-1,1]:
				line.rod(p+Vector3(-1.09+.32*k,.443,.193*d),p+Vector3(-.867+.32*k,.949,.193*d),.153,oxide if k%2 else white)
		line.piece(p+Vector3.UP*1.024,Vector3(2.411,.098,.361),line.frost)
	# Empty marine crate. Ribbing, door bars and factory number distinguish
	# this sealed unit from the human-sized green gates.
	var c=PLAN.ground(PLAN.BOX.get_center())
	solid(c+Vector3.UP*1.243,Vector3(PLAN.BOX.size.x,2.484,PLAN.BOX.size.y),oxide)
	for h in [.12,2.36]:
		line.piece(c+Vector3.UP*h,Vector3(7.79,.157,2.827),rust)
	for i in 30:
		line.piece(c+Vector3(-3.632+i*.25,1.245,0.),Vector3(.091,2.137,2.817),rust)
	for dx in [-3.88,3.88]:
		for i in 4:
			line.piece(c+Vector3(dx,1.241,-1.15+i*.766),Vector3(.078,2.194,.061),line.iron)
	line.piece(c+Vector3.UP*2.527,Vector3(7.67,.125,2.76),line.frost)
	line.lettering("МПС   0432",c+Vector3(-2.46,1.85,-1.418),.383,"d8c59e")

func gantry():
	# Twin A-frames straddle the main lane, with exposed riveted gussets,
	# ladder and an offset travelling tackle over the timber cases.
	for x in PLAN.SUPPORTS:
		var head=Vector3(x,6.71,-205.34)
		for depth in PLAN.POSTS:
			var base=Vector3(x,0.,depth)
			solid(base+Vector3.UP*.247,Vector3(.779,.494,.965),slab,"stone")
			var strut=z.collide(z,(base+head)*.5,Vector3(.422,.435,base.distance_to(head)))
			strut.look_at(head)
			strut.set_meta("surface","metal")
			line.rod(base,head,.393,oxide)
			line.rod(base+Vector3.RIGHT*.185,head+Vector3.RIGHT*.185,.053,rust)
			for j in 5:
				var low=base.lerp(head,.083+j*.053)
				line.rod(low,low.lerp(head,.029),.411,white)
		for h in [3.19,5.42,6.236]:
			line.piece(Vector3(x,h,-205.34),Vector3(.394,.237,(6.78-h)*.647+.278),oxide)
		for j in 12:
			line.piece(head+Vector3(-.231,-.59-j*.218,.25),Vector3(.109,.038,.47),line.iron)
	for h in [6.345,7.553]:
		line.piece(Vector3(-133.825,h,-205.34),Vector3(21.37,.217,.768),oxide)
	for j in 19:
		var p=Vector3(-144.33+1.1*j,6.364,-205.34)
		for offset in [-.315,.315]:
			var a=p+Vector3.BACK*offset
			line.rod(a+Vector3.UP*(1.15 if j%2 else .0),a+Vector3(1.1,0. if j%2 else 1.15,0.),.141,oxide)
		if j%2==0:line.piece(p+Vector3.UP*.558,Vector3(.152,1.19,.762),rust)
	line.piece(Vector3(-133.825,7.71,-205.34),Vector3(21.35,.108,.768),line.frost)
	plaque(Vector3(-133.64,6.958,-205.8),PI,"КРАН  5 т",3.63,moss)
	var point=Vector3(-138.475,6.137,-205.34)
	line.piece(point,Vector3(1.477,.56,1.06),yellow)
	for s in [-1,1]:
		line.piece(point+Vector3(.407*s,0,0),Vector3(.199,.581,1.094),black)
		line.rod(point+Vector3(.46*s,0.,0),point+Vector3(.124*s,-2.32,0),.036,black)
	line.piece(point-Vector3.UP*2.396,Vector3(.423,.481,.33),yellow)
	for i in 9:
		var a=Vector3.UP.rotated(Vector3.BACK,-TAU*i/12.)*.262
		var hook=point-Vector3.UP*2.879
		line.rod(hook+a,hook+a.rotated(Vector3.BACK,-TAU/12.),.085,black)
	lamp(Vector3(-124,4.05,-205.34),Vector3.RIGHT)

func workshop():
	preload("res://garage_bays.gd").fit(z,z,true)
	var center=PLAN.ground(PLAN.BAY.get_center())
	var back=Vector3(-135.6,0.,-196.941)
	var front=Vector3(-135.6,0.,-202.21)
	solid(back+Vector3.UP*1.825,Vector3(13.2,3.65,.265),z.surf("986954","brick"),"stone")
	line.piece(back+Vector3(0,.451,-.157),Vector3(13.19,.902,.087),slab)
	for side in [-1.,1.]:
		var rail=center+Vector3.RIGHT*side*6.426
		solid(rail+Vector3.UP*.731,Vector3(.205,1.462,5.412),slab,"stone")
		for k in 6:
			line.piece(rail+Vector3(0,2.52,-2.625+k*1.053),Vector3(.113,2.13,.123),moss)
		line.piece(rail+Vector3.UP*2.641,Vector3(.134,.098,5.353),moss)
		line.piece(rail+Vector3.UP*3.196,Vector3(.169,.687,5.428),rust)
		for step in [-3.035,-.046,2.63]:
			line.piece(rail+Vector3(0,1.468,step),Vector3(.289,.087,.409),line.frost)
	for x in [-6.43,-2.24,2.24,6.43]:
		var p=front+Vector3.RIGHT*x
		solid(p+Vector3.UP*1.791,Vector3(.217,3.578,.217),moss)
		for j in 5:line.piece(p+Vector3.UP*(.183+.326*j),Vector3(.228,.112,.232),white)
		for s in [-1.,1.]:
			if absf(x+s)<6.6:line.rod(p+Vector3.UP*2.55,p+Vector3(s*.92,3.36,0),.122,moss)
		line.piece(p+Vector3(0.,3.358,2.6),Vector3(.089,.203,5.25),rust)
	line.piece(front+Vector3.UP*3.439,Vector3(13.29,.397,.277),moss)
	solid(center+Vector3.UP*3.627,Vector3(13.2,.159,5.8),line.dark)
	for i in 70:
		line.piece(center+Vector3(-6.515+.189*i,3.736,0),Vector3(.064,.089,5.81),moss)
	line.piece(center+Vector3.UP*3.832,Vector3(13.22,.141,5.835),line.frost)
	for i in 8:
		line.piece(center+Vector3(-5.76+i*1.648,-.035,0.),Vector3(1.63,.096,5.8),slab)
	plaque(front+Vector3(0,3.341,-.183),PI,"МАСТЕРСКАЯ",4.179,oxide)
	for dx in [-4.27,.0,4.27]:
		var bulb=center+Vector3(dx,3.081,-.048)
		line.piece(bulb,Vector3(1.55,.155,.41),line.dark)
		line.piece(bulb-Vector3.UP*.101,Vector3(1.421,.075,.223),amber if dx==0. else z.glass)
		if dx==0.:
			z.light(bulb-Vector3.UP*.318,1.87,5.1,"ffba7e")
		else:z.streetlights.append(z.light(bulb-Vector3.UP*.255,0.,4.51,"ffd192"))
	# The plank deck and wall rail have independent contact fields so
	# their details survive at the normal first-person working distance.
	var at=PLAN.BENCH
	var kit=preload("res://workshop_stock.gd")
	z.collide(z,at-Vector3.UP*.056,Vector3(3.78,.112,.901)).set_meta("surface","wood")
	z.collide(z,at-Vector3.UP*.502,Vector3(3.53,.74,.828)).set_meta("surface","wood")
	kit.place(z,z,"bay_bench",at-Vector3.UP*.882,PI)
	kit.place(z,z,"bay_spanners",at+Vector3(.0,.181,.498),PI)
	kit.place(z,z,"bay_vice",at+Vector3(1.373,.0,-.027),PI)
	z.collide(z,at+Vector3(1.373,.157,-.073),Vector3(.291,.314,.427)).set_meta("surface","metal")
	z.put("Box_wood",at.x-.742,at.z-.01,.404,.284,-.069)
	z.light(at+Vector3(.05,1.357,-.192),1.024,3.45,"f4e4bd")
	z.put("Metal_cabinet_1",-140.93,-197.79,2.121,.014,PI,true)
	z.put("Barrel_1",-130.18,-197.74,.952,.016,.048,true)
	z.put("Barrel_1",-130.63,-198.477,.924,.016,-.132,true)
	z.put("mug",-135.008,-197.393,.124,.896,-.62)
	z.put("circular_desklamp",-136.959,-197.461,.426,.896,2.66)
	for i in 2:
		var h=1.21+i*.52
		var a=back+Vector3(2.075,h,-.32)
		line.rod(a,back+Vector3(6.434,h,-.32),.147,yellow)
		line.rod(a,a-Vector3.UP*h,.151,yellow)
	line.piece(back+Vector3(4.71,2.563,-.228),Vector3(1.403,.708,.081),white)
	line.lettering("220 В",back+Vector3(4.71,2.568,-.282),.393,"96362c")

func scrap():
	# Leave the gap through the tall stacks clear for the yard worker.
	z.put("Box_wood",-147.23,-198.1,1.114,.018,.062,true)
	z.put("Palet_stack",-149.18,-198.099,.901,.016,-.069,true)
	z.put("Barrel_1",-146.21,-198.389,1.026,.013,-.2,true)
	z.put("GarbageBag",-152.3,-210.978,.763,.015,.417)
	z.put("Bags_1",-151.665,-210.638,.466,.018,.091)
	z.put("Barrel_1",-114.358,-210.823,.985,.014,.2,true)
	z.put("metaltrashcan_beaten_filled",-115.37,-210.84,.964,.02,.61,true)
	z.put("Box_wood",-114.264,-199.057,.921,.018,.223,true)
	z.put("Palet_stack",-115.54,-199.294,.457,.013,-.068,true)
	# Weathered walk plates end at the cinder lane. Screen the map seam
	# beyond the back wall with a line of young spruce.
	for id in ["pine_tree_snow","tree04_winter"]:
		var poses=[]
		for j in 11:
			var who=0 if id=="pine_tree_snow" else 1
			var p=Vector3(-157.4+j*4.757+who*2.17,-.152,-191.5+(j%4)*1.815+who*3.075)
			var h=6.88+fmod(3.156*j+who*2.611,5.)
			poses.append(Transform3D(Basis(Vector3.UP,j*2.236+who).scaled(Vector3.ONE*h),p))
		line.scatter(id,poses,1.)
