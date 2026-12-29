extends "res://verify_frontage.gd"
# The same lens and world-space points are used by both versions.
func pose(at:Vector3,look:Vector3,key:String,female:bool,position=Vector3(93.359,.03,-26.672),yaw=.3):
	g.female=female
	g.identity.fitted=false
	g.actor_change()
	g.pawn.position=M.ORIGIN+position
	g.pawn.rotation.y=yaw
	g.first=false;g.pawn.show();g.actor.show();g.body_shadow.sync(g)
	g.anim.play("idle",0);g.anim.advance(.1);g.anim.pause()
	g.cam.fov=61.;g.cam.look_at_from_position(M.ORIGIN+at,M.ORIGIN+look)
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	t.check(img.save_jpg(ProjectSettings.globalize_path("res://../proof/"+prefix+key+".jpg"),.97)==OK,key)
# Classify each 5 cm interval at eye level. A lane, a glazed bay, a
# door and an opaque pier are measured separately. Benches are in front
# of the survey strip, foliage and awning lights are above it.
func survey(before):
	var bins=[0,0,0,0]
	var longest=[0,0,0,0]
	var visited=[]
	var last=-1
	var length=0
	var start=M.DOORS[0].x
	var count=roundi((M.DOORS[1].x-start)*20.)
	for i in count:
		var from=M.ORIGIN+Vector3(start+(i+.5)*.05,1.62,-20.431)
		var hit=g.cast(from,from-Vector3.BACK*2.3)
		var bucket=0
		if hit:
			var ob=hit.collider
			var is_leaf=ob in port.leaves or ob.has_meta("market_index")
			bucket=2 if is_leaf else 1 if ob.get_meta("surface","")=="glass" else 3
			if is_leaf and ob not in visited:visited.append(ob)
		length=length+1 if last==bucket else 1
		last=bucket
		longest[bucket]=maxi(length,longest[bucket]);bins[bucket]+=1
	print("SURVEY steps of 5cm | gap glass door wall | total ",bins," max ",longest," leaves ",visited.size())
	t.check(count==1140 and bins[0]+bins[1]+bins[2]+bins[3]==count,"57 m street transect")
	t.check(visited.size()==(2 if before else 4),"ground-floor commercial entrances")
	t.check(longest[0]>=774 if before else longest[0]<=118,"longest open gap")
	if before:return
	t.check(bins[1]>495 and longest[3]<=49,"glazed frontage and no long blind wall")
	var upper=port.root.get_node("PortApartments").find_child("URBAN_6_Upper",false,false)
	t.check(upper and upper.mesh.get_surface_count()==1 and upper.mesh.surface_get_array_index_len(0)>240,"original urban upper storeys")
	if upper:
		# The imported buffer retains the discarded storey's vertices.
		# Only indexed triangles are drawn. Check the actual seam.
		var arrays=upper.mesh.surface_get_arrays(0)
		var verts=arrays[Mesh.ARRAY_VERTEX]
		var indices=arrays[Mesh.ARRAY_INDEX]
		var visible=AABB(upper.transform*verts[indices[0]],Vector3.ZERO)
		for index in indices:visible=visible.expand(upper.transform*verts[index])
		print("URBAN #14A ",visible)
		t.check(absf(visible.position.y-3.965)<.01 and absf(visible.get_center().x-84.)<.33,"upper floor meets new slab")

func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	var before=OS.get_cmdline_user_args().has("--before")
	prefix="old_" if before else "new_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	g.pawn.position=M.ORIGIN+Vector3(91.,.02,-18.)
	g.region.ensure(g)
	await t.wait_frames(2)
	survey(before)
	var origin=M.ORIGIN
	for night in [false,true]:
		var t0="dusk" if night else "noon"
		sun(night)
		await frame(origin,Vector3(94.08,1.645,9.52),Vector3(94.,4.681,-24.),t0+"walk",64.)
		await frame(origin,Vector3(72.23,1.62,-11.13),Vector3(87.73,1.95,-22.),t0+"row",65.)
		await frame(origin,Vector3(113.,1.64,-12.16),Vector3(102.48,1.75,-21.),t0+"shop",62.)
		await frame(origin,Vector3(84.21,1.65,-17.74),Vector3(84.21,1.338,-29.),t0+"lane")
		await frame(origin,Vector3(92.79,1.675,-39.423),Vector3(84.476,1.364,-43.143),t0+"garden",64.)
		await frame(origin,Vector3(102.464,1.706,-41.804),Vector3(108.378,1.574,-32.607),t0+"bay",63.)
		await frame(origin,Vector3(71.366,1.674,-5.416),Vector3(77.435,1.719,-21.),t0+"entry",64.)
		if night:continue
		await frame(origin,Vector3(98.614,2.,-16.),Vector3(94.,1.37,-32.),"car",63.)
		await frame(origin,Vector3(97.1,27.,6.),Vector3(95.,4.,-30.),"overview",63.)
		await frame(origin,Vector3(100.,1.65,-43.77),Vector3(88.22,1.333,-38.),"court",64.)
		await pose(Vector3(94.43,1.538,-20.39),Vector3(93.908,1.04,-28.),"mira",true)
		await pose(Vector3(94.43,1.538,-20.39),Vector3(93.908,1.04,-28.),"ilya",false)
		await pose(Vector3(78.796,1.544,-16.683),Vector3(78.817,1.349,-20.663),"doorwoman",true,Vector3(79.192,.015,-20.113),-.386)
		await pose(Vector3(78.796,1.544,-16.683),Vector3(78.817,1.349,-20.663),"doorman",false,Vector3(79.192,.015,-20.113),-.386)
		if before:continue
		for data in [
			["hall",Vector3(84.743,1.54,-29.75),Vector3(82.756,1.229,-31.314)],
			["kitchen",Vector3(89.71,1.42,-23.95),Vector3(87.23,1.16,-29.544)],
			["wash",Vector3(87.434,1.68,-31.391),Vector3(91.737,1.3,-31.12)],
			["kitchenette",Vector3(78.845,1.581,-33.996),Vector3(79.418,1.156,-29.43)],
			["rods",Vector3(106.318,1.612,-26.239),Vector3(99.709,1.351,-25.857)],
			["lighthouse",Vector3(79.857,1.674,-24.226),Vector3(76.21,1.436,-23.242)],
			["loading",Vector3(110.926,1.571,-30.694),Vector3(104.513,1.111,-31.343)],
			["cafe",Vector3(78.81,1.626,-22.1),Vector3(80.457,1.23,-27.)],
			["supply",Vector3(103.01,1.613,-22.22),Vector3(106.02,1.419,-26.75)],
			["studio",Vector3(79.021,1.56,-30.509),Vector3(78.39,1.305,-35.817)],
			["family",Vector3(86.811,1.625,-26.681),Vector3(90.52,1.19,-23.149)],
			["bedroom",Vector3(86.709,1.61,-34.257),Vector3(89.18,1.164,-36.483)]
		]:
			await frame(origin,data[1],data[2],data[0])
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
