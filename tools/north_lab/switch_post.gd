extends RefCounted

const BASE=Vector3(-90.5,0,-213.68)
const HANDLE=Vector3(-90.5,1.27,-214.12)
var lever:Node3D
var red:MeshInstance3D
var green:MeshInstance3D
var glow:OmniLight3D
var from_angle=0.
var to_angle=0.
var progress=1.
var z

static func build(line):
	var post=new()
	post.z=line.z
	post.cabinet(line)
	post.feeder(line)
	post.markings(line)
	post.breaker(line)
	line.finish()
	post.set_power(false)
	return post

func cabinet(line):
	var frame=z.surf("305a61","steel")
	var paint=z.surf("537b74","steel")
	line.piece(BASE+Vector3.UP*.11,Vector3(1.2,.22,.68),z.surf("988f7c","concrete"))
	line.piece(BASE+Vector3.UP*1.33,Vector3(1.18,1.52,.58),frame)
	line.piece(BASE+Vector3.UP*2.106,Vector3(1.26,.068,.72),line.dark)
	# The face of the closed door stays 10 cm behind the targeting point.
	line.piece(BASE+Vector3(0,1.33,-.298),Vector3(1.134,1.469,.023),line.dark)
	line.piece(BASE+Vector3(0,1.33,-.323),Vector3(1.098,1.435,.034),paint)
	for side in [-1.,1.]:
		var foot=BASE+Vector3(.441*side,.39,0)
		line.piece(foot,Vector3(.131,.362,.39),line.iron)
		line.piece(foot-Vector3.UP*.149,Vector3(.224,.056,.501),line.metal)
		line.piece(foot+Vector3.UP*.162,Vector3(.234,.069,.525),line.dark)
		for i in 6:
			var vent=BASE+Vector3(.591*side,.789+.071*i,0.)
			line.piece(vent,Vector3(.014,.035,.371),line.dark)
			line.piece(vent+Vector3.UP*.021,Vector3(.049,.021,.398),frame)
		for h in [.796,1.803]:
			line.piece(BASE+Vector3(side*.516,h,-.354),Vector3(.035,.094,.036),line.iron)
		for i in 4:
			var p=BASE+Vector3(.088*side*(i+1),.786,-.344)
			line.piece(p,Vector3(.046,.162,.014),frame)
			line.piece(p+Vector3.UP*.014,Vector3(.029,.13,.024),line.dark)
	for h in [.81,1.77]:
		line.drum(BASE+Vector3(-.555,h,-.339),.022,.022,.173,line.metal)
	for x in [.173,-.173]:
		line.drum(BASE+Vector3(x,.392,0),.049,.049,.377,line.iron)
		for h in [.27,.527]:
			line.drum(BASE+Vector3(x,h,0),.067,.067,.073,line.dark)
	z.collide(z,BASE+Vector3.UP*.11,Vector3(1.2,.22,.68)).set_meta("surface","stone")
	z.collide(z,BASE+Vector3.UP*1.18,Vector3(1.2,1.92,.68)).set_meta("surface","metal")
	z.box(BASE+Vector3.UP*2.18,Vector3(1.44,.08,.96),"655951","steel",true)
	line.piece(BASE+Vector3.UP*2.256,Vector3(1.43,.075,.95),line.frost)

func feeder(line):
	# Two glazed bushings on the roof. The pair lands on the masonry
	# between the boiler house windows, above the path behind the switch.
	var china=z.surf("e4d4ac","plaster")
	for side in [-1.,1.]:
		var pin=BASE+Vector3(side*.281,2.22,.104)
		line.drum(pin+Vector3.UP*.204,.045,.061,.412,line.dark)
		for i in 3:
			line.drum(pin+Vector3.UP*(.136+i*.084),.054,.101,.072,china)
		var start=pin+Vector3.UP*.374
		var end=Vector3(-90.615,4.67+.24*side,-206.24)
		line.piece(end,Vector3(.129,.165,.33),line.iron)
		line.piece(end+Vector3.FORWARD*.147,Vector3(.101,.11,.126),china)
		var prev=start
		for i in range(1,10):
			var f=i/9.
			var tip=start.lerp(end,f)-Vector3.UP*1.583*f*(1.-f)
			line.rod(prev,tip,.024,line.dark)
			prev=tip

