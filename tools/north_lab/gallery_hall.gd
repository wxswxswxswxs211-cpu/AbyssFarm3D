extends RefCounted
# Separate floor and wall colliders keep bore clearance, reverb and impact
# type on the same physical surfaces. Coordinates below are local metres.
const ORIGIN=Vector3(96.,192.,64.)
const LINE=-6.22
const LANE=3.55
const LENGTHS=[8.,15.,25.]
const MIRROR=Vector3(0,1.515,8.442)
const Glass=preload("res://range_mirror.gd")
const Hit=preload("res://impacts.gd")
const Pixel=preload("res://pixel.gd")
const SHEET={
	"laminate":[1.21,.46,.005],"blueplate":[2.24,.37,.36],
	"cast":[3.68,.27,.08],"blockwork":[3.,.51,.016],"whitewash":[3.13,.27,.012]
}
var z
var root=Node3D.new()
var racks=preload("res://gallery_racks.gd").new()
var anchors=[]
var boards=[]
var tallies=[[],[],[]]
var dyes={}
var printed
var fixtures={}
var paint=BoxMesh.new()
var last_hit=-1
var last_at=0

func mat(col,kind):
	var key=kind+col
	if key in dyes:return dyes[key]
	if kind=="light":return z.surf(col,"",true)
	if not kind in SHEET:return z.surf(col,kind)
	var s=StandardMaterial3D.new()
	var setup=SHEET[kind]
	if not kind in fixtures:
		fixtures[kind]=[z.materials.image("field_"+kind),z.materials.image("field_"+kind+"_nr")]
	s.resource_name="gallery/"+key
	s.albedo_texture=fixtures[kind][0]
	s.normal_texture=fixtures[kind][1]
	s.roughness_texture=s.normal_texture
	s.normal_enabled=true
	s.normal_scale=setup[1]
	s.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	s.metallic=setup[2]
	s.albedo_color=Color(col)
	# Preserve the original grain and roughness but cool the cast slab
	# and lift the dark blue enamel under the lamps.
	if kind=="cast":s.albedo_color*=Color(1.08,1.52,2.16,1.)
	if kind=="blueplate":
		s.albedo_color*=Color(1.53,1.26,1.09,1.)
		s.metallic_specular=.19
		s.roughness_texture=null;s.roughness=.567
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.uv1_triplanar=true;s.uv1_world_triplanar=true
	s.uv1_scale=Vector3.ONE/setup[0]
	dyes[key]=s
	return s

func bar(host,p,sz,col,kind="",solid=""):
	var m=MeshInstance3D.new()
	m.mesh=paint
	m.material_override=mat(col,kind)
	host.add_child(m)
	m.position=p;m.scale=sz
	m.layers=1|Glass.HALL|Hit.SURFACE_LAYER
	if kind=="light" or sz.length()<.21:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solid:
		var body=z.collide(host,p,sz)
		body.set_meta("surface",solid)
	return m

func letters(host,s,p,h,col,turn:=.0):
	var lab=Label3D.new()
	Pixel.sign(lab,s,h)
	lab.modulate=Color(col)
	host.add_child(lab)
	lab.position=p;lab.rotation.y=turn
	return lab

func lamps(p,power,r,c,shadows=false):
	var light=OmniLight3D.new()
	root.add_child(light)
	light.position=p;light.omni_range=r;light.light_color=Color(c)
	light.omni_attenuation=.69
	light.light_energy=power;light.shadow_enabled=shadows
	light.light_size=.27;light.shadow_blur=1.3
	return light

func pendant(x,y,d,span):
	bar(root,Vector3(x,y,d),Vector3(span,.115,.33),"3a4345","steel")
	for offset in [-1.,1.]:
		bar(root,Vector3(x,y-.069,d+.079*offset),Vector3(span-.104,.04,.056),"fff7e1","light")
		bar(root,Vector3(x+(span*.5-.21)*offset,y+.237,d),Vector3(.021,.386,.021),"555961","zinc")

