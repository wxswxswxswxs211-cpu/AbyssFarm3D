extends RefCounted
# Separate charges on each physical case. Models use the same packed
# surface, custom UVs and distance levels in the bag, in hand and in town.
const Cases=preload("res://needle_cases.gd")
const Book=preload("res://arsenal_book.gd")
const Stores=preload("res://borough_fittings.gd")
const NEEDLE="sewing_case"
const BORE="cleaning_case"
var items={}
var capacity={}
var charges={}

static func label(gun):
	return "枪械修理包" if gun else "针线盒"

func compatible(id,gun):
	return items.get(id,"")== (BORE if gun else NEEDLE)

func put(g,id,p,gun):
	items[id]=BORE if gun else NEEDLE
	capacity[id]=3 if gun else 4
	charges[id]=capacity[id]
	g.kit.add(id,label(gun),items[id],.218 if gun else .132,"world",p)

func setup(g):
	Cases.new().build(g.zone)
	put(g,"mend_desk",Vector3(1.268,.842,.053),false)
	put(g,"mend_upper",g.WORLD["scissors_upper"][2]+Vector3(.044,0.,.43),false)
	put(g,"mend_court",preload("res://quay_court.gd").ENTRY+Vector3(-6.365,.977,12.139),false)
	put(g,"mend_arcade",g.WORLD["cloth_stock1"][2]-Vector3(.769,0.,.185),false)
	put(g,"clean_patrol",g.WORLD["quiet_patrol"][2]+Vector3(1.036,.0,.136),true)
	for n in Stores.Plans.DISTRICTS+Stores.Cities.IDS:
		var area=Stores.Cities.trade(n) if n in Stores.Cities.IDS else Stores.Plans.fetch(n)
		for shop in area.stores:
			var supply=Stores.cases(shop)
			if supply.is_empty():continue
			var layout=Stores.layout(shop,true)
			var pose=area.origin_pose()*area.pose(shop)
			for k in supply:
				put(g,Stores.stock_id(n,shop,k),pose*layout.selected[k][0],k==BORE)
	var rack=g.guns.rack
	for i in rack.anchors.size():
		# One station per post. Avoid the papers behind sidearms and
		# the magazines sitting on the other side of a long gun.
		var j=(i+2)%rack.benches[i].size()
		var row=rack.benches[i][j]
		var point=row[0]
		var side=1. if posmod(i+j*5,4)<2 else -1.
		var offset=Vector3(side*(.673 if Book.hand(row[1]) else .714),.002,-signf(point.z)*.231)
		put(g,"clean_post"+str(i),rack.anchors[i]+point+offset,true)

func hint(id):
	if items[id]==NEEDLE:return "拖到衣裤、鞋帽、手套上。双击可自动修补。"
	return "拖到枪械上。双击优先修手持枪，其次修背枪。"

func model(g,id,parent,p,h):
	var n=g.zone.fit(items[id],parent,p,h,.0)
	if parent==g.zone:
		var flat=n.get_child(0)
		var turn=.114 if items[id]==BORE else -.32
		if id in ["mend_court","mend_upper"]:turn+=1.08
		flat.transform=Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)*flat.transform
		var box=g.zone.bounds(n)
		flat.position-=Vector3(box.get_center().x,box.position.y,box.get_center().z)
		n.set_meta("pickup_height",box.size.y)
	return n
