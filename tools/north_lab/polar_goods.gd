extends "res://tool_surface.gd"
# Dimensions in mm. Every prototype is made once and packed. Hinges,
# stamped panels, raised wraps and the animated needle remain indexed.
const PRINT=16
const INSTRUMENT=14
const NEEDLE=11
const TRAY=9
const WINDOW=12
const PAPER_WHITE="e9e5d3"
const COLD="2e5b72"
const FACE="243134"
const CRIMSON="ad4135"
const SPRUCE="39564b"
const SAND="ada386"
const KEY=["nw_compass","nw_pad","nw_meter","nw_tabs","nw_filter","nw_vita","nw_char","nw_iodine","nw_boost","nw_pouch"]

func prepare_stock(z):
	var base=preload("res://field_mesh.gd").new()
	base.prepare(z)
	mount(z,base.cloth)
	var printed=ShaderMaterial.new()
	printed.shader=preload("res://polar.gdshader")
	printed.resource_name="Polar printing"
	for surface in ["field","honing"]:printed.set_shader_parameter(surface,pigment.get_shader_parameter(surface))
	printed.set_shader_parameter("imprint",z.materials.image("polar_ink"))
	pigment=printed

func build(z,bake=true):
	prepare_stock(z)
	for key in KEY:
		match key:
			"nw_compass":instrument()
			"nw_meter":thermo()
			"nw_pad":hotpack()
			"nw_filter":water_filter()
			"nw_tabs":tablets()
			"nw_vita":vitamins()
			"nw_char":blister()
			"nw_iodine":tincture()
			"nw_boost":injector()
			"nw_pouch":flask()
		finish(z,key,bake)

func corner(p,n,uv,ink,cell):
	var q=stamp*p
	var outward=(stamp.basis*n).normalized()
	var axis=outward.abs().max_axis_index() if project<0 else project
	var r=q-centre
	var coords=Vector2(r.y,r.z) if axis==0 else Vector2(r.y,r.x) if axis==2 else Vector2(r.x,r.z)
	geo.set_color(ink)
	geo.set_normal(outward)
	geo.set_uv(uv if cell>=INSTRUMENT else coords/span+Vector2(.5,.5))
	geo.set_uv2(Vector2(float(cell)+.25*axis,edge_value))
	geo.add_vertex(q*.001)

func print_face(p,w,h,num,tint=WHITE):
	plane(p,X*w,-Y*h,tint,PRINT+num)

# Round label projected on the container profile. The bearing of the
# first and last segment keeps the join at the back of the bottle.
func wrapper(y0,y1,r,num,half=.99,theta=0.,steps=14):
	for i in steps:
		var u=i/float(steps)
		var w=(i+1.)/float(steps)
		var left=Z.rotated(Y,theta+(u*2.-1.)*half)
		var right=Z.rotated(Y,theta+(w*2.-1.)*half)
		var a=Y*y1+left*r
		var b=Y*y1+right*r
		quad(a,b,Y*y0+right*r,Y*y0+left*r,left+right,WHITE,PRINT+num,u,0.,w,1.)

func grip_cap(y0,y1,r,col,teeth=25):
	roll(O,Y,[[y0,0.],[y0,r-1.1,VOID],[y0+.62,r,col],[y1-1.3,r,col],[y1,r-1.,col],[y1,0.,col]],20,PAINT)
	for k in teeth:
		var turn=Basis(Y,TAU*k/teeth)
		block(turn.z*r+Y*((y0+y1)*.5),Vector3(minf(1.12,r*.08),y1-y0-2.94,.93),col,TIRE,turn)

