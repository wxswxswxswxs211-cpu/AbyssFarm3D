extends RefCounted

const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var p
var a
var yellow
var lamp
var grey
var symbols=[]

func portal(at,yaw,text):
	var f=Basis(Y,yaw)
	var right=f.x
	var front=f.z
	for k in [-1.,1.]:
		var b=at+right*9.58*k
		p.box(b+Y*3.317,Vector3(.671,6.87,8.16),a.stone,"stone",yaw)
		for h in [1.31,4.94,5.38]:p.box(b+Y*h,Vector3(.712,.234,8.193),a.oxide,"",yaw)
		var c=at+right*6.11*k+front*6.11
		p.box(c+Y*.43,Vector3(.658,1.653,.673),a.iron,"metal",yaw)
		# The arms froze in their raised positions.
		var pivot=c+Y*.982
		var dir=Y*.95-right*k*.305
		for i in 11:p.strut(pivot+dir*i*.377,pivot+dir*(i+1)*.377,.128,a.offwhite if i%2 else a.oxide)
		p.box(pivot+Y*.286,Vector3(.352,.235,.654),a.glow,"",yaw)
		p.lamp(b+Y*5.891-right*2.*k+front*2.88,"ffce95",14.,2.76,.18)
	p.box(at+Y*6.49,Vector3(26.,.411,13.),a.stone,"stone",yaw)
	p.box(at+Y*6.776,Vector3(26.27,.16,13.22),a.zinc,"",yaw)
	p.box(at+Y*7.729+front*6.468,Vector3(24.1,2.012,.352),a.blue,"",yaw)
	for j in [-1.,1.]:p.box(at+Y*(7.724+j*.89)+front*6.661,Vector3(23.912,.094,.045),a.offwhite,"",yaw)
	p.sign_text(text,at+Y*7.745+front*6.685,1.186,"f0e9c4",yaw)
	for i in 4:
		var k=-6.6+i*4.4
		p.box(at+Y*6.21+right*k,Vector3(1.771,.15,.463),lamp,"",yaw)

func barricade(start,finish):
	var delta=finish-start
	var count=ceili(delta.length()/7.9)
	var axis=delta.normalized()
	var turn=atan2(-axis.z,axis.x)
	var span=delta.length()/count
	for j in count:
		var q=start+axis*(j+.5)*span
		p.box(q+Y*1.258,Vector3(span-.043,2.676,.186),a.stone,"stone",turn)
		p.box(q+Y*2.61,Vector3(span,.164,.26),a.dark,"",turn)
		p.box(q+Y*.325,Vector3(span,.711,.286),a.dark,"",turn)
		var b=q-axis*span*.5
		p.box(b+Y*1.42,Vector3(.345,3.066,.418),grey,"",turn)
		p.strut(b+Y*2.9,b+Y*3.58,.08,a.iron)
		for h in [2.97,3.227,3.519]:p.strut(b+Y*h,b+Y*h+axis*span,.03,a.iron)

func hazard(pos,turn=0.,size=1.):
	var f=Basis(Y,turn)
	var sign_=pos+Y*(1.821*size)
	p.box(pos+Y*size,Vector3(.079,2.36,.079)*size,a.iron,"metal",turn)
	p.box(sign_,Vector3(1.059,1.241,.076)*size,a.iron,"",turn)
	p.box(sign_+f.z*.041*size,Vector3(.974,1.158,.028)*size,yellow,"",turn)
	var centre=sign_+f.z*.072*size+Y*.104*size
	symbols.append(Transform3D(f.scaled_local(Vector3.ONE*size),centre))
	for side in [-1.,1.]:
		for v in [-1.,1.]:p.box(sign_+(f.z*.065+Y*(v*.521)+f.x*(side*.432))*size,Vector3(.043,.043,.026)*size,a.zinc,"",turn)
	p.sign_text("ОПАСНО",sign_+f.z*.067*size-Y*.364*size,.155*size,"2d2019",turn)

