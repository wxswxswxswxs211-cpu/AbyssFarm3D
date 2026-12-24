extends RefCounted

# Two disused freight sidings. Ground remains a single continuous collider.
const TRACKS=[175.8,184.2]
const WAGONS=[
	[-13.8,175.8,"894534","57 618 32"],
	[-27.45,175.8,"465f5a","57 492 85"],
	[29.,175.8,"734939","57 800 14"],
	[13.5,184.2,"62817c","71 045 56"],
	[27.15,184.2,"837867","71 222 41"]
]
const DARK="302d29"
const RUST="6a4432"
const WHITE="e2dbc4"
const RED="a53123"
var zone
var batches={}

static func build(z):
	var yard=new()
	yard.zone=z
	for at in TRACKS:
		yard._roadbed(at)
		yard._wires(at, -1 if at<180 else 1)
	for row in WAGONS:
		var p=Vector3(row[0],0,row[1])
		yard._bogies(p)
		if row[1]<180:yard._van(p,row[2])
		else:yard._cistern(p,row[2])
		yard._number(p,row[3])
	yard._crossing(Vector3(-5.95,0,171.9),1)
	yard._crossing(Vector3(5.95,0,188.1),-1)
	yard._finish()

# Per-instance colour keeps the worn paint, rust and metal hardware in a
# shared batch. "round" uses a unit cylinder with its axis along local Y.
func _put(kind,p,size,col,rot=Basis.IDENTITY):
	if not batches.has(kind):batches[kind]=[]
	batches[kind].append([Transform3D(rot*Basis.from_scale(size),p),Color(col)])

func _finish():
	for key in batches:
		var parts=batches[key]
		var multi=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.use_colors=true
		if key=="round":
			var drum=CylinderMesh.new()
			drum.height=1.;drum.radial_segments=12;drum.rings=0
			multi.mesh=drum
		else:multi.mesh=BoxMesh.new()
		multi.instance_count=parts.size()
		for i in parts.size():
			multi.set_instance_transform(i,parts[i][0])
			multi.set_instance_color(i,parts[i][1])
		var mat=zone.surf("ffffff","steel" if key=="round" else key).duplicate()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		var node=MultiMeshInstance3D.new()
		node.name="Freight_"+key
		node.material_override=mat
		node.multimesh=multi
		if key in ["wood","concrete"]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=130.
		zone.add_child(node)
	batches.clear()

func _steel(p,x,y,z,col,rot=Basis.IDENTITY):
	_put("steel",p,Vector3(x,y,z),col,rot)

func _tie(a,b,size,col):
	var delta=b-a
	var up=Vector3.RIGHT if absf(delta.normalized().y)>.99 else Vector3.UP
	_steel((a+b)*.5,size,size,delta.length(),col,Basis.looking_at(delta,up))

func _roadbed(at):
	# The ties and crossing boards are nearly flush with the snow.
	_put("concrete",Vector3(0,-.04,at),Vector3(156,.094,3.56),"706a61")
	for i in range(-117,118):
		var x=i*.64
		if absf(x)<5.5:continue
		_put("wood",Vector3(x,.014,at),Vector3(.227,.047,2.68),"443a33" if i%3 else "594939")
	for side in [-1,1]:
		_steel(Vector3(0,.052,at+side*.76),156,.043,.117,RUST)
		_steel(Vector3(0,.083,at+side*.76),156,.025,.071,"aba190")
		_put("wood",Vector3(0,.024,at+side*1.293),Vector3(10.5,.09,.793),"7d6b58")
	for i in 5:
		_put("wood",Vector3(0,.03,at+.26*(i-2)),Vector3(10.5,.095,.247),"746453")