func instrument():
	start(92.,O)
	# The needle has its own vertex class, centred exactly on the zero.
	roll(O,Z,[[-10.,0.],[-10.,30.,SPRUCE],[-8.,34.2,"575d4c"],[-5.,35.4,"64694e"],[3.,35.4,"454f43"],[5.7,34.8,"303e37"],[6.,33.6,BRASS,METAL],[6.,31.7,BRASS,METAL],[5.,31.,VOID],[2.,31.,OX],[2.,0.,FACE]],40)
	roll(O,Z,[[5.,34.2],[5.,35.35,OX],[7.47,35.3,OX],[8.44,34.,POLISH],[8.44,31.8,STEEL],[7.48,31.2,EBONY],[4.01,31.2,INK]],36,METAL)
	for j in 48:
		var ring=Basis(Z,TAU*j/48.)
		block(ring.y*35.13+Z*6.26,Vector3(1.15,1.02,2.11),SLATE,METAL,ring)
	for j in 40:
		var a=Vector2.from_angle(TAU*j/40.)
		var b=Vector2.from_angle(TAU*(j+1)/40.)
		var p=Z*2.17
		facet(p,p+Vector3(a.x,a.y,0.)*31.36,p+Vector3(b.x,b.y,0.)*31.36,Vector2(.5,.5),Vector2(.5,.5)+Vector2(a.x,-a.y)*.474,Vector2(.5,.5)+Vector2(b.x,-b.y)*.474,Z,Color.WHITE,PRINT)
	# Index marker, bail and a slotted base plate.
	round_box(Vector3(0.,32.,-2.),Vector3(21.,13.,11.),3.1,FERN,PAINT,1.,2)
	shaft(Vector3(-12.,37.,-1.),Vector3(12.,37.,-1.),2.31,BRASS,METAL,12)
	bezel(Vector3(0.,41.,-1.),Vector2(11.,10.3),Vector2(8.8,8.),2.1,BRASS,METAL,20)
	for s in [-1,1]:screw(Vector3(s*7.,35.,3.53),Z,1.58,BRASS,s*.57,true,10)
	round_box(Vector3(0.,-34.,-1.8),Vector3(13.,8.,9.),1.32,SPRUCE,PAINT,.71,2)
	for j in 2:
		var d=1.-2.*j
		var ridge=Vector3(0.,0.,5.12)
		var end=Vector3(0.,d*26.,3.42)
		for k in [-1.,1.]:
			var toe=Vector3(k*3.18,0.,3.62)
			var tint=CRIMSON if j==0 else PAPER_WHITE
			facet(Vector3(0.,0.,3.49),toe,ridge,O3,U3,V3,-Y*d,Color(tint),NEEDLE)
			facet(end,toe,ridge,O3,U3,V3,Z,Color(tint).lightened(.16 if k==1. else 0.),NEEDLE)
	roll(O,Z,[[2.29,1.4],[5.4,1.53,OX],[5.4,3.72,BRASS],[6.65,3.31,"e3c77b"],[6.67,0.,BRASS]],16,METAL)
	screw(Z*6.84,Z,1.5,VOID,.41)
	# Small incised luminous registration at twelve o'clock.
	block(Y*32.9+Z*8.46,Vector3(2.91,1.84,.32),"dcbb7a",PAINT)

func thermo():
	start(142.)
	# Pen thermometer with a recessed stem, probe, clip and elastomer key.
	roll(O,Y,[[0.,0.],[.3,1.23,BLADE],[1.43,1.87,BLADE],[13.,2.,SILVER],[13.7,2.53,BLADE],[14.,0.,STEEL]],16,METAL)
	roll(O,Y,[[13.,2.57],[17.,2.88,COLD],[18.,2.88,PAPER_WHITE],[39.,4.28,PAPER_WHITE],[55.,5.1,PAPER_WHITE]],16,PAINT)
	round_box(Vector3(0.,87.,0.),Vector3(23.3,90.1,11.),8.5,PAPER_WHITE,PAINT,2.31,5)
	round_box(Vector3(0.,132.,0.),Vector3(22.2,19.4,11.2),6.2,COLD,PAINT,1.8,4)
	round_box(Vector3(0.,79.,5.71),Vector3(18.84,36.56,1.46),3.71,"677e7e",TIRE,.58,4)
	round_box(Vector3(0.,79.,6.41),Vector3(15.37,33.14,1.13),2.14,"272f30",TIRE,.35,3)
	plane(Vector3(0.,79.,7.08),Y*29.,X*11.86,WHITE,INSTRUMENT)
	roll(Y*109.,Z,[[5.28,5.82],[6.7,5.62,OX],[7.82,4.75,"478683"],[8.24,3.32,"64a399"],[8.31,0.,SPRUCE]],16,TIRE)
	print_face(Vector3(0.,53.,5.64),12.3,9.84,9)
	round_box(Vector3(0.,114.,-6.64),Vector3(7.1,44.,3.34),2.91,COLD,PAINT,.78,3)
	block(Vector3(0.,131.,-4.57),Vector3(6.9,8.47,3.91),COLD)

