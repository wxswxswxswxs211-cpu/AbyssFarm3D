extends RefCounted
# South customs, stop 11. Site-local coordinates. The vehicle and the three
# pickup meshes are owned by the motor system and can leave the site.
const Props=preload("res://coast_props.gd")
const FACE=-PI*.5
var p
var rust
var trim
var ink
var iron
var ochre
var sea
var slab
var bulb
var frost
var rng=RandomNumberGenerator.new()

static func build(g,root:Node3D):
	var yard=new()
	yard.p=Props.new()
	yard.p.name="ServiceLane"
	root.add_child(yard.p)
	yard.p.setup(g.zone)
	yard.palette(g.zone)
	yard.rng.seed=11007
	yard.markings()
	yard.bench()
	yard.signs()
	yard.burn_site()
	yard.p.finish()

func palette(z):
	rust=z.surf("a04836","steel")
	trim=z.surf("d3c8a8","steel")
	ink=z.surf("292929","steel")
	iron=z.surf("59504a","steel")
	ochre=z.surf("cb903f","steel")
	sea=z.surf("3e7069","steel")
	slab=z.surf("b5afa1","concrete")
	bulb=z.surf("ffd394","",true)
	frost=z.surf("c9d1cf","snow")

func box(x,y,z,w,h,d,mat,yaw:=.0):
	p.box(Vector3(x,y,z),Vector3(w,h,d),mat,"",yaw)

func markings():
	# Worn paint, no physics in the vehicle lane or between the car and parts.
	for side in [-1.,1.]:
		for j in 9:
			var x=14.+side*1.92
			var z=3.86+j*.81
			box(x,.005,z,rng.randf_range(.087,.129),.009,rng.randf_range(.57,.79),trim)
			if j%3!=0:box(x-side*.087,.005,z-.16,.031,.009,.23,trim)
		box(14.+side*1.01,.006,3.35,1.89,.009,.147,ochre)
		box(14.+side*1.48,.006,10.91,1.01,.009,.131,trim)
		for j in 4:
			box(14.+side*.733,.003,9.8+j*.84,.178,.006,rng.randf_range(.43,.809),iron)
	for j in 10:
		box(12.05+j*.43,.006,2.84,.17,.009,.686,ochre,.54)
	for j in 3:
		box(19.7,-.039,5.05+1.94*j,2.81,.109,1.917,slab)
	# Metal drain between the concrete apron and the workbench.
	box(18.98,.021,7,.131,.018,5.61,ink)
	for j in 32:box(18.98,.035,4.31+j*.174,.14,.014,.074,iron)

func bench():
	# Clear deck Y=.80, X=19.07..20.33, Z=4.4..9.6. Only two collision
	# shapes cover the complete table, tools and their support frame.
	p.block(Vector3(19.7,.4,7),Vector3(1.26,.8,5.2))
	p.block(Vector3(20.41,1.525,7),Vector3(.17,3.05,5.65))
	box(19.7,.752,7,1.26,.096,5.2,iron)
	box(19.7,.639,7,1.205,.13,5.176,sea)
	box(19.09,.664,7,.027,.04,5.176,trim)
	for z in [4.56,6.1,7.9,9.44]:
		for x in [19.21,20.19]:
			box(x,.321,z,.112,.615,.105,sea)
			box(x,.07,z,.147,.108,.144,ink)
		box(19.7,.2,z,1.02,.087,.077,iron)
		p.strut(Vector3(19.22,.221,z),Vector3(19.98,.577,z),.048,iron)
	box(20.18,.2,7,.083,.079,4.94,iron)
	box(20.426,1.525,7,.098,1.45,5.51,sea)
	for z in [4.27,6.10,7.90,9.73]:
		box(20.41,1.512,z,.137,3.015,.095,iron)
		for y in [.97,2.13,2.95]:box(20.318,y,z,.047,.052,.052,trim)
	for j in 3:
		var z=5.2+j*1.8
		box(20.356,1.425,z,.051,1.095,1.66,ink)
		for y in [1.057,1.431,1.763]:box(20.326,y,z,.028,.027,1.62,iron)
		box(20.354,2.105,z,.054,.254,1.654,iron)
		p.sign_text(["ДВИГАТЕЛЬ","РАДИАТОР","КОЛЕСО"][j],Vector3(20.301,2.105,z),.197,"efe4cd",FACE)
	tool_rack()

