extends "res://verify_treeline.gd"
# Compare the same eye height, climate, lens and location across builds.
const Land81=preload("res://coast_plan.gd")

func find_stand(where:Vector2,kind:int):
	var best=INF
	var location=Vector3.ZERO
	for draw in g.region.herbs.samples.values():
		if draw==null:continue
		var mm=draw.multimesh
		for j in mm.instance_count:
			var ink=mm.get_instance_custom_data(j)
			if roundi(ink.a*3.)!=kind or ink.b<.97:continue
			var pos=draw.position+mm.get_instance_transform(j).origin
			var gap=Vector2(pos.x,pos.z).distance_squared_to(where)
			if gap<best:
				best=gap;location=pos
	print("POSE ",where," type ",kind," origin ",location)
	t.check(best<42.*42.,"nearby specimen "+str(kind))
	return location

func look(tag:String,spot:Vector3):
	if spot==Vector3.ZERO:return
	var eye=spot+Vector3(.41,.597,.537)
	await still(tag,Vector3.ZERO,eye,spot+Vector3.UP*.303,52.)

func compare():
	var flags=OS.get_cmdline_user_args()
	stamp="sod_" if flags.has("--before") else "reeds_"
	root.size=Vector2i(1920,1080)
	await t.wait_frames(8)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await step_to(M.ORIGIN.x-183.,M.ORIGIN.z-12.)
	time_at(11,14.23)
	await still("h_flats",M.ORIGIN,Vector3(-182.7,1.68,-9.15),Vector3(-166.1,5.32,-12.662),55.)
	await still("walk",M.ORIGIN,Vector3(-197.,1.72,-11.8),Vector3(-153.5,2.79,-28.),54.)
	await still("gutter",M.ORIGIN,Vector3(-199.,.65,-9.46),Vector3(-191.,.28,-12.44),52.)
	await still("path",M.ORIGIN,Vector3(-195.,1.65,-9.19),Vector3(-198.,.68,-24.41),49.)
	await step_to(-1112.,30.)
	time_at(10,12.2,1)
	await height_shot(Vector3.ZERO,Vector3(-1112.,1.65,30.),Vector3(-1.21,-.24,.54),"k_west")
	await height_shot(Vector3.ZERO,Vector3(-1112.,1.46,30.),Vector3(-1.21,-1.65,.54),"soil")
	var stem=find_stand(Vector2(-1112.,30.),0)
	await look("daisy",stem)
	if not flags.has("--before"):
		await still("clover",stem,Vector3(.173,.55,-.439),Vector3(.046,.285,.032),39.)
		await still("bells",stem,Vector3(-.312,.481,-.423),Vector3(.001,.255,.021),45.)
	await look("tall",find_stand(Vector2(-1112.,30.),1))
	await look("heath",find_stand(Vector2(-1112.,30.),2))
	await step_to(-1002.,191.)
	time_at(10,12.2,1)
	var hazel=subject("Scrub",-1002.,191.)
	await height_shot(hazel,Vector3(-.67,1.15,1.12),Vector3(.67,-.24,-1.12),"leaf",49.)
	await height_shot(Vector3.ZERO,Vector3(-1001.,1.62,193.),Vector3(1.29,-.169,-1.933),"sun",65.)
	await step_to(Farm.CENTRE.x-9.,Farm.CENTRE.z+25.)
	time_at(11,14.36)
	await still("n_orchard",Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
	await still("tracks",Farm.CENTRE,Vector3(-9.12,.96,26.227),Vector3(-18.1,.32,26.224),51.)
	if not flags.has("--quick"):
		for state in [[3,"spring"],[18,"autumn"],[25,"winter"]]:
			time_at(state[0],14.36)
			g.zone.shift.snow_depth=.22 if state[0]==25 else .0
			g.zone.paint_sky();g.region.weather(g)
			await still(state[1],Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
		g.zone.shift.snow_depth=0.
		await step_to(Farm.CENTRE.x+9.,Farm.CENTRE.z+15.)
		time_at(10,13.54,1)
		await still("paddy",Farm.CENTRE,Vector3(9.02,1.58,-20.3),Vector3(22.,1.27,-27.27),53.)
		await still("poppies",Farm.CENTRE,Vector3(21.81,1.65,17.69),Vector3(25.12,.86,18.2),49.)
		var shore_x=Land81.shore(2240.)-28.
		await step_to(shore_x,2240.)
		time_at(9,16.2,1)
		await look("shore",find_stand(Vector2(shore_x,2240.),3))
		await height_shot(Vector3.ZERO,Vector3(shore_x,1.55,2240.),Vector3(.451,-.247,-1.634),"estuary",52.)
		await step_to(-1112.,30.)
		for state in [[1,"sprout",0.],[5,"green",0.],[15,"straw",0.],[18,"gold",0.],[24,"frost",.046],[25,"blanket",.255]]:
			time_at(state[0],14.2,0);g.zone.shift.snow_depth=state[2];g.zone.paint_sky();g.region.weather(g)
			await height_shot(Vector3.ZERO,Vector3(-1112.,1.19,30.),Vector3(-1.21,-.32,.54),state[1])
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