func hotpack():
	start(127.)
	# The pillow has pinched welds, embossed side seals and an offset
	# crimp. Print follows the bowed pouch, including the two corner folds.
	for side in [-1.,1.]:
		for j in 11:
			for i in 10:
				var u=i/10.
				var v=j/11.
				var b=(i+1.)/10.
				var t=(j+1.)/11.
				quad(pillow(u,v,side),pillow(b,v,side),pillow(b,t,side),pillow(u,t,side),Z*side,WHITE,PRINT+(1 if side>0 else 10),u,v,b,t)
	for s in [-1.,1.]:
		round_box(Vector3(0.,63.5+60.25*s,0.),Vector3(93.,6.5,1.36),1.21,"bfb8a1",WEB,.23,1)
		round_box(Vector3(44.6*s,63.5,0.),Vector3(3.91,116.,1.33),.82,"b3a98c",WEB,.26,1)
		for k in 3:block(Vector3(0.,63.5+(58.2+k*1.78)*s,.766),Vector3(90.2,.46,.4),SAND,WEB)
	# Temperature strip on the bottom crimp.
	round_box(Vector3(31.,3.25,.94),Vector3(19.2,3.74,.61),1.16,"994625",13,.21,2)

func pillow(u,v,sign_):
	var curve=pow(maxf(0.,sin(u*PI)*sin(PI*v)),.557)
	var weld=sin(u*28.+v*4.1)+sin(v*23.+u*14.)*.47
	var depth=curve*(7.56+weld*.68)
	return Vector3((u-.5)*87.6,121.2-115.4*v,depth*sign_)

func tablets():
	start(78.)
	round_box(Vector3(0.,39.,0.),Vector3(56.,78.,17.62),2.16,"bfbdaa",WEB,.62,2)
	print_face(Vector3(0.,39.,8.92),54.54,76.,2)
	plane(Vector3(0.,39.,-8.92),-X*54.54,-Y*76.,WHITE,PRINT+10)
	# Offset tuck, glued side seam and a batch strip.
	block(Vector3(.0,78.,.6),Vector3(50.,.55,14.6),"cecabb",WEB)
	for sign_ in [-1.,1.]:
		block(Vector3(28.02*sign_,39.,0.),Vector3(.32,76.,15.2),"d7d2c2",WEB)
		for y in [14.,66.]:block(Vector3(28.23*sign_,y,0.),Vector3(.23,6.5,15.2),COLD,WEB)
		for y in [37.,44.,47.]:block(Vector3(28.24*sign_,y,0.),Vector3(.32,1.85,10.),FACE,WEB)

func blister():
	start(95.)
	# Aluminium blister retained in a printed two-sided card.
	round_box(Vector3(0.,45.,0.),Vector3(53.,90.,1.32),4.4,"c0c3be",METAL,.39,2)
	for row in 2:
		for i in [-1.,1.]:
			var p=Vector3(i*12.4,13.+row*21.2,.5)
			roll(p,Z,[[0.,10.],[1.21,9.18,SLATE],[2.64,8.67,"575d5c"],[5.9,7.14,"303537"],[6.43,5.3,"3d4242"],[6.43,0.,OX]],13,WINDOW)
			plane(p+Z*6.515,X*8.73,-Y*.72,SLATE,TIRE)
	round_box(Y*70.1,Vector3(54.26,49.1,4.35),1.88,SAND,WEB,.49,2)
	print_face(Vector3(0.,70.1,2.29),53.1,48.,6)
	plane(Vector3(0.,70.,-2.29),-X*53.1,-Y*48.,WHITE,PRINT+10)
	for y in [10.,16.,22.,28.,34.,40.]:
		block(Vector3(0.,y,.732),Vector3(.42,3.6,.17),SLATE,METAL)

func tincture():
	start(91.)
	roll(O,Y,[[0.,0.],[0.,15.32,"381e17"],[1.9,17.86,"5a3321"],[4.,18.1,"55301d"],[53.,18.1,"522616"],[56.,17.6,"542816"],[60.,14.26,"864322"],[63.,9.92,"7d4627"],[69.,9.92,"40261b"],[69.,0.,OX]],24,WINDOW)
	wrapper(11.,51.,18.37,7,1.345)
	wrapper(12.,50.,18.37,10,1.22,PI)
	roll(O,Y,[[64.,9.93],[64.,11.1,"baac8e"],[67.41,11.1,PAPER_WHITE],[68.,9.94,"856c4c"]],24,PAINT)
	grip_cap(68.,91.,11.4,"633621",18)