func build(g,mirror):
	z=g.zone
	root.name="NorthGallery"
	g.add_child(root);root.position=ORIGIN
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("24292d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b3c6d5")
	env.ambient_light_energy=.32
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.795
	env.ssao_enabled=true
	env.ssao_radius=.48;env.ssao_intensity=2.38
	env.ssao_light_affect=.66
	env.ssao_detail=1.
	g.cam.environment=env
	racks.build(g,self)
	shell()
	alcove()
	range_lanes()
	for visual in root.find_children("*","VisualInstance3D",true,false):visual.layers|=Glass.HALL
	mirror.build(g,root,MIRROR)

func shell():
	bar(root,Vector3(0,-.12,-12.8),Vector3(12.3,.24,43.2),"d8dce3","cast","stone")
	bar(root,Vector3(0,4.36,-12.8),Vector3(12.3,.24,43.2),"8d969b","whitewash","stone")
	for side in [-1.,1.]:
		bar(root,Vector3(6.04*side,2.12,-12.8),Vector3(.24,4.24,43.2),"b7b9b8","blockwork","stone")
		bar(root,Vector3(5.899*side,.582,-18.43),Vector3(.06,1.17,26.825),"c6d8de","blueplate")
		bar(root,Vector3(5.857*side,1.201,-18.43),Vector3(.032,.044,26.8),"bcaf91","oil")
		for x in [3.82,4.03,4.325]:
			var pipe=MeshInstance3D.new()
			var rod=CylinderMesh.new()
			rod.top_radius=.051 if x==4.325 else .034;rod.bottom_radius=rod.top_radius
			rod.height=40.45;rod.radial_segments=10;rod.rings=1
			pipe.mesh=rod;pipe.material_override=mat("763d31" if x==4.325 else "878377","zinc")
			root.add_child(pipe)
			pipe.position=Vector3(x*side,3.636,-11.65)
			pipe.rotation.x=PI/2.
		for col in 6:
			var x=side*(.58+float(col)*.907)
			bar(root,Vector3(x,4.076,-11.78),Vector3(.066,.29,40.8),"40494d","steel")
		bar(root,Vector3(4.36*side,.002,1.833),Vector3(.041,.004,12.97),"b6aca0","paper")
		for a in 17:
			bar(root,Vector3(side*(1.47+a*.222),.003,7.962),Vector3(.114,.005,.293),"93856d","oil").rotation.y=.52*side
	for i in 10:
		var d=8.03-i*4.163
		for s in [-1,1]:
			bar(root,Vector3(5.69*s,3.492 if i<4 else 2.113,d),Vector3(.24,1.366 if i<4 else 4.166,.22),"5c625e","steel")
		bar(root,Vector3(0,3.83,d),Vector3(11.954,.355,.105),"4c5251","steel")
		bar(root,Vector3(0,3.64,d),Vector3(11.954,.04,.275),"76736a","zinc")
		if i>3:continue
		for x in [-2.757,2.757]:
			pendant(x,3.194,d-1.33,2.687)
			lamps(Vector3(x,2.964,d-1.33),1.245,5.42,"fdefd9" if i%2==0 else "dfeeff",i==2)
	for s in [-1.,1.]:
		for i in 4:
			lamps(Vector3(s*4.861,2.27,6.47-3.234*i),.613,2.84,"ffefcf")

