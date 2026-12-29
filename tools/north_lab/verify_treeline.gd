extends "res://verify_daylight.gd"
# Fixed tree samples shared by both passes. Use a disposable --motor game.
func step_to(x,z):
	await relocate(Vector3(x,g.region.ground_at(x,z)+.08,z))
	for i in 160:
		if i>76 and g.region.herbs.queue.is_empty():break
		g.region.tick(g,1./55.)
		await process_frame
	for j in 3:await physics_frame

func subject(tag,x,z):
	var best=INF
	var point=Vector3.ZERO
	for cell in g.region.cells.values():
		var draw=cell.trees.get_node_or_null(tag)
		if draw==null:continue
		for i in draw.multimesh.instance_count:
			var pose=draw.global_transform*draw.multimesh.get_instance_transform(i)
			var d=Vector2(x,z).distance_squared_to(Vector2(pose.origin.x,pose.origin.z))
			if d<best:
				best=d;point=pose.origin
	t.check(best<125.*125.,"live sample "+tag)
	point.y=g.region.ground_at(point.x,point.z)
	print("TREE ",tag," at ",point)
	return point

func height_shot(where,at,sight,tag,angle=60.):
	var p=where+at
	p.y=g.region.ground_at(p.x,p.z)+at.y
	await still(tag,Vector3.ZERO,p,p+sight,angle)

func compare():
	var args=OS.get_cmdline_user_args()
	stamp="earlier_" if args.has("--before") else "stand_"
	root.size=Vector2i(1920,1080)
	await t.wait_frames(8)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await relocate(M.ORIGIN+Vector3(-166.,.037,-18.))
	time_at(11,14.23)
	await still("h_flats",M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),67.)
	await still("avenue",M.ORIGIN,Vector3(-182.7,1.68,-9.15),Vector3(-166.1,5.32,-12.662),55.)
	await still("walk",M.ORIGIN,Vector3(-197.,1.72,-11.8),Vector3(-153.5,2.79,-28.),54.)
	time_at(18,17.23,0)
	await still("dusk",M.ORIGIN,Vector3(-182.7,1.68,-9.15),Vector3(-166.1,5.32,-12.662),55.)
	await step_to(-1002.,191.)
	time_at(10,12.2,1)
	var pine=subject("Spruce",-1002.,191.)
	var birch=subject("Birch",-1002.,191.)
	var hazel=subject("Scrub",-1002.,191.)
	await height_shot(pine,Vector3(-1.8,1.54,2.6),Vector3(1.8,.58,-2.6),"pine")
	await height_shot(birch,Vector3(-.81,1.58,1.6),Vector3(.81,.1,-1.6),"bark")
	await height_shot(hazel,Vector3(-1.1,1.45,2.),Vector3(1.1,-.59,-2.),"hazel")
	await height_shot(hazel,Vector3(-.67,1.15,1.12),Vector3(.67,-.24,-1.12),"leaf",49.)
	await height_shot(birch,Vector3(4.,1.55,-9.),Vector3(-4.,2.54,9.),"birch")
	await height_shot(pine,Vector3(4.,1.55,-12.),Vector3(-4.,4.,12.),"fir")
	if not args.has("--quick"):
		for phase in [[0,"bud"],[1,"budlet"],[5,"full"],[14,"mature"],[17,"turn"],[20,"bare"]]:
			time_at(phase[0],13.98,1)
			g.zone.shift.snow_depth=.0
			g.zone.paint_sky();g.region.weather(g)
			await height_shot(birch,Vector3(4.,1.55,-9.),Vector3(-4.,2.54,9.),phase[1])
		for s in [[4,"spring"],[9,"summer"],[18,"autumn"],[25,"winter"]]:
			time_at(s[0],13.98,1)
			g.zone.shift.snow_depth=.24 if s[0]==25 else .0
			g.zone.paint_sky();g.region.weather(g)
			await height_shot(Vector3.ZERO,Vector3(-1001.,1.62,193.),Vector3(1.29,-.169,-1.933),s[1],65.)
			await height_shot(birch,Vector3(4.,1.55,-9.),Vector3(-4.,2.54,9.),s[1]+"_tree")
		g.zone.shift.snow_depth=0.
		await step_to(-2592.,-844.)
		time_at(14,12.77,0)
		await height_shot(Vector3.ZERO,Vector3(-2591.,1.61,-842.),Vector3(-2.6,-.19,-2.11),"west")
		await height_shot(Vector3.ZERO,Vector3(-2591.,21.,-842.),Vector3(-2.6,-.39,-2.11),"hill")
		await step_to(-3007.,-4532.)
		time_at(8,15.,1)
		await height_shot(Vector3.ZERO,Vector3(-3007.,1.64,-4532.),Vector3(.44,-.32,1.72),"ridge")
		await step_to(Farm.CENTRE.x-9.,Farm.CENTRE.z+25.)
		time_at(11,14.36)
		await still("n_orchard",Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
		time_at(3,14.36)
		await still("bloom",Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
		time_at(11,14.36)
		await still("o_farm",Farm.CENTRE,Vector3(-104.,1.736,-42.),Vector3(-92.,9.537,-73.),45.)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