func markings(line):
	var ivory=z.surf("e4d4ac","plaster")
	var yellow=z.surf("db9d49","steel")
	var sign=BASE+Vector3(0,1.864,-.352)
	line.piece(sign,Vector3(.925,.246,.026),ivory)
	line.piece(sign+Vector3.FORWARD*.015,Vector3(.891,.213,.012),line.dark)
	line.lettering("ОСВЕЩЕНИЕ",sign+Vector3.FORWARD*.028,.153,"e1cf9f")
	# Enamel number tiles match the boiler house number.
	for i in 2:
		var tile=BASE+Vector3(-.31-.126*i,1.539,-.353)
		line.piece(tile,Vector3(.121,.156,.029),ivory)
		line.lettering("0" if i==0 else "3",tile+Vector3.FORWARD*.023,.139,"2b484b")
	# Stepped triangular warning plate, with a broken black lightning bolt.
	var plate=BASE+Vector3(-.37,1.19,-.355)
	for i in 14:
		var row=plate+Vector3.UP*(.137-i*.02)
		line.piece(row,Vector3(.021+i*.024,.02,.024),line.dark)
		if i>=2 and i<13:
			line.piece(row+Vector3.FORWARD*.011,Vector3(.024*i-.022,.02,.017),yellow)
	var bolt=[Vector3(-.021,.059,-.033),Vector3(.034,-.022,-.033),
		Vector3(-.03,-.008,-.033),Vector3(.019,-.089,-.033)]
	for i in 3:line.rod(plate+bolt[i],plate+bolt[i+1],.021,line.dark)

func disc(at,radius,depth,mat,axis=Vector3.FORWARD,parent=z):
	var mesh=CylinderMesh.new()
	mesh.radial_segments=12
	mesh.rings=1
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=depth
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=mat
	part.position=at
	part.quaternion=Quaternion(Vector3.UP,axis)
	parent.add_child(part)
	return part

func breaker(line):
	var brass=z.surf("988d74","steel")
	line.piece(BASE+Vector3(0,1.27,-.355),Vector3(.352,.733,.046),line.dark)
	line.piece(BASE+Vector3(0,1.27,-.382),Vector3(.298,.69,.023),line.iron)
	disc(HANDLE,.052,.342,line.dark,Vector3.RIGHT)
	for side in [-1.,1.]:
		line.piece(HANDLE+Vector3(.146*side,0,.034),Vector3(.042,.148,.114),brass)
		var mark=BASE+Vector3(0,1.27+side*.294,-.401)
		line.lettering("I" if side>0 else "0",mark,.104,"f7e3b6")
	lever=Node3D.new()
	z.add_child(lever)
	lever.position=HANDLE
	disc(Vector3(0,0,-.255),.044,.346,z.surf("ec8e2c","steel"),Vector3.RIGHT,lever)
	for side in [-1.,1.]:
		z.box(Vector3(side*.112,0,-.127),Vector3(.031,.046,.255),"988d74","steel",false,lever)
		disc(Vector3(side*.157,0,-.255),.048,.026,line.dark,Vector3.RIGHT,lever)
		var socket=BASE+Vector3(.36,1.27+side*.16,-.371)
		disc(socket,.091,.069,line.dark)
		disc(socket+Vector3.FORWARD*.037,.074,.02,brass)
		var lens=disc(socket+Vector3.FORWARD*.055,.058,.034,line.dark)
		if side>0:green=lens
		else:red=lens
		line.lettering("ВКЛ" if side>0 else "ОТКЛ",socket+Vector3(0,.129,.02),.078,"ddcfae")
	glow=z.light(BASE+Vector3(.36,1.27,-.63),.14,1.24,"ff5831")
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=17.
	glow.distance_fade_length=6.

func advance(dt):
	if progress>=1.:return
	progress=minf(progress+dt/.168,1.)
	lever.rotation.x=lerpf(from_angle,to_angle,smoothstep(0.,1.,progress))

func set_power(on:bool,animate:=false):
	from_angle=lever.rotation.x
	to_angle=.95 if on else -.95
	progress=0. if animate else 1.
	if not animate:lever.rotation.x=to_angle
	red.material_override=z.surf("542023") if on else z.surf("ff4526","",true)
	green.material_override=z.surf("6bff9e","",true) if on else z.surf("173e34")
	glow.light_color=Color("7affb2" if on else "ff5831")
	glow.position.y=green.position.y if on else red.position.y
