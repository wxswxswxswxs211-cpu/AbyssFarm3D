extends "res://verify_country.gd"
# Fixed player-height and close-up camera studies of the seasonal vegetation.
func stand(x,z):
	g.pawn.position=Vector3(x,g.region.ground_at(x,z)+.08,z)
	g.kit.previous=g.pawn.position
	g.region.ensure(g)
	for i in 159:
		if i>=77 and g.region.herbs.queue.is_empty():break
		g.region.tick(g,1./55.)
		await process_frame
	for j in 3:await physics_frame

func spot(x,z,h,target,key,fov=65.):
	var delta=g.region.ground_at(x,z)-Atlas.height(x,z)
	await print_at(x,z,h+delta,target,key,fov)

func nearest(tag,x,z):
	var best=INF
	var point=Vector3.ZERO
	for cell in g.region.cells.values():
		var m=cell.trees.get_node_or_null(tag)
		if m==null:continue
		for i in m.multimesh.instance_count:
			var pose=m.global_transform*m.multimesh.get_instance_transform(i)
			var distance=Vector2(x,z).distance_squared_to(Vector2(pose.origin.x,pose.origin.z))
			if distance<best:
				best=distance
				point=pose.origin
	t.check(best<125.*125.,"local sample "+tag)
	point.y=g.region.ground_at(point.x,point.z)
	print(tag," at ",point)
	return point

func meadow_view(x,z,habitat,tag):
	var eye=Vector2(x,z)
	var closest=INF
	var at=Vector3.ZERO
	for draw in g.region.herbs.samples.values():
		if draw==null:continue
		var mm=draw.multimesh
		for i in mm.instance_count:
			var shade=mm.get_instance_custom_data(i)
			if roundi(3.*shade.a)!=habitat or shade.b<.936:continue
			var spot_=draw.position+mm.get_instance_transform(i).origin
			var sq=Vector2(spot_.x,spot_.z).distance_squared_to(eye)
			if sq<closest:closest=sq;at=spot_
	t.check(closest<35.*35.,"blooming "+tag)
	if closest<35.*35.:await spot(at.x-.59,at.z+.85,.763,Vector3(.59,-.378,-.85),tag,55.)

func trip():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--coast"):quit(1);return
	prefix="raw_" if flags.has("--before") else "wood_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	await stand(-1112.,30.)
	season_at(10,798.,1)
	await spot(-1112.,30.,1.65,Vector3(-1.21,-.24,.54),"field")
	await spot(-1112.,30.,1.46,Vector3(-1.21,-1.65,.54),"soil")
	await meadow_view(-1112.,30.,0,"daisy")
	await meadow_view(-1112.,30.,2,"heath")
	await spot(-1112.,15.,1.67,Vector3(-1.78,.04,.87),"track")
	await stand(-1002.,191.)
	season_at(10,733.,1)
	var conifer=nearest("Spruce",-1002.,191.)
	var birch=nearest("Birch",-1002.,191.)
	var bush=nearest("Scrub",-1002.,191.)
	var rock=nearest("Granite",-1002.,191.)
	await spot(conifer.x-1.8,conifer.z+2.6,1.54,Vector3(1.8,.58,-2.6),"pine")
	await spot(birch.x-.81,birch.z+1.6,1.58,Vector3(.81,.1,-1.6),"bark")
	await spot(bush.x-1.1,bush.z+2.,1.45,Vector3(1.1,-.59,-2.),"scrub")
	await spot(rock.x-.83,rock.z+1.11,.84,Vector3(.83,-.56,-1.11),"stone")
	for s in [[4,"spring"],[9,"summer"],[18,"autumn"],[25,"winter"]]:
		season_at(s[0],839.,1)
		await spot(-1001.,193.,1.62,Vector3(1.29,-.169,-1.933),s[1])
		await spot(birch.x+4.,birch.z-9.,1.55,Vector3(-4.,2.54,9.),s[1]+"_tree")
	season_at(14,991.,1)
	await spot(-999.,203.,1.63,Vector3(-1.871,-.16,-.6),"evening")
	await stand(Atlas.shore(2240.)-21.,2240.)
	season_at(9,810.,1)
	await spot(Atlas.shore(2240.)-18.,2240.,1.57,Vector3(.91,-.36,.99),"sea")
	await meadow_view(Atlas.shore(2240.)-22.,2240.,3,"marsh")
	await stand(-2592.,-844.)
	season_at(14,766.,0)
	await spot(-2591.,-842.,1.61,Vector3(-2.6,-.19,-2.11),"west")
	season_at(8,905.,1)
	await stand(-3007.,-4532.)
	await spot(-3007.,-4532.,1.64,Vector3(.44,-.32,1.72),"ridge")
	await stand(1.2,-77.)
	season_at(10,819.,1)
	await spot(1.2,-77.,1.65,Vector3(-1.81,-.01,-.74),"pocket")
	await spot(4.,-114.,1.74,Vector3(1.5,-.08,-4.8),"local")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
