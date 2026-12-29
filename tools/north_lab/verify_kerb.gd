extends "res://verify_field_route.gd"
const Space=preload("res://surface_space.gd")
const FILE="user://kerb.json"

func dimensions(id):
	var prop=g.drops[id]
	return prop.global_transform*Space.Poses.raw(g,prop)

func here(id,at,yaw):
	g.pawn.position=at;g.yaw=yaw;g.pitch=-1.
	await equip(id)
	g.pawn.rotation.y=yaw
	await frame()

func loose(id,at,yaw,land):
	await here(id,at,yaw)
	var total=g.encounter.noise.count
	t.check(g.street.drop_active() and not g.owns(id),"release "+id+" "+str(at))
	var b=dimensions(id)
	t.check(g.near(id) and g.encounter.noise.count==total+1,"single reachable drop "+id)
	t.check(absf(b.position.y-land-.003)<.002,"underside "+id+" "+str(b))
	for ledge in g.zone.curbs:
		if ledge.intersects(b):
			t.check(false,"inside "+str(ledge)+" "+id)
			return
	if land>.04:
		var top=g.cast(b.get_center()+U*.36,b.get_center()-U*.4,[],Space.SUPPORT)
		t.check(top and top.collider.collision_layer==Space.LEDGE,"supported by the concrete "+id)
	if id=="can_a" and at==g.START:
		t.check(g.store_game(FILE),"save without changing placement sound")
		var bytes=FileAccess.get_file_as_bytes(FILE)
		g.restore(FILE)
		t.check(FileAccess.get_file_as_bytes(FILE)==bytes and dimensions(id).is_equal_approx(b),"round trip")
	t.check(g.take(id),"recover "+id)

func direct():
	var feet=Vector3(1.231,.01,9.36)
	await here("can_b",feet,0.)
	var v=g.placing
	for z in [8.41,8.5]:
		var target=Vector3(feet.x,.1005,z)
		t.head(feet,0.,asin(g.eye().direction_to(target).y))
		if not v.pending():t.check(v.begin(g),"begin")
		v.update(g)
		print("TARGET ",z," ",v.reason," ",v.space.hit_point)
		if z<8.5:
			t.check(v.reason!="" and not v.confirm(g) and g.owns("can_b"),"unsupported edge rejected")
		else:
			t.check(not v.reason and v.confirm(g),"can fits side to side")
			t.check(absf(dimensions("can_b").position.y-.1005-Space.MARGIN)<.001 and g.take("can_b"),"P clears the ledge")

func run():
	if FileAccess.file_exists(FILE):quit(2);return
	await start("kerb","ledge")
	g.running_tests=true;g.pawn.show()
	await warp(g.START)
	var count=0
	for edge in g.zone.curbs:
		var p=edge.get_center()
		var floor_hit=g.cast(p+U*.19,p-U*.43)
		var prop=g.cast(p+U*.19,p-U*.43,[],Space.LEDGE)
		var first=g.cast(p+U*.19,p-U*.43,[],Space.SUPPORT)
		if first and first.collider!=prop.collider:print("OCCUPIED ",p," ",first.collider.get_path()," ",first.position," ",first.collider.get_meta_list()," ", first.collider.get_parent().get_meta_list())
		t.check(first and (first.collider==prop.collider or (floor_hit and first.collider==floor_hit.collider and first.position.y>=prop.position.y)),"higher obstruction wins "+str(p))
		if prop and prop.collider.collision_layer==Space.LEDGE:
			count+=1
			t.check(absf(prop.position.y-edge.end.y)<.001 and prop.collider.collision_mask==0 and (not floor_hit or floor_hit.collider!=prop.collider),"isolated support "+str(p))
	t.check(count==32,"both rows at the store "+str(count))
	await loose("can_a",g.START,0.,.1005)
	await loose("glass",Vector3(1.8,.04,15.03),PI,.1005)
	await loose("can_c",Vector3(2.41,.04,9.19),0.,0.)
	for weapon in ["sling1","awm","barrett"]:
		await loose(weapon,g.START,0.,0.)
	await loose("can_a",Vector3(1.5,.04,9.56),0.,0.)
	await loose("lug_service",g.START,0.,0.)
	await loose("lug_quay",Vector3(1.8,.04,15.11),PI,.0)
	await direct()
	end()