func vitamins():
	start(102.)
	roll(O,Y,[[0.,0.],[0.,23.,SAND],[1.8,26.14,"d0be9b"],[4.,27.,PAPER_WHITE],[65.,27.,PAPER_WHITE],[68.,26.61,"eee6cf"],[73.,23.6,PAPER_WHITE],[76.,20.,SAND],[82.,20.,FACE],[82.,0.,SAND]],24,PAINT)
	wrapper(10.,65.,27.33,4,1.264)
	wrapper(10.,65.,27.33,10,1.32,PI)
	for y in [5.,70.]:roll(O,Y,[[y,25.],[y+.58,27.24,SAND],[y+1.4,27.21,PAPER_WHITE],[y+2.1,25.,SAND]],24,PAINT)
	grip_cap(77.,102.,23.7,"a36833",24)
	roll(O,Y,[[102.,17.],[102.38,16.8,SAND],[102.4,0.,PAPER_WHITE]],18,PAINT)

func injector():
	start(146.)
	roll(O,Y,[[0.,0.],[0.,7.1,CRIMSON],[3.,9.3,"b14a2e"],[19.,9.4,"cb603c"],[21.,8.9,OX],[24.,9.96,"34494e"],[27.,10.52,"555e5c"],[122.,10.52,PAPER_WHITE],[127.,10.62,COLD],[131.,8.81,NAVY],[131.,0.,OX]],18,PAINT)
	for j in 3:roll(O,Y,[[4.+j*4.,9.1],[4.35+j*4.,9.82,"944527"],[5.96+j*4.,9.83,"ae442b"],[6.+j*4.,9.1,"943927"]],18,TIRE)
	wrapper(49.,102.,10.84,5,1.47)
	wrapper(49.,102.,10.84,10,1.38,PI)
	round_box(Vector3(.0,36.,10.48),Vector3(6.8,14.35,1.43),2.3,"583c29",WINDOW,.47,3)
	round_box(Vector3(0.,36.,11.25),Vector3(3.28,11.,.41),1.32,"c9a976",WINDOW,.18,2)
	roll(O,Y,[[125.,9.],[129.,9.4,SPRUCE],[137.,9.4,"3a5e68"],[144.,8.97,"385561"],[146.,7.81,COLD],[146.,0.,NAVY]],18,TIRE)
	bezel(Vector3(0.,140.,0.),Vector2(5.8,8.86),Vector2(3.1,4.96),1.91,COLD,PAINT,14)
	round_box(Vector3(0.,107.,-11.31),Vector3(5.48,41.,2.6),2.31,"455e66",PAINT,.51,2)
	block(Vector3(0.,124.,-9.54),Vector3(5.41,7.71,4.),NAVY)

func water_filter():
	start(259.)
	# Graduated window, fluted lower grip and asymmetric cap with loop.
	roll(O,Y,[[0.,0.],[0.,29.1,VOID],[1.9,33.43,OX],[6.,35.4,"262d2c"],[21.,35.4,"333934"],[24.,34.2,"3d5552"],[65.,34.2,"34534e"],[69.,33.4,"536b68"],[167.,33.4,"5b7571"],[174.,34.62,"536964"],[182.,34.62,"394e46"],[193.,30.3,"3e544d"],[199.,25.42,"172c2a"],[209.,25.42,OX],[209.,0.,VOID]],28,PAINT)
	for j in 4:
		var y=29.+j*8.
		roll(O,Y,[[y,34.],[y+.87,35.18,"223a36"],[y+3.6,35.18,"4a6358"],[y+4.71,34.,"384840"]],16,TIRE)
	wrapper(74.,163.,33.86,3,1.19)
	wrapper(79.,155.,33.88,10,.73,PI)
	stamp=Transform3D(Basis(Y,PI*.5),O)
	round_box(Vector3(.0,117.,33.1),Vector3(14.,91.,1.28),3.41,"214341",WINDOW,.42,3)
	round_box(Vector3(.0,107.,33.86),Vector3(12.,66.,.24),2.36,"506a6e",WINDOW,.09,3)
	stamp=ID
	for i in 9:
		var at=Vector3(34.04,81.+i*9.2,.67)
		block(at,Vector3(.36,.97,6. if i%2 else 10.),"ccbfa5")
	grip_cap(202.,224.,29.61,"26352f",26)
	roll(O,Y,[[224.,0.],[224.,19.1,OX],[229.,17.4,FERN],[231.,11.76,SPRUCE],[244.,10.76,"3b5350"],[246.,10.,NAVY],[246.,4.,VOID],[242.,3.4,OX],[242.,0.,VOID]],20,TIRE)
	round_box(Vector3(-20.1,223.,-3.91),Vector3(15.8,13.7,10.8),3.58,FACE,PAINT,1.1,3)
	bezel(Vector3(-24.,239.,-3.91),Vector2(13.,19.94),Vector2(9.,14.96),5.84,"9e6834",TIRE,24)
	screw(Vector3(-20.1,223.,1.62),Z,3.54,BRASS,.64)