func _wires(at,side):
	var top=Vector3(0,7.35,at)
	for x in [-68,-40,-12,16,44,72]:
		var base=Vector3(x,0,at+side*3.18)
		_put("concrete",base+Vector3.UP*4,Vector3(.245,8,.245),"ada99b")
		_put("concrete",base+Vector3.UP*.46,Vector3(.49,.92,.49),"7b766c")
		zone.collide(zone,base+Vector3.UP*4.,Vector3(.38,8,.38)).set_meta("surface","stone")
		var arm=top+Vector3.RIGHT*x
		_tie(base+Vector3.UP*7.43,arm-Vector3.BACK*side*.32,.112,DARK)
		_tie(base+Vector3.UP*5.5,arm+Vector3.BACK*side*.14,.078,RUST)
		for i in 4:
			_put("round",arm+Vector3.UP*(.056+i*.082),Vector3(.213,.053,.213),"4a5145")
		_tie(arm+Vector3.UP*.326,arm-Vector3.UP*1.51,.036,DARK)
		if x==72:break
		_tie(arm-Vector3.UP*1.51,arm+Vector3(28,-1.51,0),.035,DARK)
		var prev=arm+Vector3.UP*.326
		for j in range(1,9):
			var next=arm+Vector3(3.5*j,.326-.93*sin(j*PI/8.),0)
			_tie(prev,next,.04,DARK)
			if j%2==0:_tie(next,arm+Vector3(3.5*j,-1.51,0),.02,DARK)
			prev=next

func _bogies(p):
	_steel(p+Vector3.UP*1.11,12.62,.33,2.81,"463932")
	zone.collide(zone,p+Vector3.UP*2.58,Vector3(12.59,3.31,2.86)).set_meta("surface","metal")
	for sx in [-1,1]:
		var truck=p+Vector3(sx*4.35,.556,0)
		zone.collide(zone,truck,Vector3(2.93,.918,2.29)).set_meta("surface","metal")
		_steel(p+Vector3(sx*6.555,1.01,0),.54,.228,.352,DARK)
		for side in [-1,1]:
			_steel(truck+Vector3(0,.084,1.042*side),2.66,.245,.215,RUST)
			_steel(truck+Vector3(0,.078,1.16*side),.671,.35,.137,DARK)
			for dx in [-.91,.91]:
				var wheel=truck+Vector3(dx,0,side*.76)
				var axis=Basis(Vector3.RIGHT,PI*.5)
				_put("round",wheel,Vector3(.924,.222,.924),"37302b",axis)
				_put("round",wheel+Vector3.BACK*.119*side,Vector3(.754,.044,.754),RUST,axis)
				_put("round",wheel+Vector3.BACK*.308*side,Vector3(.301,.39,.301),"636154",axis)

func _van(p,col):
	_steel(p+Vector3.UP*2.695,12.412,2.886,2.798,col)
	for i in range(-5,6):
		_steel(p+Vector3(i*1.23,2.68,0),.113,2.95,2.935,col)
	for side in [-1,1]:
		_steel(p+Vector3(0,4.05,side*1.435),12.59,.135,.131,DARK)
		_steel(p+Vector3(0,4.234,side*.731),12.637,.115,1.521,"726659",Basis(Vector3.RIGHT,side*.157))
		_steel(p+Vector3(0,4.306,side*.731),12.637,.048,1.521,"ddd9c9",Basis(Vector3.RIGHT,side*.157))
		var door=p+Vector3(0,2.647,side*1.489)
		_steel(door,3.22,2.72,.097,col)
		for i in range(-3,4):
			_steel(door+Vector3(i*.49,0,side*.064),.074,2.7,.056,col)
		for y in [1.31,3.993]:
			_steel(p+Vector3(1.23,y,side*1.562),6.24,.074,.072,RUST)
		_steel(door+Vector3(-1.21,-.132,side*.101),.314,.092,.074,DARK)
		var end=p+Vector3(side*6.224,2.694,0)
		for h in [-1.33,-.1,1.33]:
			_steel(end+Vector3.UP*h,.127,.125,2.935,col)
		for s in [-1,1]:
			_tie(end+Vector3(0,-1.29,0),end+Vector3(0,1.33,s*1.383),.113,col)
		for z in [-1.16,-.67]:
			_steel(end+Vector3(side*.122,-.245,z),.068,2.765,.07,"b5954e")
		for j in 8:
			_steel(end+Vector3(side*.124,-1.48+j*.36,-.915),.062,.045,.49,"b5954e")

