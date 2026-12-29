extends RefCounted
# The saved position remains the original world drop pivot. Add only
# a heading and the x,z components of a unit up vector to new saves.
const UP_LIMIT=.9781476 # 12 degrees
const LONG=["scissors","utility","tool_fire_axe","tool_baseball_bat","pole","skewer","spit","supper","logpiece"]
var poses={}
var defaults={}
var centers={}
var sizes={}

static func frame(n:Vector3,yaw:float):
	return Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,yaw)

static func rest(g,id):
	var kind=g.WORLD[id][1]
	var sides=Basis.IDENTITY
	# 'pole_cedar' already lies across its root.
	if kind in LONG and id!="pole_cedar":
		sides=Basis(Vector3.RIGHT,PI*.5)
		sides=Basis(Vector3.UP,-PI*.5)*sides
	elif kind in ["motor_wheel","motor_rad"]:
		sides=Basis(Vector3.BACK,PI*.5)
	return sides*Basis.from_scale(g.drops[id].scale)

static func raw(g,root):
	if root.has_meta("placement_bounds"):return root.get_meta("placement_bounds")
	return g.zone.bounds(root)

static func local_box(g,id):
	# Apply tilt and any non-unit scale once. Align the actual underside
	# to the surface even for asymmetric models and attached parts.
	return Transform3D(rest(g,id),Vector3.ZERO)*raw(g,g.drops[id])

func attach(g,id,yaw,n):
	var root=g.drops[id]
	if not defaults.has(id):defaults[id]=root.basis
	var box=local_box(g,id)
	var tilt=frame(n,yaw)
	centers[id]=tilt*box.get_center()
	sizes[id]=box.size
	poses[id]=[yaw,n.x,n.z]
	root.basis=tilt*rest(g,id)

func reset(g,id):
	if not defaults.has(id):return
	var node=g.drops[id]
	node.basis=defaults[id].orthonormalized()*Basis.from_scale(node.scale)
	centers.erase(id);sizes.erase(id);poses.erase(id);defaults.erase(id)

func center(g,id):
	return g.drops[id].position+centers.get(id,Vector3.ZERO)

func record(g):
	var rows={}
	for id in poses:
		if g.slots[id]=="world":rows[id]=poses[id]
	return rows

static func valid(g,d):
	var s=d.get("street",{})
	var r=s.get("placed",{})
	if not r is Dictionary or r.size()>d.items.size():return false
	for id in r:
		var garment=id in g.encounter.remains.wardrobe.catalog
		if (not id in g.WORLD and not garment) or d.items.get(id)!="world":return false
		var positions=d.scene.drops if garment or id in g.kit.storage else s.get("dropped",{})
		if not positions is Dictionary or not positions.has(id):return false
		var row=r[id]
		if not row is Array or row.size()!=3:return false
		for v in row:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or absf(v)>TAU+.001:return false
		if absf(row[0])>PI+.0001:return false
		var tilt=Vector2(row[1],row[2]).length_squared()
		if tilt>1.-UP_LIMIT*UP_LIMIT+.00001:return false
	return true

func restore(g,d):
	for id in poses.keys():reset(g,id)
	var rows=d.get("street",{}).get("placed",{})
	for id in rows:
		var row=rows[id]
		var y=sqrt(maxf(0.,1.-row[1]*row[1]-row[2]*row[2]))
		attach(g,id,row[0],Vector3(row[1],y,row[2]))
