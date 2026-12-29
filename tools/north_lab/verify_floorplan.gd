extends "res://verify_ward.gd"
# Godot --headless -s verify_floorplan.gd -- --ward in an empty profile.
var retail
var shop_at
var initial
func set_at(pos):
	g.pawn.position=pos;g.pawn.velocity=Vector3.ZERO
	g.kit.previous=pos;g.yaw=0.;g.pitch=0.;g.first=true
	g.region.ensure(g)
	for k in 2:await physics_frame
	for k in 9:g.travel(DT,Vector2.ZERO,false,false)

func along(origin,path,label):
	var ok=true
	for q in path:
		var target=origin-M.ORIGIN+Vector3(q[0],0.,q[1])
		if not walk(target.x,target.z):
			ok=false;break
	t.check(ok,label)
	return ok

func focus_both(id):
	var identity=g.identity
	var fitted=identity.fitted
	var original=identity.style
	identity.style=original.duplicate(true)
	identity.fitted=true
	var point=retail.stock[id]+Vector3.UP*g.WORLD[id][3]*.55
	for height in [155,195]:
		identity.style.height=height
		var dir=g.eye().direction_to(point)
		t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
		t.check(g.near(id) and g.focused()==id,"direct reach %d cm "%height+id)
	identity.style=original;identity.fitted=fitted

func deal(i,till):
	var id=retail.tills[i] if till else retail.benches[i]
	focus_both(id)
	var point=retail.stock[id]+Vector3.UP*g.WORLD[id][3]*.51
	var dir=g.eye().direction_to(point)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	var target=g.focused()
	t.check(target==id and g.near(id),"%02d focus %s at %s, got %s"%[i,id,str(g.pawn.position-shop_at),target])
	if target!=id or i not in [1,2,3,11]:return
	use(id,point)
	t.check(g.owns(id) and not g.drops[id].visible,"collect "+id)
	if not till and i==3:
		var can=retail.tills[3]
		g.active=can
		g.eat(can)
		t.check(g.lock=="open_can","found opener works")
		if g.lock:g.timeline(4.)
		t.check(g.opened[can],"opener keeps can after opening")
		g.active="";g.refresh()

func all_stops():
	t.check(retail.bases.size()==15 and retail.stock.size()==45,"45 actual supplies in 15 stores")
	var layouts={}
	for i in range(1,16):
		var side=retail.PLAN.hand(i)
		var tag=retail.PLAN.scheme(i)
		var d=retail.PLAN.desk_depth(tag)
		layouts[str(tag)+str(side)]=true
		shop_at=retail.bases[i]
		await set_at(shop_at+Vector3(.0,.175,-6.211))
		t.check(retail.interior(g,g.pawn.position)<0,"overhang is outside "+str(i))
		along(shop_at,[[0.,-8.876],[-2.435*side,d+.966]],"enter and queue "+str(i))
		t.check(g.life.enclosed() and g.region.covered(g.pawn.position),"shop shelter "+str(i))
		deal(i,true)
		var can=retail.shelves[i]
		var top=retail.stock[can]-shop_at
		along(shop_at,[[0.,-9.173],[0.,top.z],[top.x-1.09*side,top.z]],"shelf lane "+str(i))
		focus_both(can)
		if i==2:
			use(can,retail.stock[can]+Vector3.UP*.054)
			t.check(g.owns(can) and not g.drops[can].visible,"take from low display")
		along(shop_at,[[0.,top.z],[0.,-11.78],[.386*side,-13.12]],"island to back bench "+str(i))
		deal(i,false)
		along(shop_at,[[.34*side,-12.984],[3.526*side,-13.648],[3.526*side,-16.624]],"rear goods door "+str(i))
		along(shop_at,[[3.511*side,-13.621],[4.206*side,-13.511],[4.206*side,-8.978],[.01,-8.973],[0.,-6.753]],"fridge lane to front "+str(i))
	t.check(layouts.size()==6,"three stocking plans with two orientations")
	await set_at(retail.bases[1]+Vector3(.0,.178,-9.038))
	var d=snapshot()
	t.check(g.street.valid(d.duplicate(true)) and d.forecourts==1,"modern stock save")
	var id=retail.tills[1]
	load_snapshot()
	t.check(g.owns(id) and not g.drops[id].visible,"stream out, return, reload without a second can")
	t.check(g.owns(retail.shelves[2]) and not g.drops[retail.shelves[2]].visible,"inventory keeps display tin across reload")
	for key in ["missing","duplicate","mixed","drink","layout","flag_type","bad_layout"]:
		var bad=d.duplicate(true)
		match key:
			"missing":bad.items.erase(retail.tills[11])
			"duplicate":bad.scene.drops[id]=[1.,0.,6.]
			"mixed":bad.erase("forecourts")
			"drink":bad.loads.erase(retail.tills[2])
			"layout":bad.port.layout=2.5
			"flag_type":bad.forecourts=true
			"bad_layout":bad.port.layout="2"
		t.check(not g.street.valid(bad),"reject "+key+" store data")

