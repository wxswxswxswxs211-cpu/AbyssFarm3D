extends "res://verify_field_route.gd"
# Exercise each of the old fixtures and its footprint after a streamed reload.
const Port=preload("res://port_layout.gd")
const Flat=preload("res://housing_block.gd")
const Ward=preload("res://borough_plan.gd")
const Shops=preload("res://borough_fittings.gd")
const SAVE="user://clear_floor.json"
var retired=[]
var count=0

func inspect(center:Vector3,where:String):
	var overlap=[]
	for x in [-.213,.0,.213]:
		for z in [-.154,.0,.154]:
			var q=center+Vector3(x,.0,z)
			var hit=g.cast(q+U*1.551,q+U*.119)
			if hit:overlap.append(hit.position)
	t.check(not overlap,where+" no orphan collision "+str(overlap.slice(0,3)))

func scan(label:String):
	# Godot can rename repeated instances. Inspect their resource IDs instead.
	var ghosts=[]
	for node in g.find_children("*","Node3D",true,false):
		if node.get_meta("street_asset","") in retired:
			ghosts.append(node.get_path())
	t.check(ghosts.is_empty(),label+" no display instances "+str(ghosts.slice(0,2)))

func run():
	await start("clearance","clear")
	g.running_tests=true
	for i in 3:
		var key="fridge"+str(i)
		retired.append(key)
		t.check(not FileAccess.file_exists("res://art/"+key+".glb"),"model absent "+str(i))
	inspect(Vector3(-2.65,.0,-2.91),"corner shop")
	inspect(Flat.ENTRY+Vector3(-10.948,.0,-4.577),"apartment")
	scan("origin")
	var front=Port.ORIGIN+Port.DOORS[Port.SHOP]
	await warp(front+Vector3(0.,.09,2.2))
	var marker=g.find_child("Grocer",true,false)
	t.check(marker and marker.global_position.distance_to(front)<.1,"port shop loaded")
	for x in [2.637,-2.197]:
		inspect(front+Vector3(x,.011,-10.68 if x>0 else -10.941),"port market "+str(x))
	scan("port")
	for n in Ward.DISTRICTS+preload("res://city_blocks.gd").IDS:
		var v=g.region.boroughs.plan_for(n)
		await warp(v.spot(Vector2.ZERO)+U*.09)
		scan(str(n))
		for lot in v.stores:
			if lot.type not in ["bakery","canteen","bar","fish","market","farm","grocer","fruit"]:continue
			var hall=g.region.boroughs.places[n].rooms[lot.type]
			t.check(hall.has_node("Hall") and not hall.find_children("prop_fridge*","",true,false),"service intact "+str(n)+" "+lot.type)
			count+=1
	t.check(count>=15,"food shops checked "+str(count))
	var first=Ward.fetch(23)
	await warp(first.spot(Vector2.ZERO)+U*.09)
	t.check(g.store_game(SAVE),"save in first district")
	await warp(g.START)
	g.hp=1
	g.restore(SAVE)
	await t.wait_frames(5)
	t.check(g.hp>1 and g.region.boroughs.places.has(23),"restored the bakery district")
	scan("restored")
	end()
