extends "res://field_mesh.gd"
# Pendant drapery, dripstone and a shallow travertine basin. The long
# gallery is left open along its centre for a survivor in either stance.
const H=preload("res://hollow_plan.gd")
const STONE=["887c69","968877","837863","947e6b","736f68","948977"]
var rng=RandomNumberGenerator.new()
var zone
var clusters=0
var falls=0
var pool:MeshInstance3D
var bead:MeshInstance3D
var contact=Vector3.ZERO
var source=Vector3.ZERO
var time=4.
var interval=3.
var light:OmniLight3D

func at(d,x=.0,height=.0):
	return Vector3(H.centre(1,d)+x,H.floor_at(1,d)+height,-d)

func calcite(p,tip,width,tone):
	var h=tip.distance_to(p)*1000.
	var axis=Quaternion(Y,p.direction_to(tip))
	stamp=Transform3D(Basis(axis),p*1000.)
	var r=width*1000.
	var lean=.224*r
	lathe([[.0,r,r*.93],[.16*h,r*.66,r*.69,-lean,.0],[.31*h,.53*r,.47*r,-lean*.75],
		[.61*h,.339*r,.292*r,.0,lean],[.894*h,.134*r,.14*r,lean*.124,.0],[h,2.,3.]],7,tone,SAWN,-1,.28,1,p.x)
	stamp=ID

func ceiling(d,x):
	var h=H.height(1,d)
	return at(d,x,h*sqrt(maxf(.05,1.-pow(x/H.wide(1,d),2.))))

func flock(d,x):
	var tall=H.height(1,d)
	var large=absf(x)>1.96
	for i in rng.randi_range(4,9):
		var shift=rng.randf_range(-.59,.59)
		var delta=d+rng.randf_range(-.595,.595)
		var length_=rng.randf_range(.18,.655 if large else .38)
		var high=ceiling(delta,x+shift)
		var tip=high-Y*(tall*length_)+X*.18*sin(i)
		tip.y=maxf(tip.y,at(delta).y+2.71 if not large else at(delta).y+1.33)
		calcite(high+Y*1.69,tip,rng.randf_range(.186,.656),STONE[rng.randi_range(0,5)])
	clusters+=1

func banks():
	for j in 17:
		var d=6.91+j*3.33
		var sign_=-1. if j%2==0 else 1.
		var side=H.wide(1,d)*.71*sign_
		if d>27. and d<39.:side=-absf(side)
		flock(d,side)
		if j%4==0:flock(d+1.5,sign_*.219)
		if absf(side)<2.21:continue
		var length_=rng.randf_range(.69,2.58)
		var r=rng.randf_range(.37,.65)
		for n in 6:
			var v=at(d+rng.randf_range(-.481,.491),side+rng.randf_range(-.347,.347),-.536)
			var tip=v+Y*(length_*(1. if n==0 else rng.randf_range(.24,.74))+.521)+X*rng.randf_range(-.151,.16)
			calcite(v,tip,r*(1. if n==0 else rng.randf_range(.29,.62)),STONE[rng.randi_range(0,5)])
		var post=zone.collide(node,at(d,side,length_*.5),Vector3(r*1.28,length_,r*1.28))
		post.set_meta("surface","stone");post.force_update_transform()
	for j in 29:
		var d=rng.randf_range(6.,65.)
		var width=H.wide(1,d)
		var sign_=-1. if j%2==0 else 1.
		var x=width*.84*sign_
		if absf(x)<2.52 or (x>0. and absf(d-33.)<4.):continue
		var p=at(d,x,-1.3)
		var high=ceiling(d,x)+Y*2.
		var mid=p.lerp(high,.56)
		calcite(p,mid+Y*2.51,.9,STONE[j%6])
		calcite(high,mid-Y*2.51,1.14,STONE[(j+1)%6])

