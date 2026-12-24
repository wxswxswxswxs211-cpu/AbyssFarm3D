extends RefCounted

# The maintenance driver's tracks bend east across the concrete apron.
# Keep the walkable surface flat and reuse the valley's MultiMesh batches.
const ENTRY=Vector3(.3,0,147.45)
const BEND=Vector3(-22.8,0,148.)
const FOREST=Vector3(-22.7,0,88.)
const CABINS=Vector3(-22.7,0,30.)
const SHOP=Vector3(-20.8,0,9.)
var line
var cream
var red
var enamel

static func build(south):
	var trail=new()
	trail.line=south
	trail.paint()
	trail.ruts()
	trail.signs()

func paint():
	# Low self-light on the actual reflective paint only. Do not modify the
	# cached materials, or every other sign on Station Street will glow.
	cream=line.z.surf("ebd9ae").duplicate()
	cream.emission_enabled=true
	cream.emission=Color("f4d493")
	cream.emission_energy_multiplier=.27
	red=line.z.surf("c5452e","steel").duplicate()
	red.emission_enabled=true
	red.emission=Color("ee4220")
	red.emission_energy_multiplier=.18
	enamel=line.z.surf("2c514e","steel")

func ruts():
	var crust=line.z.surf("aca89b","snow")
	var track=line.z.surf("756f66","snow")
	var points=[]
	# The alley between cabin walls narrows to the west. Thread the tyre
	# tracks through it without clipping the house at x = -26.
	for i in 93:
		var depth=16.+i*1.4
		var bend=(.29*sin(i*.14)+.15*cos(i*.21))*smoothstep(27.,36.,depth)*(1.-smoothstep(135.,145.,depth))
		points.append(Vector3(-20.5-.5*smoothstep(25.,33.,depth)+bend,0.,depth))
	for i in range(1,9):
		var a=i*PI/16.
		points.append(Vector3(-16.3-4.7*cos(a),0.,144.8+4.7*sin(a)))
	points.append(Vector3(1.6,0.,149.5))
	for i in range(1,points.size()):
		var d=points[i]-points[i-1]
		var yaw=atan2(d.x,d.z)
		var mid=points[i-1]+d*.5
		var paved=mid.z>=144.7
		mid.y=.009 if paved else -.018
		for side in [-1.,1.]:
			var p=mid+Vector3.RIGHT.rotated(Vector3.UP,yaw)*(.67*side)
			# Along the bend the outer wheel travels further.
			var length=d.length()+.08+(.13 if side<0 and i>=93 and i<=100 else 0.)
			var width=.51+.039*sin(i*.37+side)
			line.piece(p,Vector3(width,.015,length),crust,yaw)
			line.piece(p+Vector3.UP*.004,Vector3(width*.54,.017,length),track,yaw)
	for depth in [38.,49.,60.,71.,81.,97.,108.,119.,130.,141.]:
		stake(Vector3(-22.62,0.,depth))
	for x in [-15.,-7.]:
		stake(Vector3(x,0.,147.65))

func stake(base):
	line.piece(base+Vector3.UP*.68,Vector3(.117,1.42,.118),line.metal)
	line.piece(base+Vector3.UP*1.166,Vector3(.138,.446,.139),red)
	line.piece(base+Vector3.UP*1.224,Vector3(.144,.103,.145),cream)
	line.piece(base+Vector3.UP*.995,Vector3(.144,.04,.145),cream)
	line.piece(base+Vector3.UP*1.394,Vector3(.145,.036,.147),line.frost)

func signs():
	# Rotations face the reader. Local +X on the east-facing sign means north.
	post(ENTRY)
	panel(ENTRY,2.08,.18,-1,-1)
	post(BEND,true)
	panel(BEND,2.07,PI*.5,1,null)
	panel(BEND,2.79,0.,0,-1)
	for base in [FOREST,CABINS]:
		post(base)
		panel(base,2.08,0.,0,0)
	post(SHOP)
	panel(SHOP,2.08,0.,1,null)

func post(base,high=false):
	var height=2.96 if high else 2.24
	line.piece(base+Vector3.UP*(height*.5-.02),Vector3(.106,height+.04,.106),line.iron)
	line.z.collide(line.z,base+Vector3.UP*height*.5,Vector3(.106,height,.106)).set_meta("surface","metal")
	for h in [.74,1.12]:
		line.piece(base+Vector3.UP*h,Vector3(.128,.354,.127),red)
		line.piece(base+Vector3.UP*(h+.12),Vector3(.133,.084,.132),cream)

func panel(base,h,yaw,toward_shop,toward_station):
	var p=base+Vector3.UP*h
	line.piece(p,Vector3(2.54,.596,.126),line.metal,yaw)
	line.piece(p,Vector3(2.48,.549,.136),enamel,yaw)
	line.piece(p+Vector3.UP*.309,Vector3(2.58,.057,.171),line.frost,yaw)
	face(p,yaw,"МАГАЗИН",toward_shop)
	if toward_station!=null:face(p,yaw+PI,"СТАНЦИЯ",toward_station)

func face(p,yaw,caption,direction):
	var side=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var at=p+Vector3.BACK.rotated(Vector3.UP,yaw)*.077
	var order=-1 if direction<0 else 1
	line.lettering(caption,at-side*.233*order,.228,"ebdfbe",yaw)
	var label=line.z.get_child(-1)
	label.shaded=false
	label.visibility_range_end=40.
	var center=at+side*.954*order
	var forward=side*direction if direction!=0 else Vector3.UP
	var crosswise=Vector3.UP if direction!=0 else side
	var tip=center+forward*.167
	line.rod(center-forward*.177,tip,.053,cream)
	for s in [-1,1]:
		line.rod(tip,center+crosswise*.142*s,.054,cream)
