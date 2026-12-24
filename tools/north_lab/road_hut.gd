extends RefCounted

# Road crew warming post, east verge. The walk from the road stays level,
# with the open porch shielded from the north. Only the room is heated.
const BOUNDS:Rect2=Rect2(17,-180,6,8)
const PORCH:Rect2=Rect2(14.848,-175.622,2.152,2.344)
const DOOR:Vector3=Vector3(17,0,-174.45)
const STOVE:Vector3=Vector3(22.39,0,-177.7)
const HEADING:float=-PI*.5
const WOOD:Vector3=Vector3(18.52,.707,-179.31)
const BARK:Vector3=Vector3(19.51,.707,-179.31)
const KINDLING:Vector3=Vector3(20.36,.707,-179.31)
const LIGHTER:Vector3=Vector3(20.98,.707,-179.31)
var line
var z
var paint
var trim
var umber
var plank
var oxide
var paper
var enamel

# A low, wind-bent plume makes a lit stove legible from the bend.
static func flue():
	var p=CPUParticles3D.new()
	p.emitting=false
	p.amount=31;p.lifetime=4.25
	p.position=STOVE+Vector3(.154,5.26,0.)
	p.direction=Vector3(-.24,1.,.04)
	p.spread=13.
	p.initial_velocity_min=.94;p.initial_velocity_max=1.45
	p.gravity=Vector3(-.52,-.164,.15)
	p.scale_amount_min=.8;p.scale_amount_max=1.23
	p.scale_amount_curve=Curve.new()
	p.scale_amount_curve.add_point(Vector2(0.,.15))
	p.scale_amount_curve.add_point(Vector2(1.,1.))
	p.color_ramp=Gradient.new()
	p.color_ramp.colors=PackedColorArray([Color(.3,.275,.238,.33),Color(.48,.451,.411,.0)])
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	render_mode unshaded, cull_disabled, depth_draw_never;
	void vertex(){
		float size=length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*size,INV_VIEW_MATRIX[1]*size,INV_VIEW_MATRIX[2]*size,MODEL_MATRIX[3]);
	}
	void fragment(){
		vec2 xy=(floor(UV*14.)+.5)/14.-.5;
		ALBEDO=COLOR.rgb;
		ALPHA=COLOR.a*(1.-smoothstep(.1,.5,length(xy)));
	}"""
	mat.render_priority=1
	var puff=QuadMesh.new()
	puff.size=Vector2(2.8,2.4);puff.material=mat
	p.mesh=puff;p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

static func build(tools):
	var hut=new()
	hut.line=tools
	hut.z=tools.z
	hut.shell()
	hut.roof()
	hut.porch()
	hut.workshop()
	tools.finish()

func solid(p,size,mat,surface="wood"):
	line.piece(p,size,mat)
	z.collide(z,p,size).set_meta("surface",surface)

func shell():
	paint=z.surf("4d726b","wood")
	trim=z.surf("d1bea0","wood")
	umber=z.surf("564034","wood")
	plank=z.surf("a47a55","wood")
	oxide=z.surf("a13b27","steel")
	enamel=z.surf("284342","steel")
	paper=z.surf("e5d3aa","steel")
	# Floorboards are a single quiet physics surface. No raised doorstep.
	z.collide(z,Vector3(20,-.036,-176),Vector3(6,.126,8)).set_meta("surface","wood")
	for i in 32:
		line.piece(Vector3(20,-.03,-179.875+i*.25),Vector3(6,.114,.246),plank if i%5 else z.surf("936f50","wood"))
	solid(Vector3(20,1.45,-180),Vector3(6.18,2.9,.18),paint)
	solid(Vector3(23,1.45,-176),Vector3(.18,2.9,7.82),paint)
	# Wall blanks either side of the two lights and the 1.60 m opening.
	for limits in [[-179.91,-178.5],[-176.5,-175.25],[-173.65,-172.09]]:
		solid(Vector3(17,1.45,(limits[0]+limits[1])*.5),Vector3(.18,2.9,limits[1]-limits[0]),paint)
	solid(Vector3(17,2.61,DOOR.z),Vector3(.18,.58,1.6),paint)
	solid(Vector3(17.78,1.45,-172),Vector3(1.74,2.9,.18),paint)
	solid(Vector3(21.87,1.45,-172),Vector3(2.44,2.9,.18),paint)
	window(Vector3(17,0,-177.5),HEADING)
	window(Vector3(19.65,0,-172),0.)
	# Painted corner boards and timber courses. Stop the seams at the frames.
	for x in [17.,23.]:
		for depth in [-180.,-172.]:
			line.piece(Vector3(x,1.46,depth),Vector3(.251,2.92,.25),trim)
	for i in 14:
		var y=.13+i*.201
		line.piece(Vector3(23.094,y,-176),Vector3(.035,.031,8),umber)
		line.piece(Vector3(20,y,-180.094),Vector3(6,.031,.035),umber)
		for limits in [[-180.,-178.5],[-176.5,-175.25],[-173.65,-172.]]:
			line.piece(Vector3(16.906,y,(limits[0]+limits[1])*.5),Vector3(.035,.031,limits[1]-limits[0]),umber)
		for limits in [[17.,18.65],[20.65,23.]]:
			line.piece(Vector3((limits[0]+limits[1])*.5,y,-171.906),Vector3(limits[1]-limits[0],.031,.035),umber)
	for depth in [-179.6,-177.2,-174.8,-172.4]:
		line.piece(Vector3(20,2.79,depth),Vector3(6,.202,.149),umber)
	solid(Vector3(20,2.943,-176),Vector3(6,.142,8),plank)

func window(p,angle):
	var out=Vector3.BACK.rotated(Vector3.UP,angle)
	var across=Vector3.RIGHT.rotated(Vector3.UP,angle)
	for dim in [[.49,.98],[2.66,.48]]:
		line.piece(p+Vector3.UP*dim[0],Vector3(2,dim[1],.18),paint,angle)
	var body=z.collide(z,p+Vector3.UP*1.45,Vector3(2,2.9,.154))
	body.rotation.y=angle
	body.set_meta("surface","wood")
	for i in [-1,0,1]:
		line.piece(p+across*i+Vector3.UP*1.7,Vector3(.11 if i else .06,1.48,.256),trim,angle)
	for y in [.98,1.93,2.42]:
		line.piece(p+Vector3.UP*y,Vector3(2.18,.075,.274),trim,angle)
	line.piece(p+Vector3.UP*.901+out*.058,Vector3(2.25,.091,.331),umber,angle)
	line.piece(p+Vector3.UP*.973+out*.217,Vector3(2.23,.068,.167),line.frost,angle)
	line.piece(p+Vector3.UP*2.519+out*.13,Vector3(2.32,.085,.155),trim,angle)

func roof():
	# Ridge runs west to east. Continuous steel pitches take hits even
	# after the separate seasonal snow layer recedes.
	for side in [-1.,1.]:
		for x in [17.,23.]:
			for i in 20:
				var h=1.48-i*.074
				line.piece(Vector3(x,2.9+h*.5,-176+side*(i+.5)*.2),Vector3(.181,h,.2),paint)
			var end=x+.135*signf(x-20.)
			line.rod(Vector3(end,4.39,-176),Vector3(end,2.75,-176+side*4.44),.145,trim)
		var mid=Vector3(20,3.608,-176+side*2.22)
		var panel=z.box(mid,Vector3(6.91,.138,4.79),"553e37","steel")
		panel.rotation.x=side*atan(.37)
		z.collide(panel,Vector3.ZERO,panel.mesh.size).set_meta("surface","metal")
		z.box(mid+Vector3.UP*.119,Vector3(6.92,.102,4.78),"d0d4ca","snow").rotation.x=panel.rotation.x
		for i in 13:
			var p=Vector3(16.61+.565*i,4.499,-176)
			line.rod(p,p+Vector3(0,-1.636,side*4.42),.043,line.metal)
		line.piece(Vector3(20,2.783,-176+4.44*side),Vector3(6.98,.185,.117),umber)
	line.piece(Vector3(20,4.509,-176),Vector3(7,.143,.179),line.metal)
	# Outside stack directly over life.furnace's flue.
	var pipe=STOVE+Vector3.RIGHT*.154
	line.drum(pipe+Vector3.UP*3.907,.123,.123,2.33,line.dark)
	for y in [3.97,4.47,4.955]:
		line.drum(pipe+Vector3.UP*y,.153,.153,.066,line.iron)
	for side in [-1.,1.]:
		line.piece(pipe+Vector3(.11*side,5.119,0),Vector3(.021,.212,.052),line.dark)
	line.drum(pipe+Vector3.UP*5.261,.038,.253,.162,line.metal)

func porch():
	# The two threshold slabs end at the porch. Snow on the remaining
	# approach belongs to the terrain and still takes boot impressions.
	for i in 2:
		line.piece(Vector3(14.27+i*.498,.003,DOOR.z),Vector3(.476,.046,1.735),z.surf("948572","concrete"))
	line.piece(Vector3(16,.001,DOOR.z),Vector3(2,.055,2.12),umber)
	solid(Vector3(16.07,1.23,-175.444),Vector3(1.676,2.46,.099),paint)
	for depth in [-175.44,-173.46]:
		solid(Vector3(15.2,1.226,depth),Vector3(.166,2.452,.166),umber)
		line.rod(Vector3(15.2,1.895,depth),Vector3(15.81,2.431,depth),.101,trim)
		line.piece(Vector3(15.2,.266,depth),Vector3(.181,.532,.181),line.iron)
		line.piece(Vector3(17,1.174,DOOR.z+signf(depth-DOOR.z)*.86),Vector3(.293,2.35,.116),trim)
	line.piece(Vector3(17,2.381,DOOR.z),Vector3(.293,.14,1.91),trim)
	solid(Vector3(15.97,2.515,DOOR.z),Vector3(2.244,.143,2.344),line.metal,"metal")
	line.piece(Vector3(15.97,2.618,DOOR.z),Vector3(2.25,.089,2.36),line.frost)
	# Red enamel placard, plus a second small one facing approaching traffic.
	line.piece(Vector3(16.838,3.269,-176),Vector3(.099,.642,3.301),paper)
	line.piece(Vector3(16.775,3.269,-176),Vector3(.056,.567,3.214),oxide)
	line.lettering("ОБОГРЕВ",Vector3(16.738,3.269,-176),.457,"fff1cf",HEADING)
	line.piece(Vector3(21.827,1.839,-171.85),Vector3(1.898,.927,.116),paper)
	line.piece(Vector3(21.827,1.839,-171.78),Vector3(1.8,.843,.053),oxide)
	line.lettering("ПУНКТ",Vector3(21.827,2.019,-171.745),.267,"fff1cf",0.)
	line.lettering("ОБОГРЕВА",Vector3(21.827,1.658,-171.745),.26,"fff1cf",0.)
	for i in range(-2,3):
		var b=Vector3(21.834+i*.255,1.088,-171.858)
		line.rod(b+Vector3(.105,.126,0),b+Vector3(-.105,0,0),.06,paper)
		line.rod(b+Vector3(.105,-.126,0),b+Vector3(-.105,0,0),.06,paper)
	line.piece(Vector3(15.831,2.366,DOOR.z),Vector3(.299,.143,.647),line.dark)
	line.piece(Vector3(15.831,2.274,DOOR.z),Vector3(.235,.069,.56),z.glass)
	z.streetlights.append(z.light(Vector3(15.777,2.099,DOOR.z),0.,4.619,"ffbc78"))

func workshop():
	# Fireproof backing and a flush hearth plate leave the furnace accessible.
	line.piece(STOVE+Vector3(.489,1.345,0),Vector3(.046,2.69,2.169),z.surf("976653","brick"))
	line.piece(STOVE+Vector3(-.174,.038,0),Vector3(1.363,.016,1.795),line.iron)
	# Slatted worktop shares its surface with the pickup anchors.
	var top=Vector3(19.72,WOOD.y-.047,WOOD.z)
	solid(top,Vector3(3.823,.094,1.),plank)
	for dx in [-1.748,1.748]:
		for dz in [-.391,.391]:
			solid(top+Vector3(dx,-.352,dz),Vector3(.103,.615,.106),umber)
	line.piece(top+Vector3(0,-.117,.431),Vector3(3.811,.157,.073),umber)
	line.piece(top+Vector3(0,-.339,-.388),Vector3(3.501,.102,.06),umber)
	# An old paint tin supports the upright pole. Leave the upper part
	# clear so the player can still target the item from either side.
	line.drum(KINDLING+Vector3.UP*.113,.097,.091,.226,oxide)
	line.drum(KINDLING+Vector3.UP*.222,.101,.101,.022,line.iron)
	line.drum(KINDLING+Vector3.UP*.234,.088,.088,.005,line.dark)
	# Duty roster and a small hand-drawn road survey behind the supplies.
	line.piece(Vector3(19.792,1.687,-179.851),Vector3(2.775,1.188,.092),umber)
	line.piece(Vector3(19.792,1.687,-179.797),Vector3(2.704,1.11,.032),enamel)
	line.lettering("ДЭУ • 07",Vector3(19.103,2.035,-179.767),.184,"f4e0b7",0.)
	for i in 4:
		line.piece(Vector3(19.073,1.35+i*.136,-179.767),Vector3(.922,.012,.019),paper)
		line.piece(Vector3(18.733,1.402+i*.136,-179.767),Vector3(.144,.045,.021),oxide)
	line.piece(Vector3(20.377,1.697,-179.764),Vector3(1.256,.858,.021),paper)
	var track=[Vector3(20.791,1.341,-179.738),Vector3(20.791,1.982,-179.738),Vector3(19.921,1.982,-179.738)]
	for i in 2:
		line.rod(track[i],track[i+1],.024,oxide)
	for p in track:
		line.piece(p,Vector3(.062,.062,.028),enamel)
	# Boot bench, coat pegs and a hung road worker's reflective vest.
	solid(Vector3(22.506,.413,-174.286),Vector3(.671,.109,2.665),plank)
	for depth in [-175.413,-173.159]:
		solid(Vector3(22.506,.179,depth),Vector3(.572,.358,.106),umber)
	line.piece(Vector3(22.854,1.902,-174.286),Vector3(.111,.171,2.734),umber)
	for i in 5:
		line.piece(Vector3(22.706,1.894,-175.337+i*.525),Vector3(.219,.052,.056),line.iron)
	for side in [-1,1]:
		line.piece(Vector3(22.681,1.426,-174.812+side*.139),Vector3(.108,.655,.244),oxide)
		line.piece(Vector3(22.677,1.802,-174.812+side*.134),Vector3(.113,.253,.135),oxide)
		for y in [1.225,1.365]:
			line.piece(Vector3(22.617,y,-174.812+side*.139),Vector3(.028,.058,.243),paper)
	# A low-wattage shade marks the worktop even when the fire is out.
	var bulb=Vector3(19.65,2.394,-177.978)
	line.piece(bulb+Vector3.UP*.276,Vector3(.026,.512,.026),line.dark)
	line.drum(bulb+.101*Vector3.UP,.082,.242,.159,enamel)
	line.drum(bulb,.076,.076,.111,z.surf("ffcd8b","",true))
	var lamp=z.light(bulb-Vector3.UP*.11,1.386,3.95,"ffcd89",true)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=24.
	lamp.distance_fade_length=9.
