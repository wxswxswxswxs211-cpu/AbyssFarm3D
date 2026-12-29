extends RefCounted
# Four cupboard doors and a washer hatch, relative to the flat. Loot is
# ordinary world inventory. Its position, not the door, owns the item.
const CONTENTS=["lighter_port","opener_res","can_res","meds_res","cloth_wash0"]
const WASHER=4
const FULL=1.52
var leaves=[]
var opened=[false,false,false,false,false]
var angles=[0.,0.,0.,0.,0.]

static func middle(i:int):return 3.497+i*.824
static func stock(j:int)->Vector3:
	if j<4:return Vector3(middle(j),1.961,-7.626)
	if j==4:return Vector3(-4.573,.865,-14.28)
	if j==5:return Vector3(-6.31,.046,-3.55)
	return Vector3(2.435,.43,-7.31)

static func build(flat):
	var base=flat.p
	var room=flat.room
	for i in 4:
		var x=middle(i)
		flat.panel(x,2.386,-7.948,.822,1.018,.061,room.fascia,"wood")
		for y in [1.92,2.45,2.859]:
			flat.panel(x,y,-7.746,.821,.074,.443,room.trim,"wood")
		for off in [-.393,.393]:
			flat.panel(x+off,2.39,-7.748,.036,1.02,.439,room.fascia,"wood")
		# Each pair opens outwards. Handles sit beside the meeting edges.
		var sign_x=1. if i%2==0 else -1.
		var hinge=StaticBody3D.new()
		hinge.name="Cupboard"+str(i)
		hinge.position=Vector3(x-sign_x*.385,2.39,-7.482)
		hinge.set_meta("surface","wood")
		base.add_child(hinge)
		var c=CollisionShape3D.new()
		c.shape=BoxShape3D.new();c.shape.size=Vector3(.797,.982,.063)
		c.position.x=sign_x*.385
		hinge.add_child(c)
		var panel=preload("res://coast_props.gd").new()
		hinge.add_child(panel);panel.setup(flat.z)
		panel.box(c.position,c.shape.size,flat.teal)
		panel.box(c.position+Vector3(0,0,.034),Vector3(.701,.855,.015),room.paint)
		panel.box(Vector3(.669*sign_x,-.169,.076),Vector3(.042,.226,.059),room.iron)
		panel.finish();panel.set_process(false)

func attach(unit):
	for i in 4:leaves.append(unit.find_child("Cupboard"+str(i),true,false))
	leaves.append(unit.find_child("WasherHatch",true,false))
	pose()

func pose():
	for i in leaves.size():
		leaves[i].rotation.y=angles[i]*(-1. if i%2==0 else 1.)
		leaves[i].force_update_transform()

func obstructed(g,angle):
	var door=leaves[WASHER]
	var pt=door.get_parent().to_local(g.pawn.position)-door.position
	if pt.y>.42 or pt.y< -2.:return false
	var tip=Vector2(cos(angle),sin(angle))*.76
	var p=Vector2(pt.x,pt.z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,tip))<.37

func tick(g,dt):
	var moved=false
	for i in leaves.size():
		var goal=FULL if opened[i] else 0.
		if is_equal_approx(angles[i],goal):continue
		var end=move_toward(angles[i],goal,dt*3.62)
		if i==WASHER:
			while absf(angles[i]-end)>.0001:
				var test=move_toward(angles[i],end,.06)
				if obstructed(g,test):
					g.notify("退后一步，给洗衣机门留出空间",.42)
					break
				angles[i]=test
		else:angles[i]=end
		moved=true
	if moved:pose()

func focused(g):
	if leaves.is_empty() or g.pawn.position.distance_squared_to(leaves[1].global_position)>19.:return ""
	var a=g.eye()
	var result=g.cast(a,a-g.cam.global_basis.z*2.54)
	if not result:return ""
	var index=leaves.find(result.collider)
	if index==WASHER:return "port:washer"
	return "port:cup"+str(index) if index>=0 else ""

func record():
	return [opened.duplicate(),angles.duplicate()]

func valid(row):
	if not row is Array or row.size()!=2:return false
	for col in row:
		if not col is Array or col.size()!=CONTENTS.size():return false
	for i in CONTENTS.size():
		var angle=row[1][i]
		if not row[0][i] is bool or typeof(angle) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(angle) or angle<0. or angle>FULL+.0001:return false
	return true

func restore(row):
	for i in CONTENTS.size():
		opened[i]=row[0][i] if row else false
		angles[i]=row[1][i] if row else 0.
	pose()
