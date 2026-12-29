extends RefCounted
# Reuse glass and the printed plates across the permanent street and
# temporary port rooms. No per-window process or reference to streamed nodes.
var pane:ShaderMaterial
var paper={}
var cloth=preload("res://window_cloth.gd").new()
var condition=Vector4.ZERO
var sky_colour=Color("879c9e")

func update(shift,sky):
	condition=Vector4(shift.daylight,shift.wetness,1.-smoothstep(-8.,.5,shift.air),shift.overcast)
	sky_colour=sky
	if pane:
		pane.set_shader_parameter("outside",condition)
		pane.set_shader_parameter("skyline",sky_colour)

func quad(parent,at,w,h,angle,material,name_):
	var card=MeshInstance3D.new()
	card.name=name_
	var sheet=QuadMesh.new()
	sheet.size=Vector2(w,h)
	card.mesh=sheet
	card.material_override=material
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.position=at
	card.rotation.y=angle
	parent.add_child(card)
	return card

func glass(z,parent,at,w,h,angle=0.):
	if not pane:
		pane=ShaderMaterial.new()
		pane.shader=Shader.new()
		pane.shader.code=FileAccess.get_file_as_string("res://window_light.gdshader")
		pane.resource_name="NorthWindow"
		pane.set_shader_parameter("glaze",z.clouds.get_shader_parameter("cloudbank"))
		pane.set_shader_parameter("outside",condition)
		pane.set_shader_parameter("skyline",sky_colour)
	return quad(parent,at,w,h,angle,pane,"SashGlass")

func print_at(z,parent,kind,at,w,h,angle=0.):
	if not paper.has(kind):
		var mat=StandardMaterial3D.new()
		mat.resource_name="Print/"+kind
		mat.albedo_texture=z.materials.image(kind)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.roughness=.91
		mat.metallic_specular=.17
		paper[kind]=mat
	return quad(parent,at,w,h,angle,paper[kind],"Print_"+kind)

# A sheet sits a few millimetres above its mount. Keep the paper out of
# coplanar walls even in the city at x > 4 km.
func picture(z,p,kind,at,w,h,angle=0.,tint="584236"):
	var dir=Basis(Vector3.UP,angle).z
	p.box(at+dir*.024,Vector3(w+.097,h+.097,.05),z.coating(tint,"veneer"),"",angle)
	p.box(at+dir*.051,Vector3(w+.034,h+.034,.012),z.surf("b6a988","paper"),"",angle)
	return print_at(z,p,kind,at+dir*.063,w,h,angle)

