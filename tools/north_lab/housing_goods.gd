extends RefCounted
# Keep regional finds distinct from the shop items, including worn condition.
const HOUSE=preload("res://housing_block.gd")
const STOCK={
	"kit_halt":["kit",preload("res://north_works.gd").LOOT],
	"can_flat":["can_b",HOUSE.FOOD],
	"pet_flat":["pet",HOUSE.ENTRY+Vector3(-7.68,.848,-1.66)],
	"opener_flat":["opener",HOUSE.KIT],
	"boots_flat":["boots",HOUSE.SHOES],
	"cloth7":["cloth1",HOUSE.CLOTHES],
	"ruck_flat":["ruck",HOUSE.BAG]
}

static func stock(g):
	for id in STOCK:
		var key=STOCK[id][0]
		var data=g.WORLD[key]
		g.kit.add(id,data[0],data[1],data[3],"world",STOCK[id][1],g.kit.home.get(key,""))
	g.kit.cloths.append("cloth7")
	g.opened.can_flat=false

static func adapt(d):
	var street=d.get("street",{})
	if street.has("flat"):
		var row=street.flat
		if not row is Array or row.size()!=2 or not row[0] is bool:return false
		if typeof(row[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[1]) or row[1]<0. or row[1]>1.541:return false
		if not d.items.has_all(STOCK.keys()) or not d.opened.get("can_flat") is bool:return false
	else:
		# Extend only missing items in a parsed legacy record. Old saves have
		# neither these IDs nor their condition records. Never refill taken loot.
		for id in STOCK:
			if d.items.has(id):continue
			d.items[id]="world"
			if d.get("scene") is Dictionary and d.scene.get("drops") is Dictionary:
				var at=STOCK[id][1]
				d.scene.drops[id]=[at.x,at.y,at.z]
			if id=="can_flat":d.opened[id]=false
			if id=="pet_flat":d.loads[id]=false
			var clothing=d.get("clothes")
			if clothing is Dictionary:
				if id in ["cloth7","boots_flat"] and clothing.get("wet") is Dictionary:clothing.wet[id]=0.
				if id=="boots_flat" and clothing.get("soles") is Dictionary:clothing.soles[id]=100.
	if d.version==3:return true
	if not d.get("clothes") is Dictionary:return false
	for pair in [["wet","cloth7"],["wet","boots_flat"],["soles","boots_flat"]]:
		var state=d.clothes.get(pair[0])
		if not state is Dictionary:return false
		var n=state.get(pair[1])
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0. or n>100.:return false
	return true