func emergency():
	var at=M.ORIGIN+M.DOORS[H]
	await set_at(at+Vector3(0.,.039,1.416))
	port.opened[H]=true;port.angles[H]=port.OPEN;port.leaves[H].rotation.y=port.OPEN
	await t.wait_frames(2)
	along(at,[[0.,-2.29],[-4.3,-3.451],[-8.8,-3.196],[-8.91,-5.665],[-7.26,-5.653],[-7.226,-3.437],[0.,-3.452]],"door, registration and waiting circulation")
	along(at,[[1.59,-4.237],[4.874,-3.591],[6.986,-3.471],[6.991,-8.909],[1.428,-8.893],[0.,-9.03]],"dressing area both approaches")
	for x in [-1.326,0.,1.326]:
		along(at,[[x,-8.53],[x,-2.287],[x,-21.74],[x,-9.244]],"uninterrupted stretcher lane "+str(x))
	along(at,[[-3.93,-9.062],[-8.11,-8.986],[-8.11,-11.927],[-7.051,-12.771],[-4.175,-12.767],[-4.134,-14.137],[0.,-14.135],[1.523,-16.216],[0.,-16.809],[0.,1.533]],"nurse bay, dispensary and exit")
	t.check(g.region.port.root!=null and g.zone.finish_maps.size()==8,"shared local materials")
	t.check(g.zone.coating("ffffee","lino").uv1_scale.x!=g.zone.coating("ffffee","lime").uv1_scale.x,"separate physical scales")
	for key in g.zone.finish_maps:
		var texture=g.zone.finish_maps[key]
		t.check(texture.get_size()==Vector2.ONE*preload("res://shore_materials.gd").SHEETS[key][2] and texture.get_width()>=768 and texture.get_image().has_mipmaps(),"mipped surface "+key)

func import_old():
	var base=initial.duplicate(true)
	base.port.layout=1;base.erase("forecourts")
	for key in retail.stock:
		base.scene.drops.erase(key);base.items.erase(key);base.loads.erase(key);base.opened.erase(key)
	var h=M.ORIGIN+M.DOORS[H]
	for bad in [retail.bases[11]+Vector3(-2.318,.11,-10.92),h+Vector3(2.592,.022,-18.7),h+Vector3(0.,.029,-14.219)]:
		var sample=base.duplicate(true)
		sample.p=[bad.x,bad.y,bad.z]
		var original=JSON.stringify(sample)
		var file=FileAccess.open(FILE,FileAccess.WRITE)
		file.store_string(original);file.close()
		load_snapshot()
		var pos=g.pawn.position
		var diff=pos.distance_to(bad)
		t.check(diff<5. and (diff<.08 if is_equal_approx(h.x,bad.x) else diff>.22),"repair blocked old position only "+str(bad)+" moved "+str(diff))
		t.check(g.slots[retail.tills[1]]=="world" and g.loads[retail.tills[2]] and not g.opened[retail.tills[3]],"migrate shop stock to old save")
		t.check(FileAccess.get_file_as_string(FILE)==original,"read without rewriting")
		t.check(g.street.valid(snapshot()),"new save after migration")

	# A returning player can be on the opposite side of the map from a
	# stashed can and an intact, rotated moving crate in two other shops.
	var away=base.duplicate(true)
	var loose=retail.bases[1]+Vector3(-2.38,.106,retail.PLAN.desk_depth(retail.PLAN.scheme(1)))
	var crate=retail.bases[2]+Vector3(2.38,.106,retail.PLAN.desk_depth(retail.PLAN.scheme(2)))
	away.scene.drops.can_port=[loose.x,loose.y,loose.z]
	away.freight.p=[crate.x,crate.y,crate.z];away.freight.yaw=.643
	var raw=JSON.stringify(away)
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	f.store_string(raw);f.close()
	load_snapshot()
	var pt=g.drops.can_port.position
	var resolved=port.freight.at
	t.check(not g.region.landmarks.has(1) and not g.region.landmarks.has(2),"both distant shops unloaded")
	t.check(pt.distance_to(loose)>.5 and pt.distance_to(loose)<3. and g.slots.can_port=="world","refit remote loose can")
	t.check(resolved.distance_to(crate)>.5 and resolved.distance_to(crate)<3. and is_equal_approx(port.freight.heading,.643) and port.freight.hp==4,"refit remote loaded crate intact")
	t.check(FileAccess.get_file_as_string(FILE)==raw,"remote migrated save not rewritten")
	var updated=snapshot()
	load_snapshot()
	t.check(pt.is_equal_approx(g.drops.can_port.position) and resolved.is_equal_approx(port.freight.at) and g.street.valid(updated),"one-time distant migration")

func trip():
	if not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;service=port.dispatch
	m.release(g)
	g.active="";g.refresh()
	g.zone.shift.set_day(10);g.zone.shift.set_weather(g,1,true);g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.
	retail=g.region.stations.store
	await set_at(M.ORIGIN+M.DOORS[H]+Vector3(0.,.08,1.334))
	initial=snapshot()
	await emergency()
	await all_stops()
	await import_old()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
