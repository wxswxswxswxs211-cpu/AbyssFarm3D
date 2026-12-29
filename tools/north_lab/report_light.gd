extends Node3D
# Camera and shoulder views share the socket on the animated gun. The
# hot plume follows its moving tip. Smoke and sparks stay in world space.
const Book=preload("res://arsenal_book.gd")
const Line=preload("res://fireline.gd")
var fire=ImmediateMesh.new()
var mist=ImmediateMesh.new()
var glare=ShaderMaterial.new()
var dust=StandardMaterial3D.new()
var profile={}
var age=0.
var salt=0
var bits=[]
var smoke=[]
var origin=Vector3.ZERO
var axis=Vector3.FORWARD
var side=Vector3.RIGHT
var data
var socket
var socket_at=Vector3.ZERO
var extension=0.
var ahead=0.
var follow=false
var started=false
var generated=0
var orientation=0.
var rng=RandomNumberGenerator.new()

func attach(f):
	data=f
	name="ShotLight"
	f.g.add_child(self)
	rng.seed=824117
	glare.shader=preload("res://propellant.gdshader")
	dust.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.cull_mode=BaseMaterial3D.CULL_DISABLED
	dust.vertex_color_use_as_albedo=true
	dust.disable_fog=true
	for material in [glare,dust]:
		var node=MeshInstance3D.new()
		node.mesh=fire if material==glare else mist
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	set_process(false)
	hide()

func clear():
	if started:
		fire.clear_surfaces();mist.clear_surfaces()
		bits.clear();smoke.clear()
	started=false
	follow=false
	socket=null
	set_process(false)
	hide()

func bind(f):
	var g=f.g
	var first=g.first or f.ads
	var id=f.weapon_id
	var prop=g.pov_prop if first else g.hand_prop
	if first and id=="sling1":prop=f.views[0]
	follow=false
	socket=null
	ahead=f.clearance.REACH[f.equipped]
	if id in Book.GUNS:ahead=Book.reach(id)
	elif id in Line.REACH:ahead=Line.REACH[id]
	if not is_instance_valid(prop):return
	if id in Book.GUNS or id in Line.RIG or id=="sling1":
		socket=prop.find_child("Main",true,false)
		if id in Book.GUNS:socket_at=Book.muzzle(id)
		elif id in Line.RIG:socket_at=Line.SOCKET[id]
		else:socket_at=Vector3(-5.6797,62.6047,-146.4067)
	elif f.equipped==2:
		socket=prop.find_child("Slide",true,false)
		socket_at=Vector3(.0,.209,-.055)
	else:
		socket=prop
		var b=g.zone.bounds(prop)
		socket_at=Vector3(.0,b.end.y,-.043)
	follow=is_instance_valid(socket)

func locate(f):
	var g=f.g
	axis=-g.cam.global_basis.z
	side=g.cam.global_basis.x
	origin=g.street.leaning_eye()+axis*ahead+side*(.106 if not f.ads else 0.)-g.cam.global_basis.y*.139
	if follow and is_instance_valid(socket) and socket.is_inside_tree():
		var p=socket.global_transform*socket_at
		var candidate=socket.global_basis.y.normalized()
		# A character or camera can change between input and the next pose.
		if p.distance_squared_to(g.street.leaning_eye())<3.9 and candidate.dot(axis)>.46:
			origin=p
			axis=candidate
			side=socket.global_basis.x.normalized()
	origin+=axis*extension
	f.flash.global_position=origin

func light(f,answer):
	clear()
	profile=answer
	f.pulse=profile.duration
	if f.pulse<=0.:
		f.flash.hide()
		return
	bind(f)
	extension=.008
	var add=f.quiet.mounts.get(f.weapon_id,"")
	if add:extension+=f.quiet.PARTS[add][1]
	locate(f)
	f.flash.light_energy=profile.glow*.55
	f.flash.omni_range=clampf(1.45+sqrt(profile.glow)*1.39,1.55,5.55)
	f.flash.light_color=Color("ff5224") if profile.family=="signal" else Color("ffbc75")
	f.flash.show()
	age=0.
	salt+=1
	orientation=rng.randf_range(-.6,.6)
	glare.set_shader_parameter("cycle",rng.randf_range(.0,95.))
	glare.set_shader_parameter("spacing",3.3/maxf(profile.radius,.018))
	var sparks=clampi(roundi(profile.glow*2.3),0,14)
	if not profile.quiet:
		for i in sparks:
			var ray=side.rotated(axis,rng.randf_range(-PI,PI))
			bits.append([ray*rng.randf_range(.34,1.7)+axis*rng.randf_range(.67,3.45),rng.randf_range(.045,.126)])
	var n=3 if profile.quiet else 5+sparks/2
	for i in n:
		smoke.append([side.rotated(axis,rng.randf_range(-PI,PI))*rng.randf_range(.03,.32)+axis*rng.randf_range(.23,.96)+Vector3.UP*.34,rng.randf_range(.6,1.4)])
	position=origin
	started=true
	show()
	refresh(f)
	set_process(true)