func tool_rack():
	# Graduated open-end wrenches, screwdrivers and a pair of hammers.
	# The furthest projection is behind the pickup line, X > 20.25.
	for i in 6:
		var z=4.59+.231*i
		var h=.596-.054*i
		box(20.295,1.721-h*.5,z,.032,h,.041,trim)
		for sign_z in [-1.,1.]:
			p.strut(Vector3(20.295,1.699,z),Vector3(20.295,1.783,z+.069*sign_z),.039,trim)
			box(20.295,1.823,z+.069*sign_z,.039,.084,.039,trim)
		box(20.293,1.722-h,z,.041,.089,.081,trim)
		box(20.266,1.722-h,z,.017,.043,.043,ink)
	for i in 7:
		var z=6.424+i*.19
		box(20.303,1.518,z,.03,.572,.03,trim)
		box(20.298,1.673,z,.066,.257,.079,rust if i%3 else ochre)
	box(20.272,1.462,7,.035,.065,1.508,sea)
	for z in [8.434,9.158]:
		box(20.303,1.47,z,.064,.773,.069,ochre)
		box(20.299,1.213,z,.079,.266,.085,iron)
		box(20.303,1.771,z,.094,.111,.358,iron)
		for side in [-1.,1.]:box(20.303,1.771,z+.171*side,.103,.124,.058,trim)

func signs():
	box(20.402,2.695,7,.171,.737,5.712,iron)
	box(20.301,2.695,7,.044,.676,5.64,trim)
	box(20.269,2.695,6.562,.035,.601,4.688,sea)
	box(20.269,2.695,9.34,.035,.601,.803,rust)
	p.sign_text("А В Т О С Е Р В И С",Vector3(20.228,2.687,6.562),.397,"f3e5bb",FACE)
	p.sign_text("11",Vector3(20.228,2.687,9.34),.486,"f5e5c8",FACE)
	box(20.39,3.094,7,.278,.067,5.753,frost)
	# Blade sign visible from the road. Support stays behind the lane.
	p.block(Vector3(20.24,1.78,10.293),Vector3(.176,3.56,.176))
	box(20.24,1.78,10.293,.176,3.56,.176,iron)
	for j in 4:box(20.24,.261+j*.254,10.293,.18,.125,.18,ochre)
	box(20.127,3.16,10.449,2.783,.819,.166,iron)
	box(20.127,3.16,10.548,2.717,.746,.041,trim)
	box(20.127,3.16,10.586,2.628,.658,.047,rust)
	p.sign_text("РЕМОНТ",Vector3(20.127,3.163,10.632),.52,"f6ebcf")
	box(20.127,3.599,10.449,2.813,.069,.216,frost)
	p.strut(Vector3(20.407,2.927,7),Vector3(19.341,3.284,7),.078,iron)
	box(19.34,3.237,7,.326,.128,1.835,ink)
	box(19.34,3.15,7,.238,.057,1.697,bulb)
	p.lamp(Vector3(18.968,2.948,7),"ffe4b6",6.28,2.04)

func burn_site():
	# Single feathered soot patch. Never place a blocker ahead of the wreck.
	for side in [-1.,1.]:
		for j in 6:
			box(-14.+side*1.87,.001,1.47+1.046*j,.123,.008,.935,trim if j%3==0 else iron)
		for i in 19:
			var x=-14.+side*rng.randf_range(1.04,2.31)
			var z=rng.randf_range(1.47,6.36)
			box(x,.024,z,rng.randf_range(.036,.113),rng.randf_range(.021,.054),rng.randf_range(.051,.233),iron if i%5==0 else ink,rng.randf_range(-PI,PI))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center=Vector3(-14.,.009,4.)
	var ring=[]
	for i in 32:
		var a=TAU*i/32.
		ring.append(Vector3(sin(a)*2.56,0.,cos(a)*3.77)*rng.randf_range(.779,1.))
	for i in ring.size():
		var a=ring[i]
		var b=ring[(i+1)%ring.size()]
		var inner=[a*.674,b*.674]
		for v in [Vector3.ZERO,inner[0],inner[1],inner[0],a,b,inner[0],b,inner[1]]:
			st.set_color(Color(.075,.065,.061,.886 if v!=a and v!=b else .0))
			st.set_normal(Vector3.UP)
			st.add_vertex(center+v)
	var ash=StandardMaterial3D.new()
	ash.vertex_color_use_as_albedo=true
	ash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ash.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mark=MeshInstance3D.new()
	mark.mesh=st.commit()
	mark.material_override=ash
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visibility_range_end=96.
	p.add_child(mark)
