extends RefCounted
## Cooking range. The front is +Z. Life owns collision, fuel, light and fire.
const Props=preload("res://coast_props.gd")
const BLACK="27292a"
const IRON="636365"
const OXIDE="80483a"
const BRASS="c69a64"
const FLUE_Z=-.154
var p
var cast_iron
var rim
var enamel
var oxide
var clay
var ash
var rounds=[]

static func build(zone,at:Vector3,heading:float,flue_top:=2.84)->Node3D:
	var stove=new()
	return stove.assemble(zone,at,heading,flue_top)

func assemble(zone,at,heading,flue_top):
	p=Props.new()
	p.name="IronRange"
	zone.add_child(p)
	p.setup(zone)
	p.global_position=at
	p.rotation.y=heading
	p.set_process(false)
	cast_iron=zone.surf(BLACK,"steel")
	rim=zone.surf(IRON,"zinc")
	enamel=zone.surf("3e635e","enamel")
	oxide=zone.surf(OXIDE,"steel")
	clay=zone.surf("a36d50","brick")
	ash=zone.surf("51453e","concrete")
	plinth()
	firebox()
	casing()
	cooktop()
	flue(flue_top)
	p.finish()
	batch_rounds()
	return p

static func firewood(room,zone):
	var wood=Props.new()
	room.add_child(wood)
	wood.setup(zone)
	wood.set_process(false)
	var bark=zone.surf("604331","wood")
	var coal=zone.surf("372b29","concrete")
	var grain=zone.surf("89603b","wood")
	# Split billets resting on the grate. Keep the front low enough to
	# see the base of the flames. The end grain faces the player.
	for i in 3:
		var yaw=[-.14,.08,.21][i]
		var origin=Vector3((i-1)*.203,.378,.059+.045*cos(4.*i))
		var length=.435+.058*sin(8.*i)
		wood.box(origin,Vector3(.163,.124,length),bark,"",yaw)
		for s in [-1.,1.]:
			var tip=origin+Vector3(0.,0.,s*length*.504).rotated(Vector3.UP,yaw)
			wood.box(tip,Vector3(.129,.098,.009),grain,"",yaw)
			wood.box(tip+Vector3(.023,.021,.006*s).rotated(Vector3.UP,yaw),Vector3(.014,.064,.005),bark,"",yaw)
			wood.box(origin+Vector3(.076*s,0.,0.).rotated(Vector3.UP,yaw),Vector3(.044,.079,length*.94),coal,"",yaw)
		for j in 4:
			var offset=Vector3(.045*cos(i+j*2.7),.06,.147-.096*j)
			wood.box(origin+offset.rotated(Vector3.UP,yaw),Vector3(.083,.026,.084),coal,"",yaw)
	for i in 2:
		wood.box(Vector3(.016,.479,-.062+i*.184),Vector3(.57-i*.056,.062,.083),coal if i==0 else bark,"",.14-i*.25)
	wood.finish()
	return wood

func plate(x,y,z,w,h,d,mat):
	p.box(Vector3(x,y,z),Vector3(w,h,d),mat)

func plinth():
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var foot=Vector3(.536*s,0.,.324*t)
			p.strut(foot+Vector3.UP*.034,Vector3(.494*s,.146,.297*t),.089,cast_iron)
			p.box(foot+Vector3.UP*.021,Vector3(.146,.042,.127),rim)
			p.box(foot+Vector3.UP*.05,Vector3(.116,.025,.106),oxide)
	plate(0,.128,0,1.249,.046,.833,cast_iron)
	plate(0,.149,0,1.264,.016,.846,rim)
	plate(0,.209,-.028,1.171,.13,.714,cast_iron)
	plate(0,.268,0,1.222,.026,.818,rim)
	# Inset ash drawer with air slots and a raised wire pull.
	plate(0,.206,.355,.895,.094,.067,enamel)
	for s in [-1.,1.]:
		for j in 6:plate(s*(.188+j*.041),.207,.392,.022,.054,.009,cast_iron)
		plate(.105*s,.211,.406,.023,.024,.042,oxide)
		stud(.513*s,.209,.34,.023)
	plate(0,.211,.427,.233,.023,.027,rim)

func firebox():
	# The free volume for logs and embers starts at y=.31. Offset every
	# other refractory course by half a brick, including the cut end pieces.
	plate(0,.612,-.35,1.162,.684,.122,cast_iron)
	for row in 5:
		var y=.347+row*.13
		var offset=.11 if row%2 else 0.
		for j in 5:
			var a=-.44+j*.22-offset
			var b=minf(.44,a+.22)
			a=maxf(-.44,a)
			if b>a:
				plate((a+b)*.5,y,-.255,b-a-.008,.121,.077,ash if row==4 or (row+j)%5==0 else clay)
		for s in [-1.,1.]:
			for j in 4:
				var a=-.204+j*.198-offset
				var b=minf(.39,a+.198)
				a=maxf(-.204,a)
				if b>a:
					plate(.473*s,y,(a+b)*.5,.073,.121,b-a-.008,clay if row<4 and (row-j)%4 else ash)
	plate(0,.286,.043,.88,.018,.675,ash)
	for j in 13:plate(-.396+.066*j,.301,.047,.031,.014,.659,cast_iron)
	plate(0,.292,.389,.886,.032,.039,cast_iron)
	# Top grate rests on both side lips, clear of the log and flame volume.
	for s in [-1.,1.]:plate(s*.423,.946,.081,.049,.025,.628,oxide)
	for j in 17:plate(-.40+.05*j,.954,.083,.016,.022,.601,rim)
	for d in [-.193,.357]:plate(0,.944,d,.854,.021,.024,cast_iron)

