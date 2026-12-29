extends RefCounted
# Each puff separates from the lips. Shares one quad and material. The
# visible volume expands in the air and retains some of the runner's speed.
const COUNT=14
var mount:Node3D
var parts=[]
var cursor=0
var interval=0.
var rng=RandomNumberGenerator.new()
var past_eye=false
var head_rest:Transform3D
var total=0
var living=0

func setup(host):
	mount=Node3D.new()
	mount.name="Condensation"
	host.add_child(mount)

func bind(rig):
	head_rest=rig.get_bone_global_rest(rig.find_bone("head")).affine_inverse()
	clear()

func prepare():
	if parts:return
	var quad=QuadMesh.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://breath_mist.gdshader")
	quad.material=mat
	for i in COUNT:
		var node=MeshInstance3D.new()
		node.mesh=quad
		node.name="Wisp%d"%i
		node.hide()
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(node)
		parts.append({"node":node,"age":2.,"life":1.})

func clear():
	for p in parts:
		p.node.hide()
		p.age=2.
	living=0
	interval=0.

func lips(g):
	var face=g.looks.head.global_transform*head_rest
	var i=int(g.female)+2*g.identity.portrait_key()
	return face*Vector3(0.,1.578,[.040,.041,.039,.035][i])

# A visor deflects the exhale under its rim. An open steel helmet
# leaves the mouth clear, even though the brim still covers the brow.
func shield(g):
	var shell=g.outfitter.stock.get(g.outfitter.helmet(g),"")
	return shell=="ng_cross" or (shell=="ng_riot" and g.outfitter.lift<.66)

func emit(g,eye,strength,urgent):
	prepare()
	var p=parts[cursor]
	cursor=(cursor+1)%COUNT
	total+=1
	var face=g.looks.head.global_transform*head_rest
	var direction=(-g.cam.global_basis.z if eye else face.basis.z).normalized()
	var offset=g.cam.global_basis.x*rng.randf_range(-.023,.023)
	var pos=lips(g)+direction*.012 if not eye else g.cam.global_transform*Vector3(.0,-.089,-.063)
	var closed=shield(g)
	if closed:
		pos+=direction*(.039 if eye else .074)-Vector3.UP*(.016 if eye else .056)
	elif g.mask.visible:pos+=direction*.038
	p.pos=pos
	p.age=0.
	p.seed=rng.randf()
	p.life=rng.randf_range(.76,1.27)*(.74 if eye else 1.)*(1. if urgent else 1.08)
	var speed=(.84 if urgent else .52)*rng.randf_range(.79,1.12)
	p.vel=direction*speed+offset*3.6+Vector3.UP*(-.13 if closed else -.095 if eye else -.043)
	p.carry=g.pawn.velocity.limit_length(4.4)
	p.alpha=strength*(.118 if eye else .17)*(.5 if g.mask.visible else .69 if closed else 1.)
	p.radius=(.186 if eye else .263)*rng.randf_range(.84,1.25)

func tick(g,dt,cycle,air,cough):
	var eye=g.first and not g.portrait
	var enclosed=g.motor.sheltered_cabin()
	if past_eye!=eye:clear()
	past_eye=eye
	var depth=g.Sea.submerged(g)
	if enclosed or (depth>0. and g.Sea.line(g)>=lips(g).y-.02):
		if living or interval>0.:clear()
		return
	var intensity=(1.-smoothstep(-12.,6.,air))
	var stream=smoothstep(.46,.537,cycle)*(1.-smoothstep(.54,.667,cycle))
	var breath=maxf(stream,cough)
	interval-=dt
	if interval<=0. and breath*intensity>.011:
		emit(g,eye,intensity*breath,cough>.1)
		interval=rng.randf_range(.069,.113)
	# Air warmed at a stove dissipates suspended vapour as well as
	# stopping the next emission. Keep the same world velocity.
	var evaporation=1.+.7*smoothstep(1.,14.,air)
	living=0
	for p in parts:
		if p.age>=p.life:continue
		p.age=minf(p.age+dt*evaporation,p.life)
		if p.age>=p.life:
			p.node.hide()
			continue
		var t=p.age/p.life
		var trail=1.-smoothstep(.034,.43 if eye else .19,p.age)
		p.pos+=dt*(p.vel*(1.-t*.78)+Vector3.UP*(.172*t)+p.carry*trail)
		var opacity=p.alpha*smoothstep(.0,.12,t)*(1.-smoothstep(.16,.994,t))
		var dist=g.cam.global_position.distance_to(p.pos)
		opacity*=smoothstep(.061,.147,dist)
		if g.guns.ads:opacity*=.35
		var size=.027+p.radius*(1.41*t-.41*t*t)
		var orientation=g.cam.global_basis*Basis(Vector3.BACK,(p.seed-.5)*3.7+t*.57)
		p.node.global_transform=Transform3D(orientation.scaled_local(Vector3(size*1.21,size,1.)),p.pos)
		p.node.set_instance_shader_parameter("flow",Vector4(t,p.seed,opacity,.207 if g.zone.night else .83))
		p.node.visible=opacity>.002
		if p.node.visible:living+=1