func alcove():
	bar(root,Vector3(0,2.12,8.675),Vector3(12.08,4.24,.23),"eeeae2","whitewash","stone")
	bar(root,Vector3(0,1.59,8.541),Vector3(6.577,3.18,.045),"485657","steel")
	bar(root,Vector3(0,1.52,8.494),Vector3(5.961,3.018,.078),"181e20","rubber")
	var sheet=z.collide(root,Vector3(0,1.52,8.472),Vector3(5.82,2.991,.058))
	sheet.set_meta("surface","glass")
	for x in [-1.,1.]:
		bar(root,Vector3(x*2.942,1.52,8.423),Vector3(.063,3.02,.077),"889198","zinc")
		bar(root,Vector3(x*3.119,1.61,8.413),Vector3(.186,2.742,.174),"292f31","steel")
		for h in [.985,2.201]:
			bar(root,Vector3(x*3.119,h,8.315),Vector3(.098,1.139,.044),"f4f4e9","light")
		lamps(Vector3(x*2.646,2.105,7.47),.664,4.28,"faf0da",true)
		bar(root,Vector3(x*4.436,1.097,8.505),Vector3(2.09,2.186,.11),"eef5fe","blueplate")
		letters(root,"N  /  07",Vector3(x*4.431,2.625,8.55),.385,"3b4646",PI)
		for h in [.103,.812,1.61]:
			bar(root,Vector3(x*4.43,h,8.434),Vector3(2.02,.046,.068),"697074","steel")
		for i in 8:
			bar(root,Vector3(x*(3.62+.227*i),1.021,8.418),Vector3(.033,.323,.059),"87918f","steel")
		var bench=Vector3(x*4.45,.447,8.143)
		bar(root,bench,Vector3(1.97,.081,.426),"eee0bf","laminate","wood")
		for a in [-.807,.807]:
			bar(root,bench+Vector3(a,-.23,0),Vector3(.106,.43,.351),"354242","steel","metal")
		z.fit("paper_stack",root,bench+Vector3(.665,.044,0),.073,.18)
		z.fit("mug",root,bench+Vector3(.314,.043,-.033),.103,-.43)
		z.fit("desk_phone",root,bench+Vector3(-.561,.044,.022),.197,PI+.196*x)
	for y in [.044,2.991]:
		bar(root,Vector3(0,y,8.386),Vector3(5.89,.066,.171),"8a8e8c","zinc")
	letters(root,"N O R T H     /     动 作 观 察",Vector3(0,3.327,8.529),.18,"333b41",PI)
	bar(root,Vector3(0,.004,6.155),Vector3(4.21,.004,3.878),"292b2c","rubber")
	for i in 9:
		bar(root,Vector3(0,.005,4.316+.46*i),Vector3(4.207,.001,.014),"373938","steel")
	for x in [-1.,1.]:
		bar(root,Vector3(x*.975,.009,6.48),Vector3(.048,.008,.758),"ded5c4","paper")
		bar(root,Vector3(x*.975,.009,6.862),Vector3(.379,.008,.042),"ded5c4","paper")

func range_lanes():
	bar(root,Vector3(0,2.116,-33.91),Vector3(12.045,4.256,.58),"36393a","rubber","stone")
	for i in 17:
		bar(root,Vector3(0,.185*i+.12,-33.398),Vector3(11.89,.069,.338),"4f5559","steel").rotation.x=.662
	for i in 4:
		var x=(i-1.5)*LANE
		bar(root,Vector3(x,1.27,LINE),Vector3(.134,2.54,2.377),"384645","steel","metal")
		bar(root,Vector3(x,1.097,LINE),Vector3(.166,2.016,2.297),"53524b","perforated")
		bar(root,Vector3(x,1.225,LINE+1.202),Vector3(.141,2.449,.081),"939e9f","zinc")
		bar(root,Vector3(x,1.943,LINE+1.261),Vector3(.097,.497,.043),"71302b","oil")
		bar(root,Vector3(x,0.003,-18.),Vector3(.037,.006,25.62),"b8afa1","paper")
	bar(root,Vector3(0,.003,LINE+1.34),Vector3(10.817,.006,.114),"cbbc95","oil")
	bar(root,Vector3(0,2.802,LINE+1.08),Vector3(10.792,.521,.24),"222a2d","steel")
	for n in 3:
		var x=(n-1)*LANE
		bar(root,Vector3(x,2.801,LINE+1.233),Vector3(3.47,.427,.076),"dbe8ed","blueplate")
		letters(root,"%02d       /       %02d m"%[n+1,LENGTHS[n]],Vector3(x,2.79,LINE+1.278),.231,"f2eede")
		bar(root,Vector3(x-1.332,.885,LINE-.325),Vector3(.826,.079,1.03),"ebd5bb","laminate","wood")
		bar(root,Vector3(x-1.332,.414,LINE-.325),Vector3(.721,.835,.808),"3d494c","steel","metal")
		var desk=Vector3(x-1.3,.929,LINE-.32)
		z.fit("paper_stack",root,desk,.063,.36)
		z.fit("Box",root,desk+Vector3(.04,0,-.324),.188,.078)
		bar(root,Vector3(x,.01,LINE+.11),Vector3(1.745,.017,2.003),"252729","rubber")
		bar(root,Vector3(x,.019,LINE-.165),Vector3(1.61,.003,.023),"bcbbb2","oil")
		for s in [-1.,1.]:
			bar(root,Vector3(x+.541*s,3.104,-17.935),Vector3(.047,.082,26.37),"717672","zinc")
		var p=Vector3(x,1.443,LINE-LENGTHS[n])
		anchors.append(root.to_global(p+Vector3(.0,.0,.038)))
		paper(n,p)
		pendant(x,2.942,p.z+.678,2.088)
		lamps(p+Vector3(.274,1.126,1.59),1.445,4.11,"f9eed9",true)
		for k in [1,2,3]:
			bar(root,Vector3(x+.15,3.419,-5.844-7.751*k),Vector3(.061,.595,.049),"515658","steel")
	for i in 5:
		var d=LINE-2.986-i*5.421
		bar(root,Vector3(0,3.061,d),Vector3(11.76,.844,.101),"434348","perforated").rotation.x=-.39
		bar(root,Vector3(0,2.644,d+.204),Vector3(11.856,.061,.145),"686964","steel")
		lamps(Vector3(0,2.477,d),.85,6.421,"adc8db")
		for x in [-4.885,4.885]:
			bar(root,Vector3(x,2.711,d+.156),Vector3(1.589,.071,.051),"b9d3de","light")