func casing():
	for s in [-1.,1.]:
		plate(.545*s,.726,-.017,.086,.891,.763,cast_iron)
		plate(.592*s,.734,-.036,.024,.818,.626,enamel)
		# Pressed ribs, folded corner seams, and front casting screws.
		for j in 7:plate(.608*s,.735,-.284+j*.082,.014,.645,.029,enamel)
		for d in [-.357,.29]:plate(.598*s,.728,d,.038,.885,.049,rim)
		plate(.528*s,.619,.366,.167,.67,.067,cast_iron)
		plate(.532*s,.618,.405,.118,.651,.028,enamel)
		plate(.454*s,.619,.412,.033,.652,.037,rim)
		for y in [.354,.877]:stud(.53*s,y,.419,.018)
		for y in [.462,.762]:plate(.534*s,y,.42,.106,.021,.015,oxide)
	plate(0,1.071,-.013,1.195,.208,.796,cast_iron)
	plate(0,1.071,.391,1.164,.173,.049,enamel)
	plate(0,.982,.402,1.221,.021,.047,rim)
	for s in [-1.,1.]:
		# Small turned brass draught knobs with dark bezels and index marks.
		var x=.49*s
		disc(Vector3(x,1.074,.419),.068,.016,BLACK,Vector3.BACK)
		disc(Vector3(x,1.074,.431),.047,.018,BRASS,Vector3.BACK)
		plate(x,1.089,.441,.008,.039,.005,cast_iron)
		for j in 6:plate(s*(.128+.046*j),1.072,.417,.024,.084,.009,cast_iron)
	# Small foundry mark stamped into the fascia.
	disc(Vector3(0,1.072,.417),.072,.013,OXIDE,Vector3.BACK)
	disc(Vector3(0,1.072,.426),.058,.011,BLACK,Vector3.BACK)
	for j in 3:
		var delta=Vector3(.042,0,0).rotated(Vector3.BACK,PI*j/3.)
		var mid=Vector3(0,1.072,.433)
		p.strut(mid-delta,mid+delta,.009,rim)

func cooktop():
	plate(0,1.179,0,1.251,.035,.844,oxide)
	plate(0,1.208,0,1.30,.049,.89,cast_iron)
	plate(0,1.232,0,1.284,.016,.876,rim)
	plate(0,1.241,0,1.23,.013,.812,cast_iron)
	for s in [-1.,1.]:
		var x=.305*s
		var r=.207 if s<0. else .168
		# Nested removable rings, with a square socket for the lid lifter.
		for j in 3:
			var radius=r*(1.-.265*j)
			disc(Vector3(x,1.249+.006*j,.056),radius,.009,BLACK)
			disc(Vector3(x,1.252+.006*j,.056),radius-.012,.007,IRON)
		plate(x,1.268,.056,.036,.004,.024,cast_iron)
		for t in [-1.,1.]:disc(Vector3(s*.566,1.248,t*.351),.016,.009,IRON)

func flue(top):
	disc(Vector3(0,(top+1.25)*.5,FLUE_Z),.108,top-1.25,BLACK)
	disc(Vector3(0,1.273,FLUE_Z),.151,.056,IRON)
	disc(Vector3(0,1.318,FLUE_Z),.131,.041,OXIDE)
	for y in [1.418,2.095,top-.043]:
		disc(Vector3(0,y,FLUE_Z),.115,.047,IRON)
		disc(Vector3(0,y-.022,FLUE_Z),.117,.011,OXIDE)
		plate(.114,y,FLUE_Z,.035,.034,.033,cast_iron)
	disc(Vector3(.135,1.575,FLUE_Z),.013,.188,IRON,Vector3.RIGHT)
	disc(Vector3(.232,1.575,FLUE_Z),.023,.112,BRASS,Vector3.BACK)

func stud(x,y,z,r):
	disc(Vector3(x,y,z),r,.013,BLACK,Vector3.BACK)
	disc(Vector3(x,y,z+.007),r*.71,.012,BRASS,Vector3.BACK)

func disc(center:Vector3,r:float,height:float,tint:String,axis:=Vector3.UP):
	var frame=Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(r,height,r))
	rounds.append([Transform3D(frame,center),Color(tint)])

# One coloured cylinder batch per stove, including the pipe, hob and hardware.
func batch_rounds():
	var cylinder=CylinderMesh.new()
	cylinder.radial_segments=16
	cylinder.rings=0
	cylinder.height=1.
	cylinder.top_radius=1.
	cylinder.bottom_radius=1.
	var group=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_colors=true
	group.mesh=cylinder
	group.instance_count=rounds.size()
	for i in rounds.size():
		group.set_instance_transform(i,rounds[i][0])
		group.set_instance_color(i,rounds[i][1])
	var steel=rim.duplicate()
	steel.albedo_color=Color.WHITE
	steel.vertex_color_use_as_albedo=true
	steel.vertex_color_is_srgb=true
	steel.roughness=.98
	steel.metallic=.32
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=group
	batch.material_override=steel
	p.add_child(batch)