func _process(_dt):
	if started:refresh(data)

func advance(f,dt):
	if not started:return
	age+=dt
	f.pulse=maxf(0.,profile.duration-age)
	f.flash.visible=f.pulse>0.
	f.flash.light_energy=profile.glow*.55*pow(f.pulse/profile.duration,1.91)
	if age>.397 or f.g.portrait or f.g.lock or f.g.play.atlas:
		f.flash.hide();f.pulse=0.;clear()

func point(mesh,p,c):
	mesh.surface_set_color(c);mesh.surface_add_vertex(p)

func tri(mesh,a,b,c,ca,cb,cc):
	point(mesh,a,ca);point(mesh,b,cb);point(mesh,c,cc)

func streak(start,end,v,core,edge):
	tri(fire,start+v,start,end,edge,core,edge)
	tri(fire,start,start-v,end,core,edge,edge)

func render_plume(f,offset):
	var t=f.pulse/profile.duration
	var shaped=pow(t,.59)
	glare.set_shader_parameter("release",1.-t)
	var radius=profile.radius*shaped
	var length=profile.depth*shaped
	var port=profile.family=="heavy_scope"
	var n=9 if port else 7 if profile.family in ["heavy","long","buck","slug"] else 5
	var front=offset+axis*length*.23
	var eye=f.g.cam.global_position-global_position
	var edge=Color(1.,.15,.018,.0)
	var core=Color(1.,.846,.436,t*.65)
	var deep=Color(1.,.4,.077,t*.395)
	var line=axis.cross(eye-offset).normalized()
	if line.length_squared()<.1:line=side
	for j in n:
		var dir=side.rotated(axis,orientation+TAU*j/n+.21*cos(salt+j*3.6))
		if port and j<2:dir=side*(1 if j==0 else -1)
		var tip=front+dir*radius*(.73+.29*cos(j*11.+salt))
		if port and j<2:tip+=dir*length*.48-axis*length*.25
		else:tip+=axis*length*(.22+.44*sin(float(j+salt)*6.71))
		var lateral=dir.cross(eye-front).normalized()
		var root=front.lerp(offset,.45+.24*sin(salt-j*4.6))
		var mid=tip.lerp(root,.5)
		streak(root,tip,lateral*radius*.27,core,edge)
		streak(mid,tip+axis*length*.16,lateral*radius*.187,deep,edge)
		streak(front,tip,lateral*radius*.47,deep,edge)
		streak(offset,front+dir*radius*.54,lateral*radius*.19,core,edge)
		tri(fire,offset,front+dir*radius*.42,front+axis*length*.67,core,edge,edge)
	# Concentrated light in the bore and a taper along the barrel axis.
	streak(offset,offset+axis*length,line*radius*.37,core,edge)
	var x=f.g.cam.global_basis.x
	var y=f.g.cam.global_basis.y
	for j in 12:
		var a=TAU*j/12.
		var b=TAU*(j+1)/12.
		tri(fire,front,front+(x*cos(a)+y*sin(a))*radius*.92,front+(x*cos(b)+y*sin(b))*radius*.92,core,edge,edge)

func refresh(f):
	fire.clear_surfaces();mist.clear_surfaces()
	if not started:return
	if f.pulse>0.:locate(f)
	var scope=f.ads and f.scope()
	var cam=f.g.cam.global_basis
	var right=cam.x
	var up=cam.y
	var offset=origin-global_position
	var bright=f.pulse>0. and not scope
	for v in bits:
		if age<v[1] and not scope:bright=true
	if bright:
		fire.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glare)
		if f.pulse>0.:render_plume(f,offset)
		for bit in bits:
			if age>=bit[1]:continue
			var intensity=1.-age/bit[1]
			var a=age+.008
			var p=bit[0]*a+Vector3.DOWN*3.*a*a
			streak(p,p-bit[0]*.016,cam.z.cross(bit[0]).normalized()*.0017,Color(1.,.77,.32,intensity),Color(1.,.26,.085,0.))
		fire.surface_end()
	if scope:return
	mist.surface_begin(Mesh.PRIMITIVE_TRIANGLES,dust)
	var scale_factor=clampf(profile.radius*11.,.23,1.13)
	for v in smoke:
		var t=clampf(age/.397,.0,1.)
		var c=v[0]*(1.-exp(-t*2.2))*.353+Vector3.UP*t*t*.028
		var rad=(.012+.124*t)*v[1]*scale_factor
		var center=Color(.54,.54,.53,.19*scale_factor*(1.-t)*(1.-t))
		var rim=Color(.51,.52,.52,.0)
		for j in 8:
			var a=j*TAU/8.+v[1]
			var b=(j+1)*TAU/8.+v[1]
			tri(mist,c,c+(right*cos(a)+up*sin(a))*rad,c+(right*cos(b)+up*sin(b))*rad,center,rim,rim)
	mist.surface_end()
	generated+=1
