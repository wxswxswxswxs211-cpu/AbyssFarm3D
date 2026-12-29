extends RefCounted
# Only animate a pair of mesh buffers around the closest source of food.
# Bins may leave the tree during district streaming. Store a value, no node.
const U=Vector3.UP
var flies:MultiMeshInstance3D
var scuttle:MultiMeshInstance3D
var top=Vector3.ZERO
var ground=Vector3.ZERO
var active=false
var check=0.
var scatter=0.
var buzz=0.
var width=.33
var first_fly=Vector3.ZERO

func cluster(book,kind,total,parent):
	var n=MultiMeshInstance3D.new()
	n.name=kind
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var specimen=book.model(kind)
	m.mesh=specimen.get_node("Hull").mesh
	specimen.free()
	m.instance_count=total
	m.custom_aabb=AABB(Vector3(-1.8,-.25,-1.8),Vector3(3.6,2.15,3.6))
	n.multimesh=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.hide()
	return n

func setup(book,parent):
	flies=cluster(book,"fly",14,parent)
	scuttle=cluster(book,"beetle",7,parent)

func search(g):
	var nearest=15.*15.
	active=false
	for bin in g.get_tree().get_nodes_in_group("bin_litter"):
		if not bin.is_visible_in_tree():continue
		var v=bin.global_position
		var d=v.distance_squared_to(g.pawn.position)
		if d>=nearest:continue
		nearest=d
		var height=bin.get_meta("bin_height")
		top=v+U*height
		width=clampf(height*.36,.29,.45)
		ground=v+U*.008
		active=true
	if active:
		flies.global_position=top
		scuttle.global_position=ground

func update(g,dt,calls):
	var s=g.zone.shift
	var p:Vector3=g.pawn.position
	check-=dt
	if check<=0.:
		check=.47
		search(g)
	# Cold keeps the insects down. Cockroaches still shelter indoors.
	var warm=active and (s.air>5. or s.interior>.7 and s.air>0.)
	var close=warm and p.distance_squared_to(ground)<128.
	flies.visible=close and (not g.kit.raining or s.interior>.58) and s.air>9.
	scuttle.visible=close
	if not close:return
	var t=calls.age
	if flies.visible:
		if p.distance_to(top)<2.2 and t>buzz and calls.call_at("flies",top,-22.,.64):
			buzz=t+calls.rng.randf_range(7.,12.)
		for i in flies.multimesh.instance_count:
			var a=i*1.12+t*(4.23+sin(i*11.9)*1.35)
			var r=.16+.11*sin(i*17.+t*3.7)
			var v=Vector3(cos(a)*r,.19+.15*sin(a*1.51+i)+.051*sin(21.*t+i),sin(a)*r+.08*sin(t*9.+i))
			if i==0:first_fly=v
			flies.multimesh.set_instance_transform(i,Transform3D(Basis(U,PI-a),v))
	scatter=move_toward(scatter,1. if p.distance_to(ground)<1.15 else 0.,dt*3.3)
	for i in scuttle.multimesh.instance_count:
		var a=i*2.4+.37*sin(i+1.62*t)
		var pause=smoothstep(.2,.84,sin(t*1.4+i*2.17))
		var r=width+.083+i*.022+.087*pause+scatter*(.57+i*.044)
		var offset=Vector3(sin(a)*r,.0,cos(a)*r)
		var yaw=a+PI+1.27*(1.-scatter)*signf(cos(i+1.62*t))
		scuttle.multimesh.set_instance_transform(i,Transform3D(Basis(U,yaw),offset))
