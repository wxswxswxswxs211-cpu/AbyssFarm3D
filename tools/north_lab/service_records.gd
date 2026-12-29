extends RefCounted
const PLAN=preload("res://service_plan.gd")
const AID=preload("res://first_aid_box.gd")
const STOCK={
	"gauze_service":["gauze0",AID.SHELF+Vector3(.19,.004,-.095)],
	"kit_service":["kit",AID.SHELF+Vector3(-.154,.004,-.083)],
	"opener_service":["opener",PLAN.BENCH+Vector3(-.7,.001,-.207)],
	"can_service":["can_c",PLAN.BENCH+Vector3(-.24,.002,-.136)],
	"lighter_service":["flip",PLAN.BENCH+Vector3(.376,.002,-.183)],
	"log_service":["log0",Vector3(-131.532,.014,-197.749)],
	"pole_service":["pole0",Vector3(-131.593,.014,-198.466)]
}

static func build(g):
	for id in STOCK:
		var base=g.WORLD[STOCK[id][0]]
		g.kit.add(id,base[0],base[1],base[3],"world",STOCK[id][1])
	g.opened.can_service=false
	g.street.aid.setup(g.zone)

static func state(street):
	var values=[]
	for gate in street.gates:values.append([gate.open,gate.body.rotation.y])
	return {"gates":values,"medical":street.aid.opened}

static func finite_vector(v):
	if not v is Array or v.size()!=3:return false
	for i in v:
		if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(i):return false
	return true

# Migrate a former forest position only when new building geometry would
# trap it. Never move an unobstructed position or write the input file.
static func migrate(g,row,r):
	if not finite_vector(row) or row[1]>8.:return
	var p=Vector2(row[0],row[2])
	if not PLAN.BOUNDS.grow(r+.51).has_point(p):return
	var test=PhysicsShapeQueryParameters3D.new()
	test.shape=CapsuleShape3D.new()
	test.shape.radius=r
	test.shape.height=maxf(1.78,2.*r)
	test.collision_mask=1
	var skip:Array[RID]=[g.pawn.get_rid()]
	for gate in g.street.gates:skip.append(gate.body.get_rid())
	test.exclude=skip
	var physics=g.get_world_3d().direct_space_state
	var exit_pad=absf(p.x-PLAN.EAST.x)<r+.11 and absf(p.y-PLAN.EAST.y)<PLAN.CLEAR+r or absf(p.y-PLAN.NORTH.y)<r+.11 and absf(p.x-PLAN.NORTH.x)<PLAN.CLEAR+r
	var base_y=maxf(.112,row[1])
	test.transform=Transform3D(Basis.IDENTITY,PLAN.ground(p,base_y+test.shape.height*.5))
	if not exit_pad and physics.intersect_shape(test,1).is_empty():return
	# Fixed spokes make the result reproducible. Keep away from either
	# leaf's sweep even when a different save left that gate wide open.
	for i in range(1,20):
		for j in 16:
			var candidate=p+Vector2.UP.rotated(TAU*j/16.)*(i*.51)
			if candidate.y> -195.58 or candidate.x> -108.9:continue
			if candidate.distance_to(PLAN.EAST)<1.52+r or candidate.distance_to(PLAN.NORTH)<1.52+r:continue
			test.transform=Transform3D(Basis.IDENTITY,PLAN.ground(candidate,.108+test.shape.height*.5))
			if physics.intersect_shape(test,1).is_empty():
				row[0]=candidate.x;row[1]=.025;row[2]=candidate.y;return

static func adapt(g,d):
	if d.version==3:
		d.opened.can_service=false
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("service"):
		# Entirely absent is an old release. Reject a partially erased record.
		if d.opened.has("can_service"):return false
		for id in STOCK:
			if d.items.has(id) or drops.has(id):return false
		migrate(g,d.get("p"),.35)
		for coords in [drops,d.get("street",{}).get("dropped",{})]:
			if coords is Dictionary:
				for v in coords.values():migrate(g,v,.21)
		if d.get("wild") is Dictionary:migrate(g,d.wild.get("xyz"),.68)
		for id in STOCK:
			var p=STOCK[id][1]
			d.items[id]="world"
			drops[id]=[p.x,p.y,p.z]
		d.opened.can_service=false
		d.service={"gates":[[false,.0],[false,.0]],"medical":false}
		return true
	var data=d.service
	if not data is Dictionary or not data.get("medical") is bool:return false
	if not data.get("gates") is Array or data.gates.size()!=PLAN.EXITS.size():return false
	for gate in data.gates:
		if not gate is Array or gate.size()!=2 or not gate[0] is bool:return false
		if typeof(gate[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(gate[1]) or gate[1]<0. or gate[1]>1.541:return false
	if not d.opened.get("can_service") is bool or not d.items.has_all(STOCK.keys()):return false
	for id in STOCK:
		if (d.items[id]=="world")!=drops.has(id):return false
		if drops.has(id) and not finite_vector(drops[id]):return false
	return true

static func restore(g,d):
	var service=d.get("service",{})
	for i in g.street.gates.size():
		var state_row=service.get("gates",[[false,.0],[false,.0]])[i]
		var gate=g.street.gates[i]
		gate.open=state_row[0];gate.body.rotation.y=state_row[1]
	g.street.aid.restore(g,service.get("medical",false))
