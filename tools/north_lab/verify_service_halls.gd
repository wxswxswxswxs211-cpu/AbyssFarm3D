extends "res://verify_spares.gd"
# Reuse the streamed districts and real service stock, with a separate
# user directory. Fixed survey cameras make prop changes comparable.
const West=preload("res://service_plan.gd")
const East=preload("res://quay_service.gd")
const Fittings=preload("res://workshop_stock.gd")
const BakeTable=preload("res://case_horizon.gd")

# Keep real printed surfaces and the continuous top of a workbench at
# every mesh distance. Count by the exact vertex triplets, not area.
func protected_faces(a,triangles):
	var kept={}
	var layer=a[Mesh.ARRAY_TEX_UV2]
	var normal=a[Mesh.ARRAY_NORMAL]
	for i in range(0,triangles.size(),3):
		var x=triangles[i]
		var y=triangles[i+1]
		var z=triangles[i+2]
		var k=floori(layer[x].x)
		if k!=27 and k!=5:continue
		if k!=floori(layer[y].x) or k!=floori(layer[z].x):continue
		if k==5 and minf(normal[x].y,minf(normal[y].y,normal[z].y))<.99:continue
		kept[Vector3i(x,y,z)]=true
	return kept

func inspection():
	for id in Fittings.PARTS:
		Fittings.provide(g.zone,id)
		var fixture=g.zone.make_asset(id)
		var body=fixture.get_node("Body")
		var mesh=body.mesh
		var material=body.get_active_material(0)
		t.check(mesh.get_surface_count()==1 and fixture.get_child_count()==1,"one surface "+id)
		t.check(material.get_shader_parameter("dies").get_size()==Vector2(2048,2048),"print "+id)
		var counts=mesh.get_meta("counts",[])
		t.check(counts.size()==5 and material.get_shader_parameter("cavities")!=null,"bake "+id)
		if counts.size()==5:
			var record=JSON.parse_string(FileAccess.get_file_as_string(BakeTable.path_for(id)))
			var a=mesh.surface_get_arrays(0)
			var pinned=protected_faces(a,a[Mesh.ARRAY_INDEX])
			var steps=record.parts[0].levels
			print("FITTING ",id," ",mesh.get_aabb()," ",counts," retained ",pinned.size())
			for i in steps.size():
				var indices=BakeTable.unpack(steps[i]).to_int32_array()
				var other=protected_faces(a,indices)
				t.check(other==pinned,"stable faces "+id+" at "+str(i+1))
				t.check(indices.size()==counts[i+1]*3 and counts[i+1]<counts[i],"reduced "+id+" at "+str(i+1))
		fixture.free()

func exposure(eye,look):
	g.cam.look_at_from_position(eye,look)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

# Compare the PET bottle with the bare table. A late full-screen colour
# pass used to overwrite the transparent surface and leave a black cap.
func bottle():
	if DisplayServer.get_name()=="headless":return
	var camera=g.cam
	var old=camera.global_transform
	var zoom=camera.fov
	var shown=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	camera.fov=52.
	var jar=g.drops.pet_quay
	var body=jar.find_children("*","MeshInstance3D",true,false)[0]
	var pos=body.global_position
	var target=pos+Vector3(-.129,.38,0.)
	for distance in [1.,1.45]:
		var eye=pos+Vector3(1.832,.713,2.764)*distance
		var before=await exposure(eye,target)
		jar.hide()
		var empty=await exposure(eye,target)
		jar.show()
		if proof:before.save_jpg(proof.path_join("garage_full_"+str(int(distance*100.))+".jpg"),.97)
		for strip in [[.045,.013,"heel"],[.112,.017,"label"],[.174,.014,"shoulder"]]:
			var c=camera.unproject_position(pos+Vector3.UP*strip[0])
			var r=c.distance_to(camera.unproject_position(pos+Vector3.UP*(strip[0]+strip[1])))
			var width=maxi(1,floori(r))
			var diff=.0
			var lit=.0
			var total=0
			for u in range(-width,width+1):
				for v in range(-width,width+1):
					var point=Vector2i(c)+Vector2i(u,v)
					var a=before.get_pixelv(point)
					var b_=empty.get_pixelv(point)
					lit+=a.get_luminance()
					diff+=absf(a.r-b_.r)+absf(a.g-b_.g)+absf(a.b-b_.b)
					total+=1
			diff/=total
			lit/=total
			print("BOTTLE ",distance," ",strip[2]," delta ",diff," luminance ",lit," centre ",c)
			t.check(diff>.039 and lit>.035,"transparent "+strip[2]+" at "+str(distance))
	camera.fov=zoom;camera.global_transform=old
	g.ui.visible=shown[0];g.pawn.visible=shown[1];g.hand_view.visible=shown[2]

