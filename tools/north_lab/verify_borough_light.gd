extends "res://verify_hinterlight.gd"
const V=preload("res://borough_plan.gd")
const SHOTS={
	23:[
		["delivery",-1401.,3648.,1.61,-.137,-.087,.912,13.44,0,11,61.],
		["notice",-1395.,3673.,1.674,-.474,-.12,-.903,14.27,0,11,56.],
		["hothouse",-1474.,3647.,1.665,-.365,-.038,.804,11.047,0,11,58.],
		["viaduct",-1380.,3664.,78.,.32,-.62,.75,11.84,0,18,56.],
		["oldroad",-1432.,3681.2,1.65,1.,.083,-.136,15.21,0,18,55.],
		["bake",-1408.,3677.,1.61,6.,1.,-9.,10.31,0,11,58.],
		["bakenight",-1408.,3677.,1.61,6.,1.,-9.,20.42,1,11,58.],
		["linden",-1358.,3610.,1.67,-16.,.371,1.74,12.45,1,11,54.]],
	24:[["cedar",4252.,-2279.,82.,-.69,-.712,.665,12.26,0,18,55.]],
	25:[["yards",3450.,3809.,111.,-1.12,-1.029,-.341,9.76,0,15,57.],
		["snow",3404.,3758.,1.69,-1.16,.108,.084,12.62,2,24,55.]],
	26:[["stone",-6389.,-1790.,56.,.475,-.512,-.747,10.32,1,14,52.]],
	27:[["yard",-4752.,4011.7,1.619,-.903,.056,-.202,11.4,0,11,53.],["bridge",-4743.,4023.,1.57,1.,.063,-.077,12.84,0,11,49.]],
	28:[["grove",-6353.,2607.,1.683,.756,.059,.277,8.94,0,18,58.]],
	29:[["timber",499.,-3172.,1.674,.737,.139,-.401,14.65,0,18,56.]],
	30:[["fishing",5172.,4815.,49.,.497,-.493,-.656,16.65,1,11,59.]]}

func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="wardA_" if flags.has("--before") else "wardI_"
	if flags.has("--hd"):
		stamp="hd_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(5)
	if flags.has("--desk"):
		var v=V.fetch(23)
		var at=await stage(v.center.x,v.center.y)
		var lot=v.stores[0]
		var house=g.region.boroughs.places[23].rooms[lot.type]
		var frame_ref=v.origin_pose()*v.pose(lot)
		var q=preload("res://borough_fittings.gd").counter(lot)
		t.check(lot.type=="bakery" and not house.find_children("prop_fridge*","",true,false),"no rear display in the bakery")
		for x in [3.806,4.741,5.556,6.013]:
			var ray=g.cast(frame_ref*Vector3(x,1.293,-2.725),frame_ref*Vector3(x,1.293,-5.511))
			t.check(ray and (frame_ref.affine_inverse()*ray.position).z< -4.713,"wall is first hit behind till "+str(x))
		await frame("near_bakery23",frame_ref*(q+Vector3(.364,.627,2.33)),Vector3.ZERO,frame_ref.basis*Vector3(.165,-.28,-1.),14.93,0,11,52.,true)
		await frame("rear",frame_ref*Vector3(2.841,1.516,-1.197),Vector3.ZERO,frame_ref.basis*Vector3(.519,-.102,-1.),14.93,0,11,65.,true)
		at=Vector3(-1401.,g.region.ground_at(-1401.,3648.)+.086,3648.)
		await frame("delivery",at,Vector3.UP*1.61,Vector3(-.137,-.087,.912),13.44,0,11,61.)
		return
	for n in SHOTS:
		if flags.has("--quick") and n not in [23,27]:continue
		var v=V.fetch(n)
		var at=await stage(v.center.x,v.center.y)
		for row in SHOTS[n]:
			at=Vector3(row[1],g.region.ground_at(row[1],row[2])+.086,row[2])
			await frame(row[0],at,Vector3.UP*row[3],Vector3(row[4],row[5],row[6]),row[7],row[8],row[9],row[10])
		if flags.has("--before"):continue
		if g.region.boroughs.places.has(n):
			var m=g.region.boroughs.places[n].root.get_node("StreetFurniture")
			if m.has_meta("yard_detail"):print("COURT ",n," ",m.get_meta("yard_detail"))
		for lot in v.stores:
			if flags.has("--quick") and lot.type not in ["bakery","market","pharmacy"]:continue
			if lot.type not in ["bakery","market","hotel","pharmacy","workshop","canteen","fish","ranger","post","aid","grocer","watch","hardware","farm","fruit"]:continue
			var view=v.origin_pose()*v.pose(lot)
			var side=1. if lot.seed%3==1 else -1.
			var p=view*Vector3(.128,1.611,lot.dim.y*.5-1.681)
			var direction=view.basis*Vector3(.484*side,-.127,-1.)
			await frame(lot.type+str(n),p,Vector3.ZERO,direction,13.27,0,13,65.,true)

			if n==23 or (n==25 and lot.type in ["workshop","grocer","aid"]) or n==28 and lot.type=="fruit":
				var left=Vector3(.561*side,1.527,lot.dim.y*.5-2.338)
				var right=Vector3(-.684*side,-.101,-.908)
				await frame("other_"+lot.type+str(n),view*left,Vector3.ZERO,view.basis*right,14.32,0,11,62.,true)
			if n==23 and lot.type in ["bakery","pharmacy","hotel","market"]:
				var look=preload("res://borough_fittings.gd").counter(lot)+Vector3(.364*side,.627,2.33)
				await frame("near_"+lot.type+str(n),view*look,Vector3.ZERO,view.basis*Vector3(.165*side,-.28,-1.),14.93,0,11,52.,true)
