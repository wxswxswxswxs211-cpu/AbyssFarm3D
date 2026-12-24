extends RefCounted
# Keep regional finds distinct from the shop items, including worn condition.
const HOUSE=preload("res://housing_block.gd")
const ROOM=preload("res://upper_rooms.gd")
const STAIRS=preload("res://landing.gd")
const SEWING={
	"scissors_upper":["scissors",HOUSE.ENTRY+ROOM.SCISSORS],
	"gauze_upper":["gauze0",HOUSE.ENTRY+ROOM.GAUZE],
	"meds_upper":["pills",HOUSE.ENTRY+ROOM.MEDS],
	"winter_pants":["trousers",HOUSE.ENTRY+ROOM.PANTS],
	"cloth8":["cloth0",HOUSE.ENTRY+ROOM.CLOTH]
}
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
	for group in [STOCK,SEWING]:
		for id in group:
			var key=group[id][0]
			var data=g.WORLD[key]
			g.kit.add(id,data[0],data[1],data[3],"world",group[id][1],g.kit.home.get(key,""))
	g.WORLD.winter_pants[0]="加绒长裤"
	g.kit.cloths.append_array(["cloth7","cloth8","winter_pants"])
	g.opened.can_flat=false

# Only an old save can place a survivor inside the new steps or the moved
# post boxes. Slide affected arrivals to the clear side of the same hall.
static func clear_legacy_space(pos,player=false):
	if not pos is Array or pos.size()!=3:return
	for n in pos:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):return
	var p=Vector3(pos[0],pos[1],pos[2])-HOUSE.ENTRY
	if p.y>3.1 or p.y<-.2:return
	var in_flight=absf(p.x-STAIRS.X)<STAIRS.HALF+.34 and p.z>STAIRS.END-.34 and p.z<STAIRS.START+.34
	var in_boxes=p.x>1.49 and p.x<2.2 and p.z> -7.12 and p.z< -4.37
	if not in_flight and not in_boxes:return
	pos[0]=HOUSE.ENTRY.x+(.29 if player else .57)
	pos[1]=.008 if player else .021

static func adapt_upper(d,street):
	if street.has("upper"):
		var row=street.upper
		if not row is Array or row.size()!=2 or not row[0] is bool:return false
		if typeof(row[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[1]) or row[1]<0. or row[1]>1.541:return false
		if not d.items.has_all(SEWING.keys()):return false
	else:
		clear_legacy_space(d.get("p"),true)
		var drops=d.scene.get("drops") if d.get("scene") is Dictionary else null
		for group in [street.get("dropped"),drops]:
			if group is Dictionary:
				for v in group.values():clear_legacy_space(v)
		for id in SEWING:
			if d.items.has(id):continue
			d.items[id]="world"
			if drops is Dictionary:
				var at=SEWING[id][1]
				drops[id]=[at.x,at.y,at.z]
			if id in ["cloth8","winter_pants"] and d.get("clothes") is Dictionary and d.clothes.get("wet") is Dictionary:
				d.clothes.wet[id]=0.
	return true

static func adapt(d):
	var street=d.get("street",{})
	if not adapt_upper(d,street):return false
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
	for pair in [["wet","cloth7"],["wet","cloth8"],["wet","boots_flat"],["soles","boots_flat"]]:
		var state=d.clothes.get(pair[0])
		if not state is Dictionary:return false
		var n=state.get(pair[1])
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0. or n>100.:return false
	return true
