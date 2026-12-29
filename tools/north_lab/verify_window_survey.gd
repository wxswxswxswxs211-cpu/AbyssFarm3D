extends "res://verify_daylight.gd"
# --motor in an isolated user profile with NORTH_QA_PROOF.
# --before records the baseline with the same lens and sun.
const Estates=preload("res://port_blocks.gd")
var previous=false

func season_at(day,hour,w=0):
	time_at(day,hour,w)
	for group in g.zone.find_children("*","Node3D",true,false):
		if group is Estates and group.is_processing():group._process(.8)

func compare():
	var args=OS.get_cmdline_user_args()
	previous=args.has("--before")
	stamp="bare_" if previous else "built_"
	root.size=Vector2i(1920,1080)
	await t.wait_frames(7)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await relocate(M.ORIGIN+Vector3(-166.,.037,-18.))
	season_at(11,14.23)
	await still("h_flats",M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),67.)
	var row=Estates.WINGS[1]
	var pose=Transform3D(Basis(Vector3.UP,row[3]*PI*.5),M.ORIGIN+Vector3(row[1],-.035,row[2]))
	await still("near",Vector3.ZERO,pose*Vector3(-7.57,1.659,-6.318),pose*Vector3(-9.,2.245,-4.5),66.)
	await still("entry",Vector3.ZERO,pose*Vector3(-18.22,1.71,.28),pose*Vector3(-10.5,3.57,2.67),70.)
	await still("kerb",M.ORIGIN,Vector3(-178.4,1.82,-10.),Vector3(-169.,1.3,-24.),63.)
	if not args.has("--quick"):
		await still("court",M.ORIGIN,Vector3(-189.57,1.54,-44.),Vector3(-179.3,7.55,-34.),59.)
		await still("garden",M.ORIGIN,Vector3(-180.,14.,-16.8),Vector3(-174.,.02,-20.01),55.)
		season_at(18,18.06)
		await still("sunset",M.ORIGIN,Vector3(-197.,2.1,-11.8),Vector3(-153.5,6.5,-28.),54.)
		season_at(19,13.2,3)
		g.zone.shift.wetness=.972
		g.region.weather(g)
		await still("storm",M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),67.)
		season_at(24,13.12,2)
		g.zone.shift.snow_depth=.195
		g.region.weather(g)
		for group in g.zone.find_children("*","Node3D",true,false):
			if group is Estates and group.is_processing():group._process(.8)
		await still("winter",M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),67.)
		g.zone.shift.snow_depth=0.
		season_at(11,11.7)
		await relocate(M.ORIGIN+Vector3(544.,.042,18.))
		await still("shop",M.ORIGIN,Vector3(553.2,1.63,14.26),Vector3(542.4,7.,26.),70.)
		await relocate(W.A+Vector3(70.,.105,0.))
		season_at(18,14.86)
		await still("k_west",W.A,Vector3(70.,2.11,12.749),Vector3(70.7,22.,-71.),46.)
		await still("distant",W.A,Vector3(238.,55.,92.),Vector3(48.,15.,-39.),47.)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