func pouch_curve(u,v,side):
	var t=v*6.
	var n=mini(5,floori(t))
	var widths=[28.,49.,63.,71.,75.,74.,59.]
	var depths=[14.,26.,31.,34.7,35.,32.,26.]
	var x=lerpf(widths[n],widths[n+1],t-n)*(u*2.-1.)
	var z=lerpf(depths[n],depths[n+1],t-n)
	var bump=sin(u*PI)
	return Vector3(x,188.-v*183.,side*(maxf(0.,bump)*z+3.+1.61*sin(19.*u+.75+v*11.)*bump))


func pouch_normal(u,v,s):
	var dx=pouch_curve(minf(u+.034,1.),v,s)-pouch_curve(maxf(u-.034,0.),v,s)
	var dy=pouch_curve(u,minf(v+.042,1.),s)-pouch_curve(u,maxf(v-.042,0.),s)
	return (dy.cross(dx)*s).normalized()

func side_face(u,v,b,f,s,i,j):
	var label=i>=3 and i<9 and j>=4 and j<10
	var tile=PRINT+(8 if s>0 else 11) if label else WEB
	var col=Color(WHITE if label else "827e5e" if s>0 else "706f54")
	var q=[Vector2(u,v),Vector2(b,v),Vector2(b,f),Vector2(u,f)]
	var pos=[]
	var normals=[]
	for st in q:
		pos.append(pouch_curve(st.x,st.y,s))
		normals.append(pouch_normal(st.x,st.y,s))
	for k in ([0,1,2,0,2,3] if s>0 else [0,2,1,0,3,2]):
		corner(pos[k],normals[k],q[k]*2.-Vector2(.5,2./3.),col,tile)

func binding_strip(u,s):
	var width=.039
	for j in 10:
		var y=.132+j*.086
		var a=pouch_curve(u-width,y,s)
		var b=pouch_curve(u+width,y,s)
		var c=pouch_curve(u+width,y+.086,s)
		var d=pouch_curve(u-width,y+.086,s)
		var step=Vector3(0.,0.,s*.91)
		quad(a+step,b+step,c+step,d+step,Z*s,"564532",HIDE)
		quad(a,a+step,d+step,d,-X,"423526",HIDE)
		quad(b,b+step,c+step,c,X,"443a2c",HIDE)
	for y in [.194,.93]:
		var p=pouch_curve(u,y,s)
		roll(p,Z*s,[[.7,4.31],[1.62,3.92,"826338"],[2.36,2.33,BRASS],[2.87,.0,"dcc189"]],9,METAL)

func flask():
	start(224.)
	# The skin is a pair of welded lobes with a band over the join,
	# shoulder webbing and its own threaded drinking neck.
	for j in 12:
		var v=j/12.
		var f=(j+1.)/12.
		for i in 12:
			var u=i/12.
			var b=(i+1.)/12.
			for s in [-1.,1.]:
				side_face(u,v,b,f,s,i,j)
			if j==0:quad(pouch_curve(u,v,1.),pouch_curve(b,v,1.),pouch_curve(b,v,-1.),pouch_curve(u,v,-1.),Y,"5b5a44",WEB)
			if j==11:quad(pouch_curve(u,f,1.),pouch_curve(b,f,1.),pouch_curve(b,f,-1.),pouch_curve(u,f,-1.),-Y,"5b5a44",WEB)
		for i in 2:
			var a=pouch_curve(i,v,0.)
			var b=pouch_curve(i,f,0.)
			shaft(a,b,4.71,"584f36",HIDE,7)
	shaft(Vector3(-59.,5.,0.),Vector3(59.,5.,0.),5.,"494839",HIDE,9)
	roll(O,Y,[[184.,0.],[184.,21.,OX],[191.,21.,SLATE],[195.,18.,STEEL],[201.,18.,VOID],[201.,0.,OX]],18,METAL)
	grip_cap(195.,224.,21.8,"363c32",18)
	for u in [.176,.824]:
		binding_strip(u,1.)
		binding_strip(u,-1.)
	for s in [-1.,1.]:
		bezel(Vector3(46.*s,171.,0.),Vector2(10.62,16.4),Vector2(8.31,13.95),3.26,ANCHOR,METAL,15)
		round_box(Vector3(46.*s,155.,0.),Vector3(13.,31.,9.),3.2,"554636",HIDE,1.35,2)
		screw(Vector3(46.*s,159.,4.97),Z,3.22,BRASS,.31,false)
