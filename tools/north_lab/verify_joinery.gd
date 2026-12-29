extends "res://verify_lightwalk.gd"
# Real street, loaded rooms, glass contact in both directions and a return
# visit. No screenshot hash or timer based success.
func trace_window(n):
	var before=n.to_global(Vector3(.151,.053,.234))
	var after=n.to_global(Vector3(.151,.053,-.234))
	var state=g.zone.get_world_3d().direct_space_state
	var a=state.intersect_ray(PhysicsRayQueryParameters3D.create(before,after))
	var b=state.intersect_ray(PhysicsRayQueryParameters3D.create(after,before))
	t.check(not a.is_empty() and not b.is_empty() and a.collider==b.collider,"closed pane both ways "+str(n.global_position))

func fittings():
	var z=g.zone
	var w=z.windows
	var lower=0
	var cottage=0
	var drapes=0
	var draw=w.pane
	t.check(z.loft.apertures==6 and z.loft.storefront==6 and z.loft.old_stairwell==8,"remove only old window covers and stair wall")
	t.check(draw.get_shader_parameter("glaze")==z.clouds.get_shader_parameter("cloudbank"),"pre-filtered shared sky sample")
	for n in z.find_children("*","MeshInstance3D",true,false):
		if n.material_override==draw:
			if n.get_parent().name=="WindowJoinery":lower+=1
			elif n.get_parent().get_meta("street_asset","")=="Building_Cabin":cottage+=1
			else:continue
			trace_window(n)
		if n.material_override in w.cloth.fabrics.values():
			drapes+=1
			t.check(n.mesh in w.cloth.shapes.values() and n.mesh.get_aabb().size.z>.071 and n.mesh.surface_get_array_index_len(0)>1200,"gathered pleats and shared shape "+str(drapes))
	t.check(lower==3 and cottage==18,"three shop and eighteen cottage panes")
	t.check(drapes==16 and w.cloth.shapes.size()==4 and w.cloth.fabrics.size()==10,"two clear hook walls and three styles of linen")
	var found=0
	if DisplayServer.get_name()!="headless":
		for k in 9:
			var room=g.life.stoves[k].flame.get_parent()
			for n in room.get_children():
				if not n is MultiMeshInstance3D or not n.multimesh.mesh is CylinderMesh:continue
				for i in n.multimesh.instance_count:
					var tr=n.multimesh.get_instance_transform(i)
					if absf(tr.origin.z+.154)>.001 or absf(tr.basis.x.length()-.108)>.001 or tr.basis.y.length()<1.:continue
					found+=1
					var top=tr.origin.y+tr.basis.y.length()*.5
					t.check((top>=2.494 and top<2.55) if k==0 else (top>=2.89 and top<3.02),"flue ends in ceiling "+str(k)+" "+str(top))
		t.check(found==9,"all nine permanent ground floor pipes")
	var s=z.shift
	for day in [4,13,23,33]:
		s.set_day(day)
		s.set_weather(g,1,true)
		for degrees in [-10.,12.]:
			s.wetness=.84 if degrees<0 else .12
			s.air=degrees
			g.zone.paint_sky()
			var outside=draw.get_shader_parameter("outside")
			t.check(is_equal_approx(outside.x,s.daylight) and is_equal_approx(outside.y,s.wetness) and is_equal_approx(outside.w,s.overcast) and outside.z==(1. if degrees<0. else 0.),"glass updates with season, sun, frost and wetness "+str(day)+" "+str(degrees))

func count_glass():
	var num=0
	for n in g.zone.find_children("*","MeshInstance3D",true,false):
		if n.material_override==g.zone.windows.pane:num+=1
	return num

func move_to_area(at_point):
	g.pawn.position=at_point+Vector3.UP*.04
	g.kit.previous=g.pawn.position
	g.region.ensure(g);g.motor.stream(g)
	await t.wait_frames(4)
	await process_frame
	return count_glass()

func trip():
	if not OS.get_cmdline_user_args().has("--ward"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port;m.release(g)
	var total=await move_to_area(g.START)
	fittings()
	var cafe=M.ORIGIN+ROW.HOUSE+Vector3(-5.,0.,-3.)
	var at_port=await move_to_area(cafe)
	var w=g.zone.windows
	t.check(port.root!=null and at_port>total and w.paper.size()==7,"port glazing and all seven printed plates %d -> %d, prints %d"%[total,at_port,w.paper.size()])
	var paper=w.paper.duplicate()
	for key in paper:
		var scan=paper[key].albedo_texture.get_image()
		t.check(scan.has_mipmaps() and scan.get_width()==384 and scan.get_height() in [192,256,512],"legible mip chain "+key)
	t.check(await move_to_area(g.START)==total and not port.root,"unloading port frees glazing")
	t.check(await move_to_area(cafe)==at_port and w.paper==paper and w.cloth.shapes.size()==4 and port.root!=null,"return uses same prints, drapery and window budget")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
