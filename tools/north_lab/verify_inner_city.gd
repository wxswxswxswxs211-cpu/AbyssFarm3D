extends "res://verify_hinterlight.gd"
# Reuse the same weather, lens, clock and pedestrian eye height on both runs.
const WEST_VIEWS=[
	["civic",70.,6.,1.69,-.531,.091,-.821,14.267,0,11,61.],
	["westsky",-307.,145.,83.,.88,-.389,-.441,11.21,0,11,56.],
	["sun",-237.,-178.,1.665,.311,.113,.941,15.57,0,11,63.],
	["hill",-.31,-93.2,2.08,-1.,.055,-.061,14.37,1,17,52.],
	["westcourt",-282.,-133.39,44.,.761,-.542,.421,11.361,0,16,64.],
	["lane",-131.,85.,1.621,.48,.097,-.94,11.241,0,11,63.],
	["ridge",237.,-177.,1.633,-.953,.131,.352,19.86,0,11,56.],
	["parks",-132.,-13.,1.67,-.187,.072,-.993,12.31,1,24,58.]]
const PORT_VIEWS=[
	["air",329.,-256.,137.,-.868,-.537,.59,14.99,0,11,56.],
	["pines",24.11,-203.,57.,.743,-.416,.799,12.17,0,12,55.],
	["port",165.,-24.,1.689,.228,.151,-.961,14.121,0,18,55.],
	["cove",-110.,-77.,1.654,.976,.146,-.174,12.31,0,11,63.],
	["rim",161.,83.,1.708,-.188,.094,.971,10.12,1,14,58.],
	["quays",175.,.1,1.71,-.917,.066,-.149,12.196,0,11,58.],
	["courts",214.,73.,1.667,.988,.112,-.141,15.76,0,11,61.],
	["shops",105.,-12.,1.642,-.891,.089,-.571,19.9,1,12,53.]]
func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="cityA_" if flags.has("--before") else "cityB_"
	if flags.has("--hd"):
		stamp="hd_"+stamp
		root.size=Vector2i(1920,1080)
		await t.wait_frames(6)
	for district in 2:
		var start=W.A if not district else M.ORIGIN
		await stage(start.x,start.z)
		for a in (WEST_VIEWS if not district else PORT_VIEWS):
			var p=start+Vector3(a[1],.0,a[2])
			p.y=g.region.ground_at(p.x,p.z)
			await frame(a[0],p,Vector3.UP*a[3],Vector3(a[4],a[5],a[6]),a[7],a[8],a[9],a[10])

		if flags.has("--before"):continue
		var v=g.region.boroughs.plan_for(20 if district else 21)
		for lot in v.stores:
			var street=v.spot(lot.entry+lot.front*(11.58 if lot.type!="hardware" else 8.38)+Vector2(-lot.front.y,lot.front.x)*4.67)
			var entry=v.spot(lot.entry)
			var ray=entry+Vector3.UP*4.38-street-Vector3.UP*1.645
			await frame(lot.type,street,Vector3.UP*1.645,ray,15.56 if lot.q==3 else 10.632,0,12,64.)
		if district:
			await frame("courtSun",v.spot(Vector2(204.,76.5)),U*1.63,Vector3(.944,.105,-.309),11.375,0,10,56.)
			await frame("slope",v.spot(Vector2(92.,-151.33)),U*1.68,Vector3(.971,.113,-.301),9.311,0,17,54.)
			await frame("visit",v.spot(Vector2(85.,-151.22)),U*1.67,Vector3(-.976,.074,.384),19.164,0,8,56.)
		else:
			await frame("forest",v.spot(Vector2(-131.94,-56.81)),U*1.671,Vector3(.317,.142,-.919),11.612,1,23,58.)
