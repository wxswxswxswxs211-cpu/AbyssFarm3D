extends "res://verify_field_route.gd"
const Line=preload("res://fireline.gd")
const Store=preload("res://aero_store.gd")
const SAVE="user://hangar_right.json"
var f
var count=0
var place=Store.CENTRE

func arms(key):
	if not g.kit.select(key):
		t.check(false,"select "+key);return
	f.tick(.9);f.stop()
	var start=Vector3(2950.,4.058,736.9)
	t.head(start,0.,-.036)
	fp=grip(g.hand_view)
	field=grip(g.actor)
	for left in [false,true]:
		if g.left_hand!=left:g.change_hand()
		for stance in 3:
			g.play.posture(stance,true)
			for pitch in [-.44,.0,.38]:
				g.pitch=pitch
				await frame()
				var tag=key+" "+str(left)+" "+str(stance)+" "+str(pitch)
				t.check(field.posed and field.last_model.is_finite() and field.primary_error<.012 and field.support_error<.012,"TP "+tag+" "+str([field.primary_error,field.support_error]))
				t.check(fp.posed and fp.last_model.is_finite() and fp.primary_error<.012 and fp.support_error<.012,"FP "+tag+" "+str([fp.primary_error,fp.support_error]))
		g.play.posture(0,true)
		g.pitch=-.086
		for action in ["inspect","reload"]:
			if action=="inspect":f.inspect_weapon()
			else:f.reload(false)
			t.check(f.mode==action,key+" "+action+" armed")
			for i in 15:
				f.tick(f.duration*.062)
				await frame(.061)
				var tag=key+" "+str(left)+" "+action+" "+str(i)
				t.check(fp.posed and field.posed and maxf(fp.primary_error,field.primary_error)<.012 and maxf(fp.support_error,field.support_error)<.012,"arm "+tag+" "+str([fp.primary_error,field.primary_error,fp.support_error,field.support_error]))
			f.stop()
	g.change_hand()
	f.reload(false);f.tick(4.)
	var a=f.ammo[2].precision[key]
	var full=a.rounds
	t.check(full>0,"has ammunition "+key)
	t.head(place+Vector3(0.,.059,-6.075),0.,-.018)
	var right=InputEventMouseButton.new()
	right.button_index=MOUSE_BUTTON_RIGHT;right.pressed=true
	f.input(right)
	f.fire()
	t.check(f.clearance.blocked and not f.ads and a.rounds==full and not f.live,"solid wall blocks sight and round "+key)
	t.head(start,0.,-.036)
	await frame(.72)
	t.check(f.ads and not f.clearance.blocked,"recover sight "+key)
	f.fire()
	t.check(a.rounds==full-1 and f.live.size()==1,"clear round "+key)
	f.live.clear();f.stop()
	await frame()
func inspect_store():
	var cl=g.region.arsenal.p
	t.check(is_instance_valid(cl),"stream building")
	if not cl:return
	# Test a straight route from the truck apron to the far wall.
	var dry=0
	for i in 33:
		var at=place+Vector3(0.,0.,9.83-.5*i)
		if g.region.covered(at+U):dry+=1
		t.check(g.region.covered(at+U)==Store.DRY.has_point(Vector2(at.x,at.z)),"shelter "+str(i))
		var floor=g.cast(at+U*.25,at-U*.34)
		t.check(floor and absf(floor.position.y-place.y)<.12 and floor.normal.y>.85,"walkway "+str(i))
	for y in [.26,.91,1.79]:
		t.check(not g.cast(place+Vector3(0,y,11),place+Vector3(0,y,-6.2)),"access from apron "+str(y))
	t.check(dry in [26,27],"rain restricted to outside")
	await show_at("doors",place+Vector3(9.14,1.68,21.69),place+Vector3(1.,2.49,6.),49.)
	await show_at("floor",place+Vector3(.45,1.581,6.38),place+Vector3(-.48,1.32,-4.299),65.)
	for key in Line.RIG:
		var o=Line.post(key)
		await show_at(key,o+Vector3(-.27,1.63,1.16),o+Vector3(0.,.942,-.057),53.)
		t.check(not g.drops[key].find_child("Mag1",true,false).visible,"empty on shelf "+key)
		var bench=g.cast(o+U*1.3,o+U*.48)
		t.check(bench and absf(bench.position.y-o.y-.796)<.013,"support "+key)
	g.pawn.show();g.cam.fov=76.
	for key in Line.RIG:
		for id in Line.loc(key):
			var p=g.drops[id].position
			var camera=Vector3(p.x,4.067,Line.post(key).z+1.046)
			t.head(camera,0.,-.69)
			var v=g.eye().direction_to(p+U*g.drop_height(id)*.5)
			t.head(camera,atan2(-v.x,-v.z),asin(v.y))
			var focus=g.focused()
			var reach=g.near(id)
			var grabbed=reach and focus==id and g.take(id)
			t.check(grabbed and g.owns(id),"pickup "+id+" "+str([focus,reach,grabbed]))
			if grabbed:count+=1
	if count!=12:return
	for key in Line.RIG:
		await arms(key)
	t.check(g.move_item("awm","back1") and g.move_item("barrett","back2"),"both long rifles sling")
	g.kit.select("eagle");f.stop()
	g.first=false;g.cam.fov=55.;g.camera_tick(.71)
	await picture("slings")
	for k in ["awm","barrett"]:
		var back=g.kit.back[g.kit.BACK_ITEMS.find(k)]
		t.check(back.visible and back.find_child("Mag1",true,false).visible,"loaded and slung "+k)
	t.check(g.store_game(SAVE),"store inside depot")
	var hp=g.hp;g.hp=18
	await warp(g.START)
	t.check(not is_instance_valid(cl),"free on return to town")
	g.restore(SAVE)
	t.check(g.hp==hp and g.owns("eagle") and g.owns("barrett") and not g.drops.awm.visible and g.slots.awm=="back1" and g.region.covered(g.pawn.position),"supply and roof reload together")
	t.check(g.region.arsenal.rows.size()==3,"exactly three stations after restream")
func run():
	await start("reserve","stores")
	g.running_tests=true;f=g.guns
	await calendar(11,855)
	air.set_weather(g,0,true)
	await warp(Store.DOOR)
	g.zone.paint_sky()
	await inspect_store()
	end()
