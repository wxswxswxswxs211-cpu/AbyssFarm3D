extends "res://verify_ward_path.gd"
# A standalone run in the field, including the earlier apartments and the
# new settlement shops. Store and load a tool with a charge already used.
const SAVE_CASES="user://mending_sweep.json"
var kit_book
var found={}
var standing
var shots=0

func test_aim(id,foot):
	var dest=g.drops[id].position+U*g.drop_height(id)*.5
	var delta=(dest-foot-U*1.634*g.identity.factor()).normalized()
	t.head(foot,atan2(-delta.x,-delta.z),asin(delta.y))
	return g.near(id) and g.focused()==id

func approach_case(id):
	var p=g.drops[id].position
	var poses=[]
	for d in [.87,1.063,.708]:
		for k in range(16):
			var v=Vector3(sin(k*PI/8.),.0,cos(k*PI/8.))
			if id=="mend_arcade":v=-v # Work from the measuring rail, clear of the paper roll.
			var a=p+v*d
			var hit=g.cast(a+.197*U,a-U*1.974)
			if not hit or hit.normal.y<.87:continue
			if hit.position.y>p.y-.267 or hit.position.y<p.y-1.48:continue
			var foot=hit.position+U*.017
			if not pass_at(standing,Transform3D.IDENTITY,foot):continue
			if not test_aim(id,foot):continue
			poses.append(foot)
			if poses.size()==3:return poses
	return poses

func examine(id,foot):
	var p=g.drops[id].position
	var touch=g.cast(p+U*.134,p-U*.223)
	var dist=touch.position.y-p.y if touch else 999.
	var what=str(touch.collider.name) if touch else "none"
	print("REST ",id," ",what," gap=",snappedf(dist,.001)," foot=",foot-p)
	t.check(touch and absf(dist)<.028 and touch.normal.y>.92,"surface seated "+id)
	t.check(pass_at(standing,Transform3D.IDENTITY,foot),"capsule "+id)
	var ready=test_aim(id,foot)
	t.check(g.drops[id].is_visible_in_tree() and ready,"visible and reachable "+id+" got "+str(g.focused()))
	if not ready:return
	if photos and (id in ["mend_upper","mend_desk","clean_patrol","mend_arcade","mend_court","clean_post0","clean_post8"] or id.ends_with("ranger") or id.ends_with("hotel") or id.ends_with("_20_tackle") or id.ends_with("_21_tackle") or id.ends_with("watch")):
		var eye=foot+U*1.59
		await show_at(id,eye.lerp(p,.37),p,36.)
		shots+=1
		test_aim(id,foot)
	g.prompts=g.action_hint(id)
	t.press_key(KEY_F)
	g.timeline(1.24)
	t.check(g.owns(id) and not g.drops[id].visible,"F takes "+id)
	if not g.owns(id):return
	found[id]=kit_book.charges[id]
	if id=="mend_desk":
		g.upkeep.damage("shirt",34.)
		t.check(g.upkeep.service(id,"shirt"),"first stitch during travel")
		found[id]-=1
	else:
		# Put it back so that each remaining surface is tested without
		# removing neighbouring items or relying on an oversized bag.
		g.street.land(id,p)
		g.refresh()
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.near(id),"placed back "+id)

func run():
	await start("precincts","kit")
	kit_book=g.upkeep.kits
	g.running_tests=true;g.field_test=false
	standing=PhysicsShapeQueryParameters3D.new()
	standing.shape=g.pawn.get_child(0).shape
	standing.collision_mask=1
	standing.exclude=[g.pawn.get_rid()]
	await calendar(8,795.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	for id in kit_book.items:
		if "_ward_" in id:continue
		var pos=g.drops[id].position
		await warp(pos)
		var poses=approach_case(id)
		t.check(not poses.is_empty(),"approach "+id)
		if not poses:
			var h=g.cast(pos+.13*U,pos-U*1.7)
			print("UNREACHABLE ",id," ",pos," hit ",h.position if h else "missing")
			continue
		await examine(id,poses[0])
	for n in Wards.DISTRICTS+Fitting.Cities.IDS:
		var v=g.region.boroughs.plan_for(n) if n in Fitting.Cities.IDS else Wards.fetch(n)
		await warp(v.spot(Vector2.ZERO)+U*.086)
		var found_before=found.size()
		for lot in v.stores:
			if not Fitting.cases(lot):continue
			var pose=v.origin_pose()*v.pose(lot)
			var at=Fitting.layout(lot,true)
			walk(pose,at)
			for key in Fitting.cases(lot):
				var id=Fitting.stock_id(n,lot,key)
				var foot=g.drops[id].position+pose.basis*at.selected[key][1]
				foot.y=lot.floor+.021
				await examine(id,foot)
		t.check(found.size()>found_before,"service district "+str(n))
	t.check(found.size()==kit_book.items.size(),"all real pick-ups "+str(found.size()))
	await warp(g.START)
	t.check(g.store_game(SAVE_CASES),"store stepped charge and dispersed tools")
	kit_book.charges.mend_desk=1
	g.hp=4.
	g.restore(SAVE_CASES)
	t.check(g.hp>4. and g.owns("mend_desk"),"restore held kit after travel")
	t.check(kit_book.charges.size()==found.size(),"restore tool count")
	for id in found:
		t.check(kit_book.charges.get(id)==found[id],"same number of uses "+id)
	print("CHECKED ",found.size()," cases in ",Wards.DISTRICTS.size()+Fitting.Cities.IDS.size()," districts. Steps ",visits,". Photos ",shots)
	end()