func shop_light(z):
	# Outside the first floor the same grille openings exist in the GLB.
	# The new panes are inside the bars, aligned to the original stone sill.
	var props=preload("res://coast_props.gd").new()
	props.name="WindowJoinery"
	z.add_child(props)
	props.setup(z);props.set_process(false)
	var ash=z.surf("78614a","ash")
	var paint=z.surf("cec4a9","wood")
	var rail=z.surf("403f3a","steel")
	var brass=z.surf("b79655","zinc")
	for opening in [[-3.933,-2.006,2.011,PI*.5],[-3.933,2.006,2.012,PI*.5],[-2.685,3.94,1.596,PI]]:
		var w=opening[2]
		var a=opening[3]
		var p=Transform3D(Basis(Vector3.UP,a),Vector3(opening[0],1.574,opening[1]))
		glass(z,props,p.origin,w,1.106,a)
		for h in [-.55,.55]:
			props.box(p*Vector3(0.,h,0.),Vector3(w+.106,.078,.199),paint,"",a)
		for x in [-w*.5,w*.5,0.]:
			props.box(p*Vector3(x,0.,0.),Vector3(.071,1.085,.177),paint,"",a)
		props.box(p*Vector3(0.,.236,.0),Vector3(w,.05,.158),paint,"",a)
		props.box(p*Vector3(.021,-.16,.103),Vector3(.025,.136,.033),brass,"",a)
		props.box(p*Vector3(0.,-.61,.037),Vector3(w+.179,.061,.319),ash,"",a)
		# Steel exterior security bars and a top sash. The pane remains
		# closed for player collision and sound propagation.
		for i in 7:
			props.box(p*Vector3((float(i)-3.)*w/7.,.0,-.124),Vector3(.018,1.108,.018),rail,"",a)
		props.box(p*Vector3(0.,-.12,-.125),Vector3(w,.026,.019),rail,"",a)
	# Paintwork, framed route print, taped timetable and a working-day
	# notice next to the inside latch.
	picture(z,props,"lightkeeper",Vector3(3.992,1.7,-1.302),.801,1.069,-PI*.5)
	picture(z,props,"timetable",Vector3(.423,1.687,3.853),.61,.815,PI,"46554e")
	props.box(Vector3(3.951,1.132,.94),Vector3(.09,2.242,1.886),z.surf("785a46","brick"))
	for edge in [.016,1.864]:props.box(Vector3(3.886,1.131,edge),Vector3(.062,2.255,.057),rail)
	props.box(Vector3(3.873,2.237,.94),Vector3(.152,.103,1.956),ash)
	props.box(Vector3(3.423,.025,.94),Vector3(1.083,.038,1.902),z.surf("433f39","aggregate"))
	props.tube(Vector3(3.634,2.473,.94),.179,.055,rail)
	for y in [2.15,2.335]:
		props.box(Vector3(3.978,y,-1.996),Vector3(.04,.037,3.802),rail)
	# The brass rail ends before the door jamb.
	for x in [-3.837,3.971]:
		props.box(Vector3(x,.079,.0),Vector3(.067,.154,7.814),ash)
		props.box(Vector3(x,2.421,.0),Vector3(.074,.13,7.828),ash)
	for row in [[.061,-3.88,7.807],[-1.283,3.848,5.13],[3.39,3.848,1.174]]:
		for y in [.079,2.421]:props.box(Vector3(row[0],y,row[1]),Vector3(row[2],.135,.065),ash)
	var wool=z.surf("895847","cloth")
	var hem=z.surf("927c55","linen")
	props.box(Vector3(2.016,.018,1.653),Vector3(1.89,.016,1.173),wool)
	for d in [1.157,1.205,2.099,2.147]:props.box(Vector3(2.016,.029,d),Vector3(1.84,.006,.024),hem)
	for x in [1.151,2.881]:props.box(Vector3(x,.029,1.654),Vector3(.024,.006,1.026),hem)
	props.finish()

func cabin_front(z,r,side,colour):
	var left=side*2.32-1.62
	var right=left+3.24
	var mid=side*2.38
	var sill=.839
	var lintel=2.304
	var low=mid-.749
	var high=mid+.749
	for band in [[left,low,0.,2.96],[high,right,0.,2.96],[low,high,0.,sill],[low,high,lintel,2.96]]:
		var p=Vector3((band[0]+band[1])*.5,(band[2]+band[3])*.5,3.52)
		z.box(p,Vector3(band[1]-band[0],band[3]-band[2],.185),colour,"wood",false,r)
	z.collide(r,Vector3(side*2.32,1.48,3.52),Vector3(3.24,2.96,.185)).set_meta("surface","wood")
	glass(z,r,Vector3(mid,1.565,3.521),1.516,1.49)
	for dx in [-.75,0.,.75]:z.box(Vector3(mid+dx,1.57,3.546),Vector3(.08,1.581,.258),"9e9277","wood",false,r)
	for y in [sill,1.9,lintel]:z.box(Vector3(mid,y,3.532),Vector3(1.57,.079,.237),"b7afa1","wood",false,r)
	z.box(Vector3(mid,.802,3.395),Vector3(1.738,.091,.246),"785946","wood",false,r)