func _cistern(p,col):
	var hub=p+Vector3.UP*2.767
	var axis=Basis(Vector3.BACK,PI*.5)
	_put("round",hub,Vector3(2.99,11.74,2.99),col,axis)
	for side in [-1,1]:
		for i in 3:
			var diameter=[2.806,2.465,1.908][i]
			_put("round",hub+Vector3.RIGHT*side*(5.95+i*.152),Vector3(diameter,.181,diameter),col,axis)
		for x in [3.99,5.39]:
			_put("round",hub+Vector3.RIGHT*side*x,Vector3(3.044,.111,3.044),DARK,axis)
		_steel(hub+Vector3(0,-.086,side*1.481),11.72,.176,.048,"be8d3b")
		_steel(hub+Vector3(side*3.87,-1.249,0),.503,.506,2.741,DARK)
	_put("round",p+Vector3.UP*4.362,Vector3(1.,.404,1.),RUST)
	_put("round",p+Vector3.UP*4.571,Vector3(1.086,.084,1.086),DARK)
	_steel(p+Vector3(0,4.26,-.847),2.645,.084,.795,DARK)
	for x in [-.257,.257]:
		_steel(p+Vector3(x,2.967,-1.576),.047,4.1,.053,RUST)
		_tie(p+Vector3(x,4.89,-1.576),p+Vector3(x,4.89,-1.14),.056,RUST)
	for i in 10:
		_steel(p+Vector3(0,1.13+i*.335,-1.576),.547,.042,.048,RUST)
	for side in [-1,1]:
		for x in [.257,1.26]:
			_steel(p+Vector3(x*side,4.63,-1.14),.051,.741,.054,RUST)
		_steel(p+Vector3(.758*side,4.97,-1.14),1.052,.054,.06,RUST)

func _number(p,serial):
	var board=p+Vector3(2.808,2.802,-1.526)
	_steel(board,1.996,.717,.118,"3f433d")
	zone.plaque(serial,board-Vector3.BACK*.064,.321,WHITE)
	var label=zone.get_child(-1)
	label.rotation.y=PI
	label.visibility_range_end=36.

func _crossing(p,side):
	# Both booms stopped in the raised position, outside the footpath.
	_put("concrete",p+Vector3.UP*.28,Vector3(.84,.56,.723),"817d74")
	_put("round",p+Vector3.UP*2.25,Vector3(.135,4.5,.135),"b5ae97")
	_steel(p+Vector3.UP*1.032,.537,.921,.58,"a87a32")
	_steel(p+Vector3.UP*2.78,1.37,.165,.125,DARK)
	for s in [-1,1]:
		var eye=p+Vector3(s*.377,2.78,-side*.097)
		var axis=Basis(Vector3.RIGHT,PI*.5)
		_put("round",eye,Vector3(.638,.194,.638),DARK,axis)
		_put("round",eye-Vector3.BACK*side*.104,Vector3(.379,.08,.379),"150f0e",axis)
		_put("round",eye-Vector3.BACK*side*.145,Vector3(.265,.033,.265),"9c221a",axis)
		_steel(eye+Vector3(0,.175,-side*.23),.443,.056,.34,DARK)
		var basis=Basis(Vector3.BACK,.557*s)
		var sign=p+Vector3(0,3.875,s*.068)
		_steel(sign,2.01,.215,.064,RED,basis)
		_steel(sign-Vector3.BACK*side*.036,1.795,.134,.023,WHITE,basis)
	var base=p+Vector3(-.31*side,1.11,0)
	var pitch=Basis(Vector3.BACK,.217*side)
	for i in 11:
		_steel(base+pitch.y*(.435*i),.142,.435,.164,RED if i%2 else WHITE,pitch)
	zone.collide(zone,p+Vector3.UP*2.08,Vector3(.725,4.16,.615)).set_meta("surface","metal")