func badges():
	# A stamped trefoil made from arcs. Its middle must remain open at
	# the gate, even on a machine without this glyph in the UI font.
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_normal(Z)
	for i in 4:
		var span=TAU if i==3 else PI/3.
		var n=12 if i==3 else 6
		var radius=.063 if i==3 else .34
		for j in n:
			var u=i*TAU/3.+j*span/n
			var l=Vector3(cos(u),sin(u),0.)
			var b=Vector3(cos(u+span/n),sin(u+span/n),0.)
			var r=.0 if i==3 else .102
			for pt in [l*r,b*radius,l*radius]:mesh.add_vertex(pt)
			if r>.0:
				for pt in [l*r,b*r,b*radius]:mesh.add_vertex(pt)
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh.commit()
	batch.instance_count=symbols.size()
	for i in symbols.size():batch.set_instance_transform(i,symbols[i])
	var signs=MultiMeshInstance3D.new()
	signs.name="Trefoils"
	signs.multimesh=batch;signs.material_override=a.black
	signs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(signs)

func office(r,outpost):
	var t=r.get_center()
	var sx=r.size.x
	var sz=r.size.y
	var a0=Vector3(t.x,.0,t.y)
	var h=3.178 if outpost else 3.89
	var front=a0+Z*sz*.5
	var door=2.37 if outpost else 3.081
	var width=(sx-door)*.5
	var room=a.blue if outpost else a.copper
	# Leave a real floor flush with the yard and a clear main aisle.
	p.box(a0+Y*.009,Vector3(sx,.044,sz),grey,"stone")
	p.box(a0+Y*h,Vector3(sx+1.26,.287,sz+1.11),a.stone,"stone")
	p.box(a0+Y*(h+.146),Vector3(sx+1.336,.137,sz+1.325),a.iron)
	p.box(a0+Y*(h*.5)-Z*(sz*.5-.131),Vector3(sx,h,.284),room,"stone")
	for dir in [1.,-1.]:
		var near=front+dir*X*(door+width)*.5
		p.box(near+Y*.618,Vector3(width,1.25,.286),room,"stone")
		p.box(near+Y*(h-.297),Vector3(width,.595,.286),a.stone,"stone")
		p.box(near+Y*1.235,Vector3(width,.157,.496),a.stone)
		var edge=a0+dir*X*(sx*.5-.132)
		p.box(edge+Y*h*.5,Vector3(.273,h,sz),room,"stone")
		p.box(edge-X*.142*dir+Y*.57,Vector3(.066,1.137,sz),a.blue)
		for j in 5:
			var support=near+X*dir*(j/4.-.5)*(width-.12)
			p.box(support+Y*h*.5,Vector3(.19,h,.364),a.stone,"stone")
			if j<4 and (j+int(dir)+int(outpost))%3!=0:
				p.box(support+Y*(h*.5+.416)+X*dir*width*.122,Vector3(width*.25-.16,h-1.787,.039),a.window,"glass")
		p.box(near+Y*.206,Vector3(width,.35,.426),a.dark)
		var tube=a0+X*dir*(sx*.224)+Y*(h-.246)
		p.box(tube,Vector3(2.1,.154,.38),a.iron)
		p.box(tube-Y*.089,Vector3(1.916,.046,.274),lamp)
		p.lamp(tube-Y*.24,"f5d8ac",9.48,1.84,.582)
	p.box(front+Y*(h*.5+1.324),Vector3(door+.096,h-2.648,.296),a.stone,"stone")
	p.box(front+Y*(h-.297)+Z*.172,Vector3(door+2.15,.538,.096),a.blue)
	p.sign_text("КПП   1" if outpost else "САНЧАСТЬ   3",front+Y*(h-.297)+Z*.23,.389)
	p.box(front+Y*2.661+Z*.756,Vector3(door+2.305,.134,1.934),a.zinc)
	var desk=a0+Vector3(-sx*.244,.0,-sz*.163)
	p.box(desk+Y*.489,Vector3(4.516,.953,.888),a.blue,"wood")
	p.box(desk+Y*.997,Vector3(4.585,.084,.963),a.zinc,"metal")
	p.prop("desk_phone",desk+Vector3(-1.691,1.04,.0),.291,.407,false)
	p.prop("paper_stack",desk+Vector3(1.731,1.04,.0),.114,-.24,false)
	p.prop("file_cabinet_large_open",a0+Vector3(sx*.36,.039,-sz*.333),1.979,-.191)
	p.prop("metaltrashcan_beaten_filled",a0+Vector3(-sx*.416,.036,sz*.28),.763,-1.375)
	var shelf=a0+Vector3(sx*.278,.0,.24)
	p.box(shelf+Y*.472,Vector3(3.053,.948,1.004),a.iron,"metal")
	p.box(shelf+Y*.956,Vector3(3.146,.083,1.076),a.lime,"stone")
	for j in range(-2,3):
		p.box(shelf+Vector3(j*.582,.523,.51),Vector3(.523,.744,.037),a.blue)
		p.box(shelf+Vector3(j*.582,.707,.536),Vector3(.197,.067,.042),a.zinc)
	if outpost:
		p.prop("wall_clock",a0+Vector3(.0,1.97,-sz*.5+.415),.511,.0,false)
	else:
		p.prop("water_cooler",a0+Vector3(-sx*.402,.051,-sz*.382),1.456,.268)
		p.prop("couch_green",a0+Vector3(-sx*.342,.057,sz*.329),1.056,PI)
		p.prop("Box_wood",a0+Vector3(sx*.342,.041,sz*.297),.797,.114)
		var cross=front+Vector3(-5.13,h+1.38,.0)
		p.box(cross,Vector3(2.806,2.802,.22),a.offwhite)
		for sz_ in [Vector3(2.322,.755,.078),Vector3(.746,2.311,.084)]:p.box(cross+Z*.157,sz_,a.oxide)

