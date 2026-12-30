extends "res://verify_hinterlight.gd"
# Fixed views of the same loop and both of the sidings at the old yard.
const Line=preload("res://rail_plan.gd")
func compare():
	var args=OS.get_cmdline_user_args()
	stamp="bedA_" if args.has("--before") else "bedB_"
	if args.has("--hd"):
		stamp="hd_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(6)
	fast=args.has("--quick")
	if not fast:
		var depot=await stage(4.6,175.8)
		await frame("yard",depot,Vector3(0.,1.57,0.),Vector3(1.,-.173,.091),14.2,1,10,57.)
		await frame("pair",depot,Vector3(1.27,1.47,-5.62),Vector3(.27,-.135,.79),11.04,0,11,55.)
		var join=await stage(-75.,175.8)
		await frame("join",join,Vector3(.0,1.35,.115),Vector3(-1.,-.241,.022),13.05,0,13,64.)
	var west=g.region.boroughs.plan_for(21)
	for a in [
		["wild",-204,221,1.45,-.96,.034,.586,16.4,0,10,51],
		["rail",-155,203.49,1.6,.988,.014,.014,8.134,2,16,49],
		["ankle",-28.55,205.02,.715,-.59,-.51,.457,14.6,0,11,58],
		["boots",-25.3,203.52,1.65,-.804,-.88,.408,12.36,1,12,52],
		["head",-65.3,205.,1.66,-1.,-.076,.0,11.36,0,12,51],
		["mast",-133.,201.,1.57,-.345,.219,.791,11.85,1,15,53],
		["rain",-65.3,205.,1.66,-1.,-.076,.0,12.12,3,18,51],
		["winter",-65.3,205.,1.66,-1.,-.076,.0,11.36,1,24,51],
		["south",-130,178,1.66,-.141,-.036,1,12.34,0,11,58]]:
		if fast and a[0] in ["rail","mast","south"]:continue
		var p=west.spot(Vector2(a[1],a[2]))
		if p.distance_to(g.pawn.position)>10.:await stage(p.x,p.z)
		await frame(a[0],p,Vector3.UP*a[3],west.basis*Vector3(a[4],a[5],a[6]),a[7],a[8],a[9],a[10])
	for i in [1,2,6,8]:
		if fast and i!=1:continue
		var rec=Line.crossing[i]
		var r=Vector3(rec[4].x,0.,rec[4].y)
		var f=Vector3(rec[5].x,0.,rec[5].y)
		var at=await stage(rec[1].x,rec[1].y)
		await frame("cross"+str(i),at,r*(-8.8)+Vector3.UP*1.69,r-Vector3.UP*.098,15.43,0,16,53.)
		await frame("angle"+str(i),at,f*(-5.8)+Vector3.UP*5.72+r*5.44,f-r-Vector3.UP*1.091,10.3,1,9,55.)
	if fast:return
	for pair in [["bend",5469.31],["stop",9652.71],["hill",4126.92]]:
		var p=Line.at(pair[1])
		var at=await stage(p.x,p.z)
		var dir =(Line.at(pair[1]+3.)-p).normalized()
		await frame(pair[0],at,Vector3.UP*1.74+dir.cross(Vector3.UP)*1.08,dir-Vector3.UP*.046,14.76,0,15,57.)
	var port_at=await stage(4350.,1664.)
	await frame("port",port_at,Vector3(3.4,1.79,11.),Vector3(-.195,-.122,-1.),14.76,0,15,57.)
	await frame("coach",port_at,Vector3(-7.2,1.81,23.),Vector3(-.196,-.097,-1.),12.76,1,9,59.)
	var spur=await stage(4346.,1599.)
	await frame("switch",spur,Vector3(6.5,5.12,9.),Vector3(-.429,-.294,-.895),13.42,0,11,54.)
