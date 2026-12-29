extends RefCounted
# Joinery and light fit a specific room, independent of inventory and saves.
const CLOTH=preload("res://window_cloth.gd")
const Props=preload("res://coast_props.gd")
const CURTAINS=["c6a37b","9d5841","beb392","bb9b74","7f9a86","b58657","d7caba","9d6748","bcbba0"]

# Keep work lights local. The narrow cone grazes a wall, not a whole building.
static func pool(parent,origin:Vector3,to:Vector3,tone,energy,reach,spread):
	var light=SpotLight3D.new()
	light.name="TaskCone"
	parent.add_child(light)
	light.position=origin
	light.look_at(parent.to_global(to),Vector3.UP if absf(to.x-origin.x)+absf(to.z-origin.z)>.001 else Vector3.FORWARD)
	light.light_color=Color(tone)
	light.light_energy=energy
	light.spot_angle=spread
	light.spot_angle_attenuation=.726
	light.spot_range=reach
	light.distance_fade_enabled=true
	light.distance_fade_begin=18.
	light.distance_fade_length=12.
	return light

static func shade(p,where,lo,hi,h,finish):
	var instance=MeshInstance3D.new()
	var shell=CylinderMesh.new()
	shell.bottom_radius=lo;shell.top_radius=hi
	shell.radial_segments=14;shell.rings=0
	shell.height=h
	instance.mesh=shell
	instance.position=where
	instance.material_override=finish
	p.add_child(instance)

static func reading_light(z,p,at):
	var metal=z.surf("63523d","zinc")
	var inner=z.surf("ffe4a7","",true)
	for x in [-.221,.221]:
		p.box(at+Vector3(x,.012,.127),Vector3(.025,.022,.272),metal)
	p.box(at,Vector3(.656,.074,.111),metal)
	p.box(at+Vector3(0.,-.039,.006),Vector3(.588,.014,.082),inner)
	pool(p,at+Vector3(.0,-.063,-.051),at+Vector3(0.,-.67,.183),"ffd7a1",1.28,1.859,51.)

static func cottage(z,r,k):
	var p=Props.new()
	p.name="InteriorJoinery"
	r.add_child(p)
	p.setup(z)
	p.set_process(false)
	var wood=z.surf("885f44","ash")
	var dark=z.surf("564339","veneer")
	var patina=z.surf("9e875b","zinc")
	var rail=z.surf("4c4a41","steel")
	var ceramic=z.coating(["53726b","876245","687981","974e3c"][k%4],"enamel")
	var light=z.surf("ffda9e","",true)
	# A cased window wall and skirting. Leave the centre clear for the door.
	for a in [-1.,1.]:
		for y in [.096,2.819]:
			p.box(Vector3(a*3.817,y,0.),Vector3(.062,.148,6.852),dark)
			p.box(Vector3(a*2.289,y,3.394),Vector3(3.086,.148,.069),dark)
		p.box(Vector3(a*.764,1.272,3.364),Vector3(.112,2.55,.127),wood)
		p.box(Vector3(a*3.78,1.462,-3.355),Vector3(.139,2.894,.156),dark)
		if not (a>0. and k in [3,7]):
			z.windows.cloth.hang(z,p,Vector3(2.38*a,2.413,3.225),1.502,1.48,CURTAINS[k],(k+int(a>0. and k==0))%3)
	p.box(Vector3(0.,2.523,3.355),Vector3(1.653,.134,.148),wood)
	for y in [.096,2.819]:p.box(Vector3(0.,y,-3.406),Vector3(7.663,.148,.087),dark)
	# A flared stove-enamel shade, a pale reflector, and a warm frosted lens.
	p.box(Vector3(0.,2.809,0.),Vector3(.024,.185,.024),rail)
	shade(p,Vector3(0.,2.847,0.),.091,.129,.072,ceramic)
	shade(p,Vector3(0.,2.703,0.),.073,.065,.09,patina)
	shade(p,Vector3(0.,2.604,0.),.305,.096,.137,ceramic)
	shade(p,Vector3(0.,2.537,0.),.308,.314,.018,rail)
	shade(p,Vector3(0.,2.515,0.),.162,.281,.035,z.coating("d5b685"))
	shade(p,Vector3(0.,2.476,0.),.087,.129,.066,light)
	var ceiling=OmniLight3D.new()
	p.add_child(ceiling)
	ceiling.position=Vector3(0.,2.366,0.)
	ceiling.light_color=Color("ffe0b0" if k%3!=1 else "ffce9a")
	ceiling.omni_range=5.75;ceiling.light_energy=1.58
	ceiling.distance_fade_enabled=true;ceiling.distance_fade_begin=30.;ceiling.distance_fade_length=12.
	# The sheet and edging protect the boards behind all eight ranges.
	if k<8:
		p.box(Vector3(1.996,1.007,-3.363),Vector3(1.694,2.006,.152),z.surf("86624a" if k%2==0 else "958367","brick"))
		p.box(Vector3(1.996,2.044,-3.329),Vector3(1.772,.084,.228),dark)
		for x in [1.18,2.814]:p.box(Vector3(x,1.016,-3.274),Vector3(.04,2.013,.045),rail)
		p.box(Vector3(2.,.015,-2.866),Vector3(1.647,.021,1.121),z.surf("4a4940","aggregate"))
	# Placement follows the existing clock, television, lamp or book shelf.
	if k in [0,2,3,6]:
		var center=[-.255,0.,-2.219,-2.218,0.,0.,-.113][k]
		var w=1.298 if k in [2,3] else .963
		var h=w*2./3.
		var page="inlet" if k in [2,6] else "birches"
		var origin=Vector3(center,1.875,-3.432)
		z.windows.picture(z,p,page,origin,w,h,0.,"553d2b")
		if k!=3:reading_light(z,p,origin+Vector3(0.,h*.5+.155,.254))
	if k in [1,4,5,7,8]:
		var x=-.388 if k!=8 else 1.836
		for level in [1.59,2.097]:
			p.box(Vector3(x,level,-3.281),Vector3(1.432,.048,.291),wood)
			for dx in [-.523,.523]:
				p.box(Vector3(x+dx,level-.107,-3.392),Vector3(.044,.212,.066),rail)
				p.strut(Vector3(x+dx,level-.181,-3.38),Vector3(x+dx,level-.02,-3.176),.029,rail)
		p.prop("books",Vector3(x-.298,1.615,-3.267),.248,.0,false)
		p.prop("mug",Vector3(x+.416,1.616,-3.277),.132,-.6,false)
		p.prop("paper_stack",Vector3(x+.259,2.123,-3.262),.048,.0,false)
		if k in [4,7]:p.prop("books",Vector3(x-.28,2.124,-3.247),.23,.2,false)
	# Short side light over a desk, or a print opposite the sleeping corner.
	if k in [0,1,4,8]:
		var pos=Vector3(-3.591,2.131,.098)
		p.box(pos,Vector3(.129,.118,.625),ceramic)
		for dz in [-.228,.228]:p.box(pos+Vector3(-.148,.0,dz),Vector3(.246,.037,.029),rail)
		p.box(pos+Vector3(0.,-.062,0.),Vector3(.091,.018,.562),light)
		pool(p,pos-Vector3.UP*.076,Vector3(-2.483,.748,.3),"fff0cc",2.53,2.807,48.)
	if k in [1,5,8]:
		z.windows.picture(z,p,"inlet" if k==1 else "birches",Vector3(3.842,1.764,.467),1.275,.85,-PI*.5)
	p.finish()