func paper(n,p):
	var card=bar(root,p,Vector3(.942,1.262,.075),"bbbbac","paper")
	if not printed:
		printed=ShaderMaterial.new()
		var shader=Shader.new()
		shader.code="""shader_type spatial;
		uniform sampler2D stock : source_color, repeat_enable, filter_linear_mipmap;
		void vertex() { UV=VERTEX.xy+vec2(.5); }
		void fragment() {
			vec2 pos=(UV-.5)*vec2(.942,1.262);
			float r=length(pos);
			float aa=max(fwidth(r),.0004);
			vec3 paper=vec3(.84,.809,.716);
			vec3 pigment=vec3(.018,.022,.022);
			float disk=1.-smoothstep(.2025-aa,.2025+aa,r);
			vec3 c=mix(paper,pigment,disk);
			float band=abs(fract(r/.0405+.5)-.5)*.0405;
			float tick=1.-smoothstep(.0009,.0019+aa*.59,band);
			c=mix(c,mix(pigment,paper,disk),tick*step(r,.408)*(.45+.35*step(aa,.006)));
			c=mix(c,vec3(.414,.045,.021),1.-smoothstep(.038-aa,.038+aa,r));
			float border=max(abs(pos.x)-.442,abs(pos.y)-.592);
			if (abs(border)<.0022 || (abs(pos.x)<.004 && abs(pos.y)>.512)) c=pigment;
			ALBEDO=c*(.415+.14*texture(stock,UV).rgb);
			SPECULAR=.045;
			ROUGHNESS=.96;
		}"""
		printed.shader=shader
		printed.set_shader_parameter("stock",z.materials.image("paper"))
	card.material_override=printed
	var body=z.collide(root,p,card.scale)
	body.set_meta("surface","wood")
	body.set_meta("impact_depth",.039)
	body.set_meta("paper_lane",record.bind(n))
	boards.append(body)
	for s in [-1.,1.]:
		bar(root,p+Vector3(s*.365,1.076,-.022),Vector3(.036,.967,.047),"55584e","steel")
		bar(root,p+Vector3(s*.365,.603,.039),Vector3(.078,.086,.026),"2f3434","steel")
	bar(root,p+Vector3(0,1.579,0),Vector3(1.206,.104,.156),"566366","steel")
	letters(root,"N  /  0%d   "%(n+1),p+Vector3(.22,-.539,.039),.054,"343536")

func record(p,lane):
	if p.z<anchors[lane].z-.004:return
	var v=p-anchors[lane]
	tallies[lane].append(Vector2(v.x,-v.y))
	if tallies[lane].size()>64:tallies[lane].pop_front()
	last_hit=lane
	last_at=Time.get_ticks_msec()

func clear():
	for hits in tallies:hits.clear()
	last_hit=-1
