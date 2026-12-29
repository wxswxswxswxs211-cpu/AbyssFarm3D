extends "res://verify_airfield.gd"
const Shop=preload("res://stone_cellar.gd")
const A=Shop.A
const FILE="user://wheelhouse.json"
var shop

func photo():
	if not photos:return
	for i in 198:
		g.region.tick(g,1./60.)
		if not g.region.queue:break
		await process_frame
	await show_at("lot",A+Vector3(7.413,1.663,54.253),A+Vector3(.0,2.177,40.),48.)
	await show_at("door",A+Vector3(-2.785,1.79,44.36),A+Vector3(.0,1.617,40.),59.)
	await show_at("fruit",A+Vector3(-1.35,1.704,39.229),A+Vector3(.012,1.331,32.577),61.)
	await show_at("board",A+Vector3(3.26,1.823,34.516),A+Vector3(3.822,1.175,33.42),48.)
	await show_at("kitchen",A+Vector3(-3.561,1.581,31.457),A+Vector3(-3.985,1.036,30.594),56.)
	await show_at("baskets",A+Vector3(-2.849,1.628,37.683),A+Vector3(-2.807,1.048,36.468),53.)
	await show_at("yard",A+Vector3(7.673,1.834,22.144),A+Vector3(-.5,1.486,13.),49.)
	await show_at("gate",A+Vector3(-2.741,1.782,20.533),A+Vector3(0.,1.21,13.),56.)
	await show_at("down",A+Vector3(.16,1.621,14.519),A+Vector3(-.133,-.820,10.28),61.)
	await show_at("basin",A+Vector3(.522,-1.017,8.16),A+Vector3(-.181,-1.333,1.947),56.)
	await show_at("cold",A+Vector3(-2.723,-1.042,-.146),A+Vector3(-3.31,-1.413,-1.633),61.)
	await show_at("vault",A+Vector3(-.422,-1.074,-2.181),A+Vector3(.158,-1.343,8.425),59.)
	await show_at("crane",A+Vector3(14.081,1.689,54.473),A+Vector3(19.721,3.21,48.361),53.)
	await show_at("avenue",A+Vector3(48.883,2.24,59.111),A+Vector3(4.,2.3,46.129),26.)
	await calendar(16,1041)
	await show_at("fall",A+Vector3(26.14,1.491,52.919),A+Vector3(19.721,3.221,48.361),53.)
	await calendar(25,1087)
	await show_at("night",A+Vector3(8.266,1.714,51.81),A+Vector3(0.,2.123,40.),49.)
	await show_at("porch",A+Vector3(5.91,1.65,46.014),A+Vector3(2.124,1.87,41.121),51.)
	await calendar(10,842)

func stock():
	var d={}
	for key in Shop.STOCK:
		var at=Shop.STOCK[key][1]
		var support=g.cast(at+U*.026,at-U*.057)
		t.check(support and absf(at.y-support.position.y)<.02,"on counter "+key)
		var foot=at+Z*1.097
		if key.begins_with("fruit"):foot.x+=.186
		foot.y=A.y+(Shop.LO if at.y<A.y else .09)+.022
		t.head(foot,.0,.0)
		var dir=g.eye().direction_to(at+U*g.drop_height(key)*.44)
		t.head(foot,atan2(-dir.x,-dir.z),asin(dir.y))
		t.check(g.focused()==key and g.near(key),"in reach "+key+" got "+str(g.focused()))
		if g.focused()!=key:continue
		g.prompts=g.action_hint(key);t.press_key(KEY_F);g.timeline(1.277)
		t.check(g.owns(key),"stocked from "+key)
	g.pawn.position=A+Vector3(.0,Shop.LO+.012,4.262)
	t.check(g.store_game(FILE),"cellar save")
	d=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var old=d.duplicate(true)
	old.wayside=2
	for batch in preload("res://wayside.gd").POSTS.slice(2):
		for key in batch:
			old.items.erase(key);old.scene.drops.erase(key)
			old.opened.erase(key);old.loads.erase(key)
			old.wild.ages.erase(key);old.wild.clocks.erase(key)
			for i in old.quick.size():
				if old.quick[i]==key:old.quick[i]=""
	old.active=""
	t.check(g.street.valid(old) and g.street.valid(old),"P4F28 in-memory upgrade")
	for key in Shop.STOCK:t.check(old.items[key]=="world","previous receives "+key)
	var previous=g.pawn.position
	await warp(g.START)
	t.check(not shop.p and not shop.bench(Shop.SEATS[0]+Z),"leave market")
	g.hp=3;g.restore(FILE)
	t.check(g.hp==d.hp and g.pawn.position.distance_to(previous)<.01 and is_instance_valid(shop.p),"return below ground")
	t.check(g.region.covered(g.pawn.position),"covered at load")
	for key in Shop.STOCK:t.check(g.owns(key),"no duplicate "+key)

func stroll():
	await physics_frame
	arrive(A+Vector3(0.,.056,47.24))
	walk_to(A+Vector3(0.,.115,42.2),"front steps",.143)
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"dry porch")
	walk_to(A+Vector3(.0,.115,32.7),"shop aisle")
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"inside")
	walk_to(A+Vector3(.0,.042,19.266),"loading bay",.13)
	t.check(not g.region.covered(g.pawn.position) and not g.life.enclosed(),"open yard")
	walk_to(A+Vector3(.0,.042,14.891),"portal")
	t.check(g.region.covered(g.pawn.position),"canopy")
	walk_to(A+Vector3(.0,Shop.LO+.016,7.317),"descent",.191)
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"under the arch")
	walk_to(A+Vector3(.0,Shop.LO+.017,-1.687),"back of vault",.154)
	walk_to(A+Vector3(.0,Shop.LO+.017,8.7),"return under arch")
	walk_to(A+Vector3(.0,.037,16.819),"ascent",.192)
	t.check(not g.region.covered(g.pawn.position),"open again")
	arrive(A+Vector3(.0,.037,-13.765))
	walk_to(A+Vector3(.0,.037,6.562),"on top",.092)
	t.check(not g.region.covered(g.pawn.position) and not g.life.enclosed(),"rain on roof surface")
	var down=g.cast(g.pawn.position+U*.88,g.pawn.position-U*.86)
	t.check(down and absf(down.position.y-A.y)<.079,"no hole on roof")

func seat_test():
	for index in Shop.SEATS.size():
		var spot=Shop.SEATS[index]
		t.head(spot+Vector3(.0,-.472,1.097),.0,-.792)
		t.check(g.rest_seat.target(g) and g.rest_seat.point.distance_to(spot)<.038,"bench "+str(index))
		g.rest_seat.enter(g)
		t.check(g.rest_seat.sitting and g.rest_seat.at_farm,"sit down "+str(index))
		g.energy=30.;g.rest_seat.tick(g,.61)
		t.check(g.energy>30.,"rested "+str(index))
		g.rest_seat.leave(g)

func run():
	await start("cellar","court")
	g.running_tests=true
	await calendar(11,820);air.set_weather(g,0,true)
	await warp(A+Vector3(.0,.059,44.3))
	shop=g.region.valley.shop
	t.check(is_instance_valid(shop.p),"stream")
	t.check(shop.soil.get_meta("north_finish")=="thresh" and shop.cold.get_meta("north_finish")=="limestone","yard and carved relief")
	shop.season(3);t.check(not shop.shoots.visible,"winter vines")
	shop.season(1);t.check(shop.shoots.visible,"summer vines")
	await photo()
	g.pawn.show();g.cam.fov=74.
	await stroll()
	seat_test()
	await stock()
	end()
