extends RefCounted
# Keep regional finds distinct from the shop items, including worn condition.
const HOUSE=preload("res://housing_block.gd")
const ROOM=preload("res://upper_rooms.gd")
const STAIRS=preload("res://landing.gd")
const HUT=preload("res://road_hut.gd")
const HEARTH={
	"log_hut":["log0",HUT.WOOD],
	"bark_hut":["log0",HUT.BARK],
	"pole_hut":["pole0",HUT.KINDLING],
	"lighter_hut":["lighter",HUT.LIGHTER]
}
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
	for group in [STOCK,SEWING,HEARTH]:
		for id in group:
			var key=group[id][0]
			var data=g.WORLD[key]
			g.kit.add(id,data[0],data[1],data[3],"world",group[id][1],g.kit.home.get(key,""))
	g.WORLD.winter_pants[0]="加绒长裤"
	g.WORLD.bark_hut[0]="树皮"
	g.WORLD.bark_hut[3]=.16
	g.kit.cloths.append_array(["cloth7","cloth8","winter_pants"])
	g.opened.can_flat=false

# This stretch of the old verge was walkable, including today's porch posts.
# Keep the survivor on the approach and any old camp out from under the roof.
static func clear_hut_space(pos,offset:Vector3):
	if not pos is Array or pos.size()!=3:return
	for n in pos:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):return
	var xz=Vector2(pos[0],pos[2])
	var stump=preload("res://outdoors.gd").STUMP
	if xz.distance_to(Vector2(stump.x,stump.z))<1.05 or xz.distance_to(Vector2(12.3,-164.))<.6:
		pos[2]+=1.65
		return
	if not HUT.BOUNDS.grow(.45).has_point(xz) and not HUT.PORCH.grow(.35).has_point(xz):return
	var target=HUT.DOOR+offset
	pos[0]=target.x;pos[1]=target.y;pos[2]=target.z

static func adapt_hut(d):
	var street=d.get("street",{})
	var drops=d.scene.drops
	if d.version!=3:
		# A damaged current save must never respawn taken supplies. The two
		# older layouts have neither a hut stove nor any of its four IDs.
		if d.scene.fires.size() in [11,12]:
			for id in HEARTH:
				if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			return true
		if d.scene.fires.size()!=(10 if street.has("upper") else 9):return false
		for id in HEARTH:
			if d.items.has(id) or drops.has(id):return false
	clear_hut_space(d.get("p"),Vector3(-1.55,.008,0))
	if d.get("wild") is Dictionary:clear_hut_space(d.wild.get("xyz"),Vector3(-4.5,.052,0))
	for group in [street.get("dropped"),drops]:
		if group is Dictionary:
			for pos in group.values():clear_hut_space(pos,Vector3(-2.65,.035,.44))
	for id in HEARTH:
		d.items[id]="world"
		var at=HEARTH[id][1]
		drops[id]=[at.x,at.y,at.z]
	return true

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
		# The first ten-stove test build preceded the thermal trousers.
		# A modern save with only one missing condition record is corrupt.
		if d.items.size()==126 and not d.items.has("winter_pants"):
			if not d.get("scene") is Dictionary or not d.scene.get("fires") is Array or d.scene.fires.size()!=10:return false
			if not d.scene.get("drops") is Dictionary or d.scene.drops.has("winter_pants"):return false
			if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary or d.clothes.wet.has("winter_pants"):return false
			var at=SEWING.winter_pants[1]
			d.items.winter_pants="world"
			d.scene.drops.winter_pants=[at.x,at.y,at.z]
			d.clothes.wet.winter_pants=0.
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
