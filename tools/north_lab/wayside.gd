extends RefCounted
# Ordinary carried goods at remote locations. Append only complete groups
# so "never in that release" is distinguishable from "gone from my pack".
const Base=preload("res://airfield.gd")
const Tools=preload("res://hand_tools.gd")
const RACK=Base.BASE+Base.AIRBRIDGE+Vector3(.832,2.35,5.518)
const DESK=Base.BASE+Vector3(-11.969,1.112,-.59)
const TOWER=Base.BASE+Vector3(42.,16.798,-3.948)
const SHOP=Base.BASE+Vector3(-115.,.923,-17.63)
static var POSTS=[{
	"kit_air":["kit",RACK+Vector3(0,.0,-.327)],
	"meds_air":["pills",RACK+Vector3(0,.0,.371)],
	"pet_air":["pet",DESK+Vector3(-.568,.0,.0)],
	"can_c_air":["can_c",DESK+Vector3(.164,.0,.0)],
	"opener_tower":["opener",TOWER+Vector3(-.618,0.,.0)],
	"can_a_tower":["can_a",TOWER+Vector3(.68,0.,.0)],
	"lug_apron":["lug",SHOP+Vector3(.474,.0,.0)],
	"folding_apron":["folding",SHOP+Vector3(-.587,.0,.0)]
},preload("res://valley_plan.gd").CROP,preload("res://stone_cellar.gd").STOCK,
	preload("res://station_house.gd").STOCK,preload("res://passenger_car.gd").STOCK,
	preload("res://town_light.gd").STOCK,preload("res://ridge_station.gd").STOCK,
	preload("res://west_beats.gd").STOCK,preload("res://white_tide.gd").STOCK]

static var installed=false
static func setup(g):
	if not installed:
		POSTS.append(preload("res://borough_fittings.gd").loads())
		POSTS.append(preload("res://borough_fittings.gd").loads(true))
		installed=true
	for row in POSTS:
		for id in row:
			var key=row[id][0]
			if key in Tools.TOOLS:
				var desc=Tools.TOOLS[key]
				g.kit.add(id,desc[0],key,desc[1],"world",row[id][1])
			else:
				var item=g.WORLD[key]
				g.kit.add(id,item[0],item[1],item[3],"world",row[id][1],"face" if key=="mask" else "")
			if id.begins_with("can_"):g.opened[id]=false
			if id.begins_with("fruit"):
				g.wild.ages[id]=.0;g.wild.clocks[id]=.0
			if key=="pet":
				g.WATER.append(id)
				g.loads[id]=true

static func adapt(d):
	if not d.get("wild") is Dictionary or not d.wild.get("ages") is Dictionary or not d.wild.get("clocks") is Dictionary:return false
	if d.version==3:
		if d.has("wayside"):return false
		for row in POSTS:
			for id in row:
				if id.begins_with("fruit"):
					d.wild.ages[id]=.0;d.wild.clocks[id]=.0
				if id.begins_with("can_"):d.opened[id]=false
				if row[id][0]=="pet":d.loads[id]=true
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	var count=d.get("wayside",0)
	if typeof(count) not in [TYPE_FLOAT,TYPE_INT] or count<0 or count>POSTS.size() or count!=int(count):return false
	if count==0 and d.has("wayside"):return false
	# Check an entire group for unexpected data before adding any defaults.
	for i in POSTS.size():
		var row=POSTS[i]
		for id in row:
			var can=id.begins_with("can_")
			var water=row[id][0]=="pet"
			if id.begins_with("fruit"):
				for table in [d.wild.ages,d.wild.clocks]:
					if i>=count:
						if id in table:return false
					elif typeof(table.get(id)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(table[id]) or table[id]<.0:return false
			if i>=count:
				if id in d.items or id in drops or id in d.opened or id in d.loads:return false
				continue
			if not d.items.get(id) is String or (d.items[id]=="world")!=drops.has(id):return false
			if id in drops and not preload("res://service_records.gd").finite_vector(drops[id]):return false
			if can:
				if not d.opened.get(id) is bool:return false
			elif id in d.opened:return false
			if water:
				if not d.loads.get(id) is bool:return false
			elif id in d.loads:return false
	for i in range(int(count),POSTS.size()):
		var row=POSTS[i]
		for id in row:
			if id.begins_with("fruit"):
				d.wild.ages[id]=.0;d.wild.clocks[id]=.0
			var point=row[id][1]
			d.items[id]="world";drops[id]=[point.x,point.y,point.z]
			if id.begins_with("can_"):d.opened[id]=false
			if row[id][0]=="pet":d.loads[id]=true
	d.wayside=POSTS.size()
	return true