func bowl():
	var parts=SurfaceTool.new()
	parts.begin(Mesh.PRIMITIVE_TRIANGLES)
	contact=at(33.,2.36,.242)
	source=contact+Y*2.748
	calcite(ceiling(33.,2.36)+Y*1.86,source,.915,"a59a7a")
	var bank=[]
	var span=39
	for j in span:
		var a=TAU*j/span
		var h=.96+.071*sin(4.*a+.11)+.093*cos(2.*a+1.51)+.032*sin(9.*a)
		bank.append(Vector3(1.22*cos(a),0.,1.58*sin(a))*h)
	for j in span:
		var first=bank[j]
		var next=bank[(j+1)%span]
		parts.set_normal(Y)
		parts.set_uv(Vector2.ZERO)
		parts.add_vertex(O)
		parts.set_uv(Vector2.ONE)
		parts.add_vertex(first)
		parts.add_vertex(next)
		var top=contact+Y*(.069+.049*sin(.66*j))
		var p=contact+first
		var q=contact+next
		var l=top+first
		var r=contact+Y*(.069+.049*sin(.66*((j+1)%span)))+next
		quad((p-Y*.014)*1000.,(q-Y*.014)*1000.,r*1000.,l*1000.,-first,"b2936d",SAWN)
		quad(l*1000.,r*1000.,(r+next*.151)*1000.,(l+first*.151)*1000.,Y,"b2a286",SAWN)
		quad((l+first*.151)*1000.,(r+next*.151)*1000.,(q+next*.303-Y*.436)*1000.,(p+first*.303-Y*.436)*1000.,first,"756a54",SAWN)
		var rise=at(-l.z,l.x-H.centre(1,-l.z)).y
		var dot=(l+r)*.5+first*.146
		dot.y=(l.y+rise)*.5
		var body=zone.collide(node,dot,Vector3(.292,maxf(.09,l.y-rise),.264))
		body.set_meta("surface","stone");body.force_update_transform()
	pool=MeshInstance3D.new()
	node.add_child(pool)
	pool.name="DripPool"
	pool.position=contact
	parts.index();pool.mesh=parts.commit()
	var m=ShaderMaterial.new()
	m.shader=preload("res://limestone.gdshader")
	pool.material_override=m
	bead=MeshInstance3D.new()
	node.add_child(bead)
	bead.name="Dew"
	bead.mesh=SphereMesh.new()
	bead.mesh.radial_segments=6;bead.mesh.rings=3
	bead.scale=Vector3(.034,.031,.034)
	var glint=StandardMaterial3D.new()
	glint.albedo_color=Color("b7cfd4")
	glint.roughness=.117
	bead.material_override=glint
	bead.hide()

func shine(p,shade,lum,r):
	var a=OmniLight3D.new()
	a.position=p
	a.light_color=Color(shade);a.light_energy=lum
	a.omni_range=r;a.light_specular=.168
	a.distance_fade_enabled=true;a.distance_fade_begin=34.;a.distance_fade_length=14.
	node.add_child(a)
	return a

func setup(g,parent):
	node=parent;zone=g.zone
	rng.seed=5215
	prepare(zone)
	cloth.roughness=.468
	cloth.metallic_specular=.58
	begin()
	banks()
	bowl()
	close_piece("Pillars")
	var mineral=ShaderMaterial.new()
	mineral.shader=preload("res://dripstone.gdshader")
	mineral.set_shader_parameter("stone",zone.woods.paints.gneiss.get_shader_parameter("summer_tex"))
	node.get_node("Pillars").material_override=mineral
	light=shine(contact+Y*1.2-X*.421,"90c8da",2.87,10.64)
	shine(at(16.,-.7,3.8),"bed4df",1.32,11.)
	shine(at(51.,.8,3.8),"aabecf",1.37,12.8)

func tick(g,dt,voices):
	time+=dt
	interval-=dt
	if interval<=.0:
		interval=rng.randf_range(3.4,8.9)
		time=-sqrt(2.*source.distance_to(contact)/9.81)
		bead.position=source
		bead.show()
	if time<.0:
		var t=absf(time+sqrt(2.*source.distance_to(contact)/9.81))
		bead.position=source-Y*(4.905*t*t)
	elif bead.visible:
		bead.hide()
		falls+=1
		voices.call_at("minedrop",node.global_position+contact,-13.2,5.7,true)
	if time>=.0 and time<3.1:pool.material_override.set_shader_parameter("elapsed",time)
	light.light_energy=(1.11+g.zone.shift.daylight*1.04)*(1.+.046*sin(time*2.12))
