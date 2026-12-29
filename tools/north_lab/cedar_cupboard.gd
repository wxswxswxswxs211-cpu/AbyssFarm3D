extends RefCounted
# Two single-depth cupboards. Each door exposes only its own compartment.
const Props=preload("res://coast_props.gd")
const FULL=1.52
const CONTENTS=["cloth_cedar1","ruck_cedar","can_cedar","opener_cedar"]
const LABELS=["衣柜左门","衣柜右门","食品柜左门","食品柜右门"]
const Z=-11.
const SHELF=1.05
var leaves=[]
var opened=[false,false,false,false]
var angles=[0.,0.,0.,0.]

static func stock(i):
	return Vector3((-5. if i<2 else 5.)+(-.439 if i%2==0 else .439),SHELF+.006,Z+.075)

func build(g,unit):
	var z=g.zone
	var p=Props.new()
	unit.add_child(p);p.setup(z)
	var board=z.surf("987047","wood")
	var green=z.surf("5b7c72","wood")
	var ivory=z.surf("d6c69a","wood")
	var umber=z.surf("553828","wood")
	var metal=z.surf("49423b","steel")
	var bolt=z.surf("c8ac73","steel")
	for x in [-5.,5.]:
		var oak=x<0.
		var trim=umber if oak else green
		var panel=board if oak else ivory
		p.box(Vector3(x,1.089,Z-.314),Vector3(1.82,2.102,.067),trim,"wood")
		for edge in [-.903,0.,.903]:
			p.box(Vector3(x+edge,1.09,Z),Vector3(.065,2.112,.628),trim,"wood")
		for top in [.168,.62,SHELF,1.62,2.138]:
			p.box(Vector3(x,top-.031,Z),Vector3(1.867,.062,.645),panel,"wood")
		p.box(Vector3(x,.082,Z),Vector3(1.741,.119,.534),trim,"wood")
		p.box(Vector3(x,2.135,Z),Vector3(1.914,.065,.696),trim)
		for side in [-1.,1.]:
			var hinge=StaticBody3D.new()
			hinge.name="Door"+str(leaves.size())
			hinge.set_meta("surface","wood")
			hinge.position=Vector3(x+.894*side,1.119,Z+.359)
			p.add_child(hinge);leaves.append(hinge)
			var c=CollisionShape3D.new()
			c.shape=BoxShape3D.new();c.shape.size=Vector3(.879,1.871,.062)
			c.position.x=-.442*side;hinge.add_child(c)
			var face=Props.new()
			hinge.add_child(face);face.setup(z)
			face.box(c.position,c.shape.size,trim)
			for h in [-.482,.482]:
				face.box(c.position+Vector3(0,h,.038),Vector3(.758,.809,.024),panel)
				if oak:face.box(c.position+Vector3(0,h,.052),Vector3(.64,.707,.021),board)
			for y in [-.701,.701]:
				face.box(Vector3(0,y,.035),Vector3(.044,.129,.051),metal)
			face.box(Vector3(-.772*side,.023,.082),Vector3(.048,.248,.061),bolt)
			for y in [-.072,.118]:face.box(Vector3(-.772*side,y,.061),Vector3(.092,.064,.047),metal)
			face.finish();face.set_process(false)
	p.finish();p.set_process(false)
	pose()

func pose():
	for i in leaves.size():
		leaves[i].rotation.y=angles[i]*(-1. if i%2==0 else 1.)
		leaves[i].force_update_transform()

func target(g):
	if leaves.is_empty():return ""
	var ray=g.cast(g.eye(),g.eye()-g.cam.global_basis.z*2.36)
	if not ray:return ""
	var index=leaves.find(ray.collider)
	return "flat06:"+str(index) if index>=0 else ""

func tick(g,dt):
	var moved=false
	var threshold=false
	for i in leaves.size():
		var end=move_toward(angles[i],FULL if opened[i] else 0.,3.24*dt)
		if is_equal_approx(angles[i],end):continue
		var old=angles[i]
		var hinge=leaves[i]
		var point=g.pawn.position-hinge.global_position
		while absf(angles[i]-end)>.0001:
			var trial=move_toward(angles[i],end,.045)
			var edge=Vector2((1. if i%2==0 else -1.)*cos(trial),sin(trial))*.884
			var closest=Geometry2D.get_closest_point_to_segment(Vector2(point.x,point.z),Vector2.ZERO,edge)
			if closest.distance_to(Vector2(point.x,point.z))<.37 or g.street.occupied(hinge,edge):
				g.notify("柜门被挡住了，留出一步",.35);break
			angles[i]=trial
		if (old>=1.)!=(angles[i]>=1.):threshold=true
		moved=true
	if moved:pose()
	if threshold:refresh(g)

func hidden(g,id):
	var j=CONTENTS.find(id)
	return j>=0 and angles[j]<1. and g.drops[id].position.distance_squared_to(g.WORLD[id][2])<.0001

func refresh(g):
	for id in CONTENTS:
		g.drops[id].visible=g.slots[id]=="world" and not hidden(g,id)

func valid(row):
	if not row is Array or row.size()!=2:return false
	for col in row:
		if not col is Array or col.size()!=CONTENTS.size():return false
	for i in CONTENTS.size():
		var a=row[1][i]
		if not row[0][i] is bool or typeof(a) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a) or a<0. or a>FULL+.0001:return false
	return true

func restore(g,row):
	for i in CONTENTS.size():
		opened[i]=row[0][i] if row else false
		angles[i]=row[1][i] if row else 0.
	pose()
	refresh(g)