func wires():
	# Gantries, ceramic insulators and slack lines along the eastern service yard.
	var last=[]
	for i in 4:
		var at=Vector3(123.+i*5.475,0.,-119.+i*47.62)
		for k in [-1.,1.]:
			for z in [-1.,1.]:
				var base=at+Vector3(3.6*k,.0,1.56*z)
				var top=at+Vector3(1.48*k,23.13,.84*z)
				p.strut(base,top,.281,a.iron)
				for j in 6:
					var q=base.lerp(top,j/6.)
					var b=base.lerp(top,(j+1)/6.)
					var dx=3.6-(j+1)*.353
					p.strut(q,b-X*k*2.*dx,.16,a.iron)
					p.strut(q,b-Z*z*(3.12-(j+1)*.24),.118,a.iron)
				p.box(base+Y*.649,Vector3(1.02,1.625,1.026),a.stone,"stone")
		var next=[]
		for row in 2:
			var here=at+Y*(18.28+row*4.136)
			p.strut(here-X*9.,here+X*9.,.326,a.iron)
			for dir in [-1.,1.]:
				for shift in [5.04,8.422]:
					var top=here+X*shift*dir
					var base=top-Y*1.86
					p.strut(top,base,.185,a.blue)
					for j in 7:p.box(top-Y*(.313+j*.221),Vector3(.412,.111,.416),a.offwhite)
					p.strut(top,here-Y*2.43+X*dir*1.61,.165,a.iron)
					if last:
						var old=last[next.size()]
						var prev=old
						for j in range(1,9):
							var t=j*.125
							var v=old.lerp(base,t)-Y*(4.36*sin(t*PI))
							p.strut(prev,v,.048,a.frame);prev=v
					next.append(base)
		last=next

func pipelines():
	# Run the district heating pipes above the yard. Supports leave
	# the through road and reaction route clear even in a tall wagon.
	for k in [-1.,1.]:
		var path=[Vector3(-140.,0.,-41.),Vector3(-140.,0.,30.),Vector3(-46.,0.,30.),Vector3(-46.,0.,26.)]
		for i in range(1,path.size()):
			var start=path[i-1]+Y*5.525
			var end=path[i]+Y*5.525
			var side=(end-start).normalized().cross(Y)
			var d=start.distance_to(end)
			var count=ceili(d/10.22)
			var axis=(end-start).normalized()
			var tint=a.zinc if k>0. else a.blue
			p.tube((start+end)*.5+side*k*.906,.698,d+.445,tint,false,axis)
			for j in count:
				var at=start.lerp(end,j/float(count))
				var rot=atan2(-side.z,side.x)
				p.box(at+side*k*1.974-Y*2.886,Vector3(.376,5.415,.393),a.stone,"stone",rot)
				p.strut(at+side*k*2.36-Y*.774,at-Y*.774,.359,a.iron)
				p.tube(at+side*k*.906,.774,.174,a.iron,false,axis)

