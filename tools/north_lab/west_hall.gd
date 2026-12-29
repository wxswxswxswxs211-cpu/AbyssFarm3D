extends RefCounted
# Old West Ridge district council and the civil defence notice room.
# Architectural coordinates use the middle of the clock as the centreline.
const P=preload("res://coast_props.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const M=Vector3(70.5,0.,-73.5)
const FLOOR=1.036
const COVER=Rect2(61.1,-82.24,18.8,20.76)
var p
var lime
var lintel
var drain
var brick
var slate
var oxide
var bronze
var smoke
var glow
var sash
var stone
var red
var wood
var deck
var frame=Basis.IDENTITY
var short_hand
var long_hand
var reading=-1
var panes=[]
var glass
var seats=[]

func box(at,sz,surface,solid=""):
	var axis=Basis.IDENTITY if frame.determinant()<0. else frame
	p.bucket(surface).append(Transform3D(axis.scaled_local(sz),frame*at))
	if solid:p.block(frame*at,sz,solid,axis)

func frustum(point,r0,r1,height,paint,count=8):
	var o=MeshInstance3D.new()
	var cyl=CylinderMesh.new()
	cyl.height=height;cyl.bottom_radius=r0;cyl.top_radius=r1;cyl.rings=0;cyl.radial_segments=count
	o.material_override=paint;o.mesh=cyl;p.add_child(o)
	o.rotation.y=PI/count;o.position=point
	return o

func window(x,z,foot,h,w,tag,narrow=false):
	var wall=Vector3(x,foot+h*.5,z)
	var bars=bronze if tag%3 else drain
	box(wall+Z*.032,Vector3(w+.178,h+.151,.11),bars)
	var axis=Basis.IDENTITY if frame.determinant()<0. else frame
	var pose=Transform3D(axis.scaled_local(Vector3(w,h,1.)),frame*(wall+Z*.108))
	panes.append([pose,Color(fposmod(tag*.781,1.),fposmod(tag*.431,1.),1. if tag in [9,46,102] else 0.,1.)])
	box(wall+Z*.126,Vector3(.065,h,.067),bars)
	box(wall+Z*.14+Y*(h*.26),Vector3(w,.071,.054),bars)
	box(wall+Z*.166-Y*(h*.5+.085),Vector3(w+.32,.159,.43),lintel)
	if not narrow:
		box(wall+Z*.145+Y*(h*.5+.134),Vector3(w+.44,.193,.369),lintel)
		for d in [-1.,1.]:box(wall+Z*.119+d*X*(w*.5+.094),Vector3(.105,h+.08,.234),lime)

func glaze():
	var mm=MultiMesh.new()
	mm.mesh=QuadMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true;mm.instance_count=panes.size()
	for i in panes.size():
		mm.set_instance_transform(i,panes[i][0]);mm.set_instance_custom_data(i,panes[i][1])
	glass=ShaderMaterial.new()
	glass.shader=preload("res://west_glass.gdshader")
	glass.set_shader_parameter("cloudbank",p.zone.clouds.get_shader_parameter("cloudbank"))
	var draw=MultiMeshInstance3D.new()
	draw.multimesh=mm;draw.material_override=glass
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(draw)
	panes.clear()

func wing():
	var dx=26.53
	# Warm masonry upper floors, strong bands, darker rusticated bases.
	box(Vector3(dx,10.15,-1.),Vector3(33.88,18.42,13.32),brick,"stone")
	box(Vector3(dx,.804,-1.),Vector3(34.05,3.293,13.58),stone,"stone")
	box(Vector3(dx,2.522,-1.),Vector3(34.16,.277,13.667),lintel)
	box(Vector3(dx,6.64,-1.),Vector3(34.171,.271,13.693),lime)
	box(Vector3(dx,19.22,-1.),Vector3(34.495,.81,13.76),lime)
	box(Vector3(dx,19.708,-1.),Vector3(34.843,.197,14.044),lintel)
	box(Vector3(dx,19.91,-1.),Vector3(34.716,.22,13.945),slate)
	for i in 9:
		var at=11.62+i*3.72
		for level in 4:
			window(at,5.66,3.326+level*3.937,2.28,1.483,23+i+9*level,level>0)
		box(Vector3(at+1.831,12.693,5.74),Vector3(.339,11.967,.285),lime)
		box(Vector3(at+1.87,4.502,5.731),Vector3(.444,4.06,.318),stone)
	for x in [11.6,22.74,37.57]:
		box(Vector3(x,20.827,-3.186),Vector3(1.17,1.86,1.52),brick)
		box(Vector3(x,21.77,-3.186),Vector3(1.41,.253,1.765),slate)
	for i in 3:
		var at=Vector3(16.7+i*9.21,21.,2.98)
		box(at,Vector3(1.582,1.962,1.438),drain)
		box(at+Y,Vector3(1.822,.179,1.668),slate)

func arcades():
	# End pavilions project in front of both long wings.
	var a=Vector3(39.37,10.56,5.164)
	box(a,Vector3(8.247,21.338,4.448),lime,"stone")
	box(a+Y*10.515,Vector3(8.614,.445,4.81),lintel)
	box(a+Y*10.851,Vector3(8.671,.26,4.829),slate)
	box(a-Y*9.542,Vector3(8.483,3.427,4.717),stone,"stone")
	for i in 2:
		var x=37.56+3.625*i
		for level in 4:window(x,7.389,3.565+level*4.032,2.684,1.266,65+i+level)
	for i in 3:
		var x=35.783+3.56*i
		box(Vector3(x,11.535,7.48),Vector3(.54,17.915,.542),lintel)
		for y in [3.118,20.312]:box(Vector3(x,y,7.485),Vector3(.88,.525,.894),lime)
	var east=frame.x.x>0.
	frame=Basis(Y,PI)
	# The opposite elevation is quieter and framed by rainwater pipes.
	var side=-1. if east else 1.
	for i in 9:
		var x=side*(11.62+i*3.72)
		for level in 4:window(x,7.66,3.459+level*3.918,2.127,1.447,94+level*9+i,true)
		if i%4==0:box(Vector3(x+side*1.437,9.685,7.989),Vector3(.196,19.487,.19),drain)
	frame=Basis(Y,PI*.5 if east else -PI*.5)
	for i in 3:
		for level in 4:window((-4.+4.95*i)*(-side),43.474,3.545+level*3.985,2.239,1.534,i*7+level,true)

func crown():
	box(Vector3(0.,17.62,0.),Vector3(19.42,23.4,17.632),lime,"stone")
	box(Vector3(0.,28.267,0.),Vector3(19.86,.36,17.956),lintel)
	box(Vector3(0.,29.507,0.),Vector3(20.647,.697,18.692),stone)
	box(Vector3(0.,29.96,0.),Vector3(20.881,.218,18.95),slate)
	box(Vector3(0.,30.47,0.),Vector3(16.65,.825,14.35),lime)
	box(Vector3(0.,34.84,0.),Vector3(11.58,8.,10.05),slate)
	for j in 4:
		frame=Basis(Y,PI*.5*j)
		var forward=j%2==0
		var n=5 if forward else 4
		var off=8.814 if forward else 9.71
		for i in n:
			var mid=(float(i)-(n-1)*.5)*3.39
			for k in 5:
				window(mid,off,8.481+k*3.906,2.64 if k<4 else 2.004,1.688,5*k+j*13+i,true)
		for i in n+1:
			var mid=(float(i)-n*.5)*3.39
			box(Vector3(mid,17.486,off+.126),Vector3(.731,20.808,.754),stone)
			box(Vector3(mid,17.766,off+.198),Vector3(.582,19.346,.722),lintel)
			for y in [7.918,27.528]:box(Vector3(mid,y,off+.14),Vector3(1.123,.544,1.071),lime)
		for k in [13.59,23.98]:
			box(Vector3(0.,k,off+.044),Vector3(18.941 if forward else 17.585,.221,.243),stone)
		var face=5.17 if forward else 5.9
		for i in [-1.,1.]:
			for x in [3.053,4.87]:
				box(Vector3(i*x,34.71,face),Vector3(.714,7.858,.87),lintel)
				box(Vector3(i*x,38.434,face),Vector3(.957,.477,1.18),lime)
			box(Vector3(8.48*i,31.27,face+2.097),Vector3(.742,2.873,.768),stone)
			box(Vector3(8.48*i,32.823,face+2.097),Vector3(.894,.266,.953),slate)
	frame=Basis.IDENTITY
	box(Vector3(0.,38.95,0.),Vector3(12.916,.463,11.625),lime)
	box(Vector3(0.,39.284,0.),Vector3(13.278,.26,11.953),slate)
	frustum(Vector3(0.,40.617,.0),6.18,1.144,2.46,drain,8)
	frustum(Vector3(0.,42.395,.0),1.286,1.06,1.856,oxide,10)
	frustum(Vector3(0.,47.945,.0),.793,.069,10.639,bronze)
	frustum(Vector3(0.,53.28,.0),.286,.206,.52,lintel)
	for i in [-1.,1.]:
		var bottom=Vector3(i*8.596,29.948,0.)
		p.strut(bottom,bottom+Y*3.876,.058,bronze)

func clock_face():
	var at=Vector3(0.,34.764,5.033)
	p.tube(at+Z*.165,2.422,.408,bronze,false,Z)
	p.tube(at+Z*.387,2.173,.066,sash,false,Z)
	for i in 12:
		var rot=Basis(Z,i*PI/6.)
		var size=Vector3(.163 if i%3==0 else .105,.388,.091)
		p.bucket(bronze).append(Transform3D(rot.scaled_local(size),at+Z*.455+rot.y*1.908))
	short_hand=Node3D.new();long_hand=Node3D.new()
	for hand in [short_hand,long_hand]:
		p.add_child(hand)
		hand.position=at+Z*.573
		var h=1.141 if hand==short_hand else 1.676
		p.zone.box(Y*(h*.41),Vector3(.22 if hand==short_hand else .138,h,.125),"282623","steel",false,hand)
	p.tube(at+Z*.656,.209,.277,red,false,Z)

func update(minute):
	var s=p.zone.shift
	glass.set_shader_parameter("skyline",p.zone.windows.sky_colour)
	glass.set_shader_parameter("cycle",Vector4(s.daylight,s.wetness,1.-smoothstep(-8.,0.,s.air),1.-s.daylight))
	if reading==int(minute):return
	reading=int(minute)
	short_hand.rotation.z=-TAU*reading/720.
	long_hand.rotation.z=-TAU*reading/60.

func porch():
	box(Vector3(0.,.262,1.49),Vector3(19.4,1.548,20.587),stone,"stone")
	box(Vector3(0.,1.04,1.47),Vector3(19.35,.015,20.554),deck)
	for k in 7:
		var h=FLOOR*(7.-k)/8.
		var at=Vector3(0.,h-.133,11.978+.387*k)
		box(at,Vector3(13.331,.266,.387),stone)
		p.block(at,Vector3(13.331,.266,.387),"stone")
		p.get_child(-1).set_meta("stairs",true)
		box(at+Y*.127+Z*.182,Vector3(13.34,.046,.052),lintel)
	for d in [-1.,1.]:
		box(Vector3(d*6.944,.76,12.749),Vector3(.591,1.803,3.571),stone,"stone")
		box(Vector3(d*6.929,1.693,12.749),Vector3(.673,.111,3.66),lintel)
		box(Vector3(d*9.386,3.298,-.03),Vector3(.681,5.651,17.634),lime,"stone")
		box(Vector3(d*5.498,3.302,8.377),Vector3(7.627,5.416,.926),stone,"stone")
		for x in [2.943,6.012,8.507]:
			var a=Vector3(d*x,3.889,10.64)
			p.tube(a,.474,5.705,lintel,true)
			for h in [1.381,6.457]:box(Vector3(d*x,h,10.64),Vector3(1.214,.56,1.256),stone)
			for h in [1.731,6.124]:p.tube(Vector3(d*x,h,10.64),.577,.156,lime)
		box(Vector3(d*1.696,3.339,8.938),Vector3(.244,4.678,.348),bronze)
		for x in [4.415,7.425]:
			window(d*x,8.841,2.014,2.711,1.861,21)
	box(Vector3(0.,3.332,-8.509),Vector3(19.394,5.693,.618),lime,"stone")
	box(Vector3(0.,6.867,10.017),Vector3(19.665,.594,5.124),stone,"stone")
	box(Vector3(0.,7.28,10.022),Vector3(19.876,.265,5.304),lintel)
	box(Vector3(0.,5.844,8.487),Vector3(4.152,1.607,1.033),stone,"stone")
	box(Vector3(0.,5.096,8.885),Vector3(3.738,.235,.358),bronze)
	box(Vector3(0.,7.868,10.126),Vector3(16.487,.958,4.718),bronze)
	p.sign_text("ЗАПАДНЫЙ    •    1964",Vector3(0.,7.876,12.506),.828,"f2e0b8")
	for d in [-1.,1.]:p.lamp(Vector3(d*4.295,5.227,10.244),"f4c38f",10.,1.84,.11)

func room():
	# An abandoned counter for registering evacuees. There is a clear route
	# from the portico, around its right end and behind it.
	box(Vector3(0.,1.711,-7.91),Vector3(18.42,1.39,.186),wood)
	box(Vector3(-3.56,1.549,-2.663),Vector3(9.,1.02,1.016),wood,"wood")
	box(Vector3(-3.56,2.089,-2.663),Vector3(9.17,.122,1.244),stone,"stone")
	for j in 7:box(Vector3(-7.474+1.298*j,1.58,-2.145),Vector3(.079,.882,.097),bronze)
	for j in 4:
		var x=-7.57+2.109*j
		box(Vector3(x,2.912,-7.905),Vector3(1.784,1.801,.279),wood)
		for k in 5:
			box(Vector3(x,2.267+k*.311,-7.75),Vector3(1.654,.079,.165),sash)
			for i in 4:box(Vector3(x-.624+.416*i,2.417+k*.311,-7.728),Vector3(.383,.252,.097),bronze if (i+j+k)%5 else stone)
	p.prop("desk_phone",Vector3(-5.582,2.151,-2.699),.226,.381,false)
	p.prop("paper_stack",Vector3(-2.15,2.151,-2.52),.092,.216,false)
	p.prop("books",Vector3(.247,2.152,-2.678),.335,.342,false)
	p.prop("file_cabinet_large_open",Vector3(7.28,FLOOR,-7.12),1.944,-.23)
	p.prop("metaltrashcan_beaten_filled",Vector3(-7.587,FLOOR,5.761),.83,1.44)
	p.sign_text("РЕГИСТРАЦИЯ",Vector3(-3.692,4.559,-8.096),.608,"24252a")
	box(Vector3(3.674,3.131,-8.01),Vector3(4.04,2.469,.211),wood)
	box(Vector3(3.674,3.131,-7.884),Vector3(3.839,2.145,.045),sash)
	for j in 5:box(Vector3(2.298+j*.675,3.41,-7.851),Vector3(.52,.785,.043),lime if j%2 else lintel)
	box(Vector3(3.346,3.078,-7.81),Vector3(2.065,.599,.053),red)
	p.sign_text("ЭВАКУАЦИЯ",Vector3(3.346,3.091,-7.764),.271)
	for x in [-4.,4.]:
		for z in [-3.,3.]:
			box(Vector3(x,5.803,z),Vector3(2.876,.17,.612),drain)
			box(Vector3(x,5.696,z),Vector3(2.782,.071,.556),p.zone.surf("cbb990","",true))
			p.lamp(Vector3(x,5.01,z),"f6e6c9",9.6,2.12,.91)
	for x in [-5.,5.]:
		box(Vector3(x,3.466,.72),Vector3(.63,5.116,.63),lime,"stone")
		box(Vector3(x,1.72,.72),Vector3(.817,1.346,.817),wood)

func bench(at,face,num):
	var span=num*.823
	for i in num:seats.append([p.to_global(at+X*(i-(num-1)*.5)*.823+Y*.491),face])
	var skin=wood if num>2 else oxide
	for ix in [-1.,1.]:
		var f=at+X*(span*.5-.147)*ix
		box(f+Y*.242,Vector3(.089,.466,.529),bronze)
		box(f+Y*.552,Vector3(.062,.185,.58),bronze)
		box(f+Y*.638,Vector3(.098,.051,.61),wood)
		box(f+Y*.719-Z*.26*face,Vector3(.072,.576,.074),bronze)
	for i in 5:box(at+Y*.451+Z*(.114*i-.226),Vector3(span,.077,.097),skin)
	for i in 3:box(at+Y*(.652+.138*i)-Z*.279*face,Vector3(span,.123,.065),skin)
	p.block(at+Y*.246,Vector3(span,.491,.561),"wood")
	p.block(at+Y*.751-Z*.281*face,Vector3(span,.475,.076),"wood")

func register():
	bench(Vector3(-4.614,FLOOR,4.876),-1.,3);bench(Vector3(4.617,FLOOR,4.876),-1.,3)
	# Telegrams scattered below the mail slots and a trail to the exit.
	for i in 36:
		var near=Vector3(-2.492+4.293*sin(i*2.378),1.058+fmod(i*4.124,.009),-.465+3.44*sin(i*8.13)+.79*cos(i*2.65))
		var turn=Basis(Y,i*.492)
		p.bucket(p.zone.surf(["bdae97","afaa98","d6c8a6"][i%3],"paper")).append(Transform3D(turn.scaled_local(Vector3(.174,.004,.266)),near))
	for i in [-1.,1.]:
		var at=Vector3(i*6.451,1.065,7.648)
		box(at+Y*.41,Vector3(1.625,.914,.665),wood,"wood")
		box(at+Y*.887,Vector3(1.674,.117,.701),lintel,"stone")
		for j in 6:
			var h=.205+.1*sin(j*3.97)
			box(at+Vector3(-.568+j*.224,.949+h*.5,.113),Vector3(.172,h,.196),[red,drain,oxide][j%3])
		var near=Vector3(i*1.449,3.131,7.153)
		var axis=Basis(Y,-i*.102)
		p.bucket(wood).append(Transform3D(axis.scaled_local(Vector3(.13,4.135,1.584)),near))
		p.block(near,Vector3(.13,4.135,1.584),"wood",axis)
		box(near+Vector3(-.097*i,-.846,-.414),Vector3(.088,.37,.052),sash)
		for k in 3:box(near+Vector3(-.084*i,-1.29+1.375*k,.0),Vector3(.064,1.112,1.115),bronze)

func erect(g,root):
	p=P.new();root.add_child(p);p.name="DistrictHall";p.setup(g.zone)
	p.position=M
	lime=g.zone.surf("b4a58b","lime")
	lintel=g.zone.surf("dbceb0","concrete")
	drain=g.zone.surf("656460","zinc")
	brick=g.zone.surf("94745a","brick")
	slate=g.zone.surf("50595b","steel")
	oxide=g.zone.surf("607266","enamel")
	bronze=g.zone.surf("403a33","steel")
	smoke=g.zone.surf("363f45","enamel")
	glow=g.zone.surf("ad814d","",true)
	sash=g.zone.surf("d2bb8e","enamel")
	stone=g.zone.surf("928573","concrete")
	red=g.zone.surf("843628","enamel")
	wood=g.zone.surf("5d4437","wood")
	deck=g.zone.surf("a49a86","tile")
	for side in [1.,-1.]:
		frame=Basis.from_scale(Vector3(side,1.,1.))
		wing();arcades()
	frame=Basis.IDENTITY
	crown();clock_face()
	porch();room();register();glaze()
	preload("res://west_square.gd").new().place(g,self)
	p.finish()
	update(g.zone.shift.minute)
