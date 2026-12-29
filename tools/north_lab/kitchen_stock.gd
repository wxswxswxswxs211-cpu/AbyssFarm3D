extends RefCounted
# Stock follows the work being done at each station. These are ordinary
# persistent items. Streaming a counter back in only rebuilds its furniture.
const TOOL=preload("res://hand_tools.gd")
const BLOCK=preload("res://housing_block.gd").ENTRY
const PORT=preload("res://port_layout.gd").ORIGIN
const CAFE=PORT+preload("res://market_row.gd").HOUSE
const YARD=preload("res://dock_district.gd").DOOR
const COURT=preload("res://quay_court.gd").ENTRY
const CEDAR=preload("res://cedar_flat.gd").DOOR
const POINTS={
	# The bar has bottled water and a tin already. Staff have a fruit
	# knife on their cutting board and an opener by the till.
	"paring_tea":["paring",CAFE+Vector3(-6.843,1.022,-6.989)],
	"opener_tea":["opener",CAFE+Vector3(-5.445,.967,-4.827)],
	"can_c_table":["can_c",CAFE+Vector3(-3.14,.829,-1.69)],
	# One small open-plan flat and a family kitchen on opposite wet walls.
	"paring_studio":["paring",CAFE+Vector3(-6.962,.914,-8.383)],
	"cleaver_family":["cleaver",CAFE+Vector3(6.662,.914,-7.745)],
	"can_b_family":["can_b",CAFE+Vector3(7.462,.914,-7.721)],
	"opener_family":["opener",CAFE+Vector3(6.039,.914,-7.788)],
	# The south quay mess: a heavy cleaver beside the pots, vegetables
	# waiting to be opened and a forgotten small knife by a place setting.
	"cleaver_mess":["cleaver",YARD+Vector3(5.363,1.035,-10.83)],
	"can_b_mess":["can_b",YARD+Vector3(7.219,1.006,-10.62)],
	"paring_mess":["paring",YARD+Vector3(6.414,.803,-4.916)],
	# The flat over the quay faces south. Its local X and Z axes reverse.
	"paring_court":["paring",COURT+Vector3(-7.336,1.008,4.063)],
	"can_c_court":["can_c",COURT+Vector3(-4.406,.875,2.421)],
	"opener_court":["opener",COURT+Vector3(-7.406,1.008,2.284)],
	"cleaver_flat":["cleaver",BLOCK+Vector3(-8.658,.917,-5.32)],
	"paring_cedar":["paring",CEDAR+Vector3(5.995,.943,-6.587)]
}

static func setup(g):
	for id in POINTS:
		var key=POINTS[id][0]
		var at=POINTS[id][1]
		if TOOL.TOOLS.has(key):
			var desc=TOOL.TOOLS[key]
			g.kit.add(id,desc[0],key,desc[1],"world",at)
		else:
			var source=g.WORLD[key]
			g.kit.add(id,source[0],source[1],source[3],"world",at)
			if id.begins_with("can_"):g.opened[id]=false

static func adapt(d):
	# Version 3 rebuilds all dynamic slots and drop positions in motion.
	if d.version==3:
		if d.has("pantry"):return false
		for id in POINTS:
			if id.begins_with("can_"):d.opened[id]=false
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("pantry"):
		# Only import a genuinely older set. A half-erased manifest must
		# never cause food or tools to reappear.
		for id in POINTS:
			if id in d.items or id in drops or id in d.opened or id in d.loads:return false
		for id in POINTS:
			var pt=POINTS[id][1]
			d.items[id]="world";drops[id]=[pt.x,pt.y,pt.z]
			if id.begins_with("can_"):d.opened[id]=false
		d.pantry=1
	if typeof(d.pantry) not in [TYPE_INT,TYPE_FLOAT] or d.pantry!=1:return false
	for id in POINTS:
		if not d.items.get(id) is String or (d.items[id]=="world")!=drops.has(id):return false
		if drops.has(id) and not preload("res://service_records.gd").finite_vector(drops[id]):return false
		if id in d.loads:return false
		if id.begins_with("can_"):
			if not d.opened.get(id) is bool:return false
		elif id in d.opened:return false
	return true
