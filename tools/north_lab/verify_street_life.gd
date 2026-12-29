extends "res://verify_hinterlight.gd"
# Same view and time either side of the street pass. No new camera spawn
# locations or content choices affect a player.
const AVENUE=[
	["north",-126.,-179.,1.67,-.673,.064,.772,13.83,0,16,57.],
	["stop",-133.5,105.8,1.687,.256,.106,-.973,16.241,0,10,58.],
	["wheels",175.,-177.,1.58,.932,.09,.36,11.12,0,11,64.],
	["wet",175.,-177.,1.58,.932,.09,.36,14.2,3,18,64.],
	["ice",175.,-177.,1.58,.932,.09,.36,12.,1,24,64.],
	["down",-325.311,-267.25,1.41,-1.543,-1.4,-.514,11.6,0,11,43.],
	["print",-205.6,-269.52,1.51,-1.21,-1.26,-.981,10.36,0,14,57.],
	["van",-58.3,-1.21,1.69,.87,.117,-.351,15.76,0,11,58.],
	["row",-98.,89.,1.676,.883,.122,-.381,12.26,0,17,61.],
	["avenue",-207.,-178.11,1.67,.856,.058,-.486,11.21,0,16,54.]]
const QUAYS=[
	["baker",85.,-151.22,1.67,-.976,.074,.384,10.207,0,11,58.],
	["school",77.43,-150.86,1.671,-.086,.106,.938,14.28,0,17,62.],
	["morning",168.,-143.,1.637,.385,.06,-.821,8.166,0,11,59.],
	["court",207.,78.25,1.61,.967,.073,-.196,10.3,0,10,57.],
	["packing",-150.4,-122.,1.72,-1.7,-.96,-2.12,12.066,0,11,58.],
	["sweep",-113.21,-248.99,1.54,-.786,-.476,.545,11.23,0,18,56.],
	["haze",-113.,-245.,1.634,.344,.052,-.994,9.27,2,17,52.],
	["long",-110.,-195.,1.65,.016,.082,-1.,11.28,0,10,57.],
	["ramp",166.433,-151.433,1.661,-.968,.063,-.064,16.33,0,18,58.],
	["pines",24.11,-203.,57.,.743,-.416,.799,12.17,0,12,55.]]

func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="detailA_" if flags.has("--before") else "detailB_"
	if flags.has("--hd"):
		stamp="hd_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(6)
	for n in [21,20]:
		var v=g.region.boroughs.plan_for(n)
		await stage(v.center.x,v.center.y)
		for a in (AVENUE if n==21 else QUAYS):
			var p=v.spot(Vector2(a[1],a[2]))
			if g.pawn.position.distance_to(p)>136.:await stage(p.x,p.z)
			await frame(a[0],p,Vector3.UP*a[3],Vector3(a[4],a[5],a[6]),a[7],a[8],a[9],a[10])
		if flags.has("--before"):continue
		var scene=g.region.boroughs.places[n]
		var marks=scene.root.get_node("StreetTraces")
		var batches=0
		var tris=0
		for m in marks.get_children():
			batches+=1
			tris+=m.mesh.surface_get_array_index_len(0)/3
		t.check(batches>32 and batches<142 and tris<16400 and tris>6100,"street detail budget "+str([n,batches,tris]))
		var shifted=scene.road_marks.get_shader_parameter("climate")
		t.check(absf(shifted.z-g.zone.shift.season)<.01 and absf(shifted.y-g.zone.shift.snow_depth)<.008,"seasonal material")
		var tally=0
		for slot in g.motor.fleet.road.mobile:
			if slot>=200:tally+=1
		t.check(tally>12,"parked cars in view district "+str(n)+" "+str(tally))