func dress(owner,g):
	a=owner
	yellow=g.zone.surf("dab341","enamel")
	lamp=g.zone.surf("fde7bd","",true)
	grey=g.zone.surf("898679","concrete")
	a.section("WhiteTideLines")
	p=a.p;wires();pipelines()
	a.section("ContainmentWalls");p=a.p
	for z in [-128.,128.]:
		if z<0.:barricade(Vector3(-165.,.0,z),Vector3(165.,.0,z))
		else:
			barricade(Vector3(-165.,.0,z),Vector3(-25.,.0,z))
			barricade(Vector3(13.,.0,z),Vector3(117.,.0,z))
			barricade(Vector3(126.,.0,z),Vector3(165.,.0,z))
	barricade(Vector3(165.,.0,-128.),Vector3(165.,.0,128.))
	barricade(Vector3(-165.,.0,-128.),Vector3(-165.,.0,37.))
	barricade(Vector3(-165.,.0,63.),Vector3(-165.,.0,128.))
	portal(Vector3(.0,.0,125.5),.0,"БЕЛЫЙ ПРИЛИВ  ·  АЭС")
	portal(Vector3(-165.,.0,50.),-PI*.5,"АЭС  •  ЗАПАД")
	hazard(Vector3(-6.81,.0,145.47),.0,1.64)
	hazard(Vector3(6.814,.0,145.47),-.249,1.627)
	hazard(Vector3(-182.,.0,56.519),-PI*.5,1.401)
	hazard(Vector3(-182.,.0,43.483),-PI*.5,1.401)
	hazard(Vector3(31.842,.0,25.81),-.21,1.416)
	for n in 8:
		var shift=40.*n-145.
		if absf(shift+15.)<19.:continue
		hazard(Vector3(shift,.0,128.948),.0,1.14)
	badges()
	a.section("WestBooth")
	p=a.p;office(a.GATE,true)
	a.section("Infirmary")
	p=a.p;office(a.OFFICE,false)
	a.section("Evacuation")
	p=a.p
	for q in [Vector3(24.,.0,24.),Vector3(-113.,.0,83.),Vector3(82.,.0,98.),Vector3(-75.,.0,102.)]:
		p.prop("Cargo_1_close",q,2.628,.158)
		p.prop("Barrel_1",q+Vector3(1.893,.0,4.35),.959,.815)
		p.prop("Palet_stack",q+Vector3(-1.063,.0,4.248),1.121,-.162)
		p.prop("Box_wood",q+Vector3(-2.846,.0,3.172),.788,.039)
	for at in [Vector3(112.,.0,85.),Vector3(136.,.0,85.),Vector3(112.,.0,108.),Vector3(136.,.0,108.)]:
		p.tube(at+Y*3.713,9.84,7.666,a.zinc,true)
		for i in 4:p.tube(at+Y*(.722+2.204*i),9.962,.298,a.oxide if i!=0 else a.dark)
		for j in 28:
			var q=at+X.rotated(Y,TAU*j/28.)*9.63
			p.strut(q+Y*7.42,q+Y*8.81,.083,a.iron)
			p.strut(q+Y*8.71,at+X.rotated(Y,TAU*(j+1)/28.)*9.63+Y*8.71,.075,a.iron)
	for k in 19:
		var at=Vector3(-71.+k*6.183,0.,68.31)
		if absf(at.x)<18. or at.x>30.:continue
		p.box(at+Y*.417,Vector3(4.587,.957,.638),a.stone,"stone",.122*sin(k))
		for j in 5:
			var v=at+Vector3(j*.945-1.92,.534,.356)
			p.strut(v-X*.236-Y*.31,v+X*.236+Y*.31,.254,a.oxide)