func views():
	var a=West.BENCH
	await load_near(a+Vector3(0.,-.87,-1.56))
	await photo("west_wall",Vector3(-135.792,1.635,-202.107),Vector3(-135.469,1.542,-197.558),57.)
	await photo("shed_clock",Vector3(-135.66,1.739,-198.8),Vector3(-135.42,2.72,-197.124),44.)
	await photo("shed_reel",Vector3(-133.547,1.791,-199.642),Vector3(-132.278,2.528,-197.127),52.)
	var old=g.zone.get_node("PartsTrolleys")
	var theta=old.minute_hand.basis
	var step=g.zone.shift.minute
	g.zone.shift.set_time(step+15.)
	old.update_weather()
	t.check(absf(theta.y.dot(old.minute_hand.basis.y))<.0002,"shed clock advances by one quarter turn")
	g.zone.shift.set_time(step)
	old.update_weather()
	await photo("yard",Vector3(-136.788,1.64,-207.58),Vector3(-135.54,1.79,-199.66),56.)
	await photo("vice",a+Vector3(-.964,.81,-2.76),a+Vector3(.0,.52,.0),51.)
	await photo("tong",a+Vector3(1.049,.517,-1.03),a+Vector3(1.189,.189,.0),56.)
	await photo("power",Vector3(-132.312,1.526,-199.226),Vector3(-130.219,.936,-200.21),51.)
	await photo("stand",Vector3(-139.644,1.659,-201.69),Vector3(-140.679,.863,-199.69),49.)
	var q=M.ORIGIN
	await load_near(q+Vector3(412.,.032,-46.63))
	await photo("through",q+Vector3(432.3,1.688,-33.973),q+Vector3(434.9,1.804,-54.7),62.)
	await photo("port_reel",q+Vector3(437.611,1.538,-40.772),q+Vector3(439.35,1.249,-40.256),56.)
	await photo("port_sign",q+Vector3(435.611,1.538,-41.772),q+Vector3(439.35,2.449,-38.356),56.)
	await photo("port_return",q+Vector3(433.111,1.548,-56.772),q+Vector3(409.55,2.56,-43.356),58.)
	var east=port.road.get_node("HarborEast/AutoService/PartsTrolleys")
	var bright=east.wired_glass.emission_energy_multiplier
	t.check(old.get_node("ShopSlab").material_override.shader==east.get_node("ShopSlab").material_override.shader,"shared floor shader")
	await photo("wharf",q+Vector3(425.884,2.514,-24.619),q+Vector3(418.177,3.56,-35.04),55.)
	await photo("shed",q+Vector3(423.438,1.69,-34.447),q+Vector3(410.44,2.44,-48.51),58.)
	await photo("oil",q+Vector3(411.759,1.599,-50.4),q+Vector3(408.521,.896,-53.312),54.)
	await photo("block",q+Vector3(407.954,1.519,-51.722),q+Vector3(407.097,1.361,-53.42),62.)
	await photo("parts",q+Vector3(410.248,1.531,-51.751),q+Vector3(409.604,.92,-53.59),55.)
	await photo("rig",q+Vector3(407.31,1.586,-36.771),q+Vector3(413.487,1.456,-40.628),45.)
	await photo("aisle",q+Vector3(401.878,1.53,-53.257),q+Vector3(409.228,1.68,-56.738),61.)
	await photo("aid",q+East.BENCH+Vector3(1.832,.713,2.764),q+East.BENCH+Vector3(-.129,.38,.0),52.)
	await bottle()
	await photo("water",q+East.BENCH+Vector3(.223,.331,.649),q+East.BENCH+Vector3(.0,.124,.0),36.)
	await photo("panel",q+Vector3(414.89,1.37,-38.46),q+Vector3(415.08,1.18,-41.),49.)
	await photo("gate",q+Vector3(428.,1.61,-39.231),q+Vector3(435.,2.556,-39.864),62.)
	g.zone.shift.set_time(1320.)
	g.zone.paint_sky()
	await t.wait_frames(22)
	east.update_weather()
	t.check(east.wired_glass.emission_energy_multiplier<bright*.16,"clerestory exposure follows nightfall")
	await photo("late_shift",q+Vector3(432.3,1.688,-33.973),q+Vector3(434.9,1.804,-54.7),62.)
	await photo("after_dark",q+Vector3(418.067,1.653,-37.07),q+Vector3(414.,1.245,-41.),52.)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists(PATH) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;workshop=m.garage
	g.running_tests=true;g.field_test=false
	g.first=true;g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	proof=OS.get_environment("NORTH_QA_PROOF")
	inspection()
	await views()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
