extends "res://verify_coast.gd"
# Shared paint, branch topology and streaming checks for the treeline.
func inspect(parts:Dictionary,key:String,label:String):
	var shape=parts[key]
	var arr=shape.surface_get_arrays(0)
	var positions:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	var correct=indices.size()>12 and indices.size()%3==0 and indices.size()>positions.size()
	for i in range(0,indices.size(),3):
		var a=positions[indices[i]]
		var b=positions[indices[i+1]]
		var c=positions[indices[i+2]]
		if not a.is_finite() or not b.is_finite() or not c.is_finite() or (b-a).cross(c-a).length_squared()<.000000000000001:correct=false;break
	print("FORM ",key," ",label," vertices ",positions.size()," triangles ",indices.size()/3)
	t.check(correct,label+" finite indexed geometry "+key)
	var bound=shape.get_aabb()
	print("EXTENT ",key," ",label," ",bound)
	t.check(bound.position.y>=-.04 and bound.end.y>.76 and bound.end.y<=1.18 and absf(bound.get_center().x)<.155,label+" plausible crown "+key)
	if key not in ["furrow","silver"]:
		var uv=arr[Mesh.ARRAY_TEX_UV]
		var spans=Vector2(1.,0.)
		for p in uv:
			spans.x=minf(spans.x,p.x);spans.y=maxf(spans.y,p.x)
		t.check(spans==Vector2(0.,1.),label+" sprays carry the full ink "+key)

func plates(w):
	for key in w.near_parts:
		inspect(w.near_parts,key,"near")
		if w.distant_parts.has(key):
			inspect(w.distant_parts,key,"far")
			t.check(w.distant_parts[key].surface_get_array_index_len(0)*2<w.near_parts[key].surface_get_array_index_len(0),"lighter silhouette "+key)
	for key in ["needles","silverleaf","thicket"]:
		var im=w.paints[key].get_shader_parameter("mask").get_image()
		if im.is_compressed():t.check(im.decompress()==OK,"decode botanical plate")
		t.check(im.get_size()==Vector2i(2048,2048),"four 1024 px sprays")
		var twig_count=0
		var cover=0
		for x in range(0,im.get_width(),3):
			for y in range(0,im.get_height(),3):
				var tex=im.get_pixel(x,y)
				if tex.g>.3:twig_count+=1
				if tex.b>.3:cover+=1
		var total=im.get_width()*im.get_height()/9
		t.check(im.has_mipmaps() and cover>total*.12 and cover<total*.86 and twig_count>total*.018 and twig_count<cover,key+" sparse winter and summer silhouettes")
	for name_ in w.MODELS:
		var n=g.zone.make_asset(name_)
		for child in n.get_children():
			t.check(child.mesh==w.near_parts[str(child.name)] and child.material_override==w.paints[str(child.name)],name_+" shares "+str(child.name))
		n.free()
	for key in ["gneiss","furrow","silver"]:
		var a=w.paints[key].get_shader_parameter("summer_tex")
		var b=w.paints[key].get_shader_parameter("relief")
		t.check(a==g.zone.materials.pigments[key] and b==g.zone.materials.grain[key] and a.get_image().has_mipmaps() and b.get_image().has_mipmaps(),"surface + relief "+key)
	t.check(g.terrain.field.maps.gneiss==g.zone.materials.pigments.gneiss,"exposed rock and hill use one plate")

func stand(w):
	var region=g.region
	g.pawn.position=Vector3(-1002.,16.,191.)
	region.ensure(g)
	var k=P.cell_at(-1002.,191.)
	var row=region.cells[k].trees
	var trunk=row.get_node("Trunks")
	var pine=row.get_node("Spruce").multimesh
	var cone=row.get_node("Fir").multimesh
	var birch=row.get_node("Birch").multimesh
	var bark=row.get_node("Wood").multimesh
	var count=trunk.get_shape_owners().size()
	t.check(count>15 and count==pine.instance_count+birch.instance_count,"a single solid shaft per crown")
	var start=pine.buffer.duplicate()
	for pair in [[0.,false],[336.,false],[337.,true],[305.,true],[283.,false],[326.,false]]:
		region.grove.silhouette(row,pair[0])
		var parts=w.distant_parts if pair[1] else w.near_parts
		t.check(cone.mesh==parts.furrow and pine.mesh==parts.needles and birch.mesh==parts.silverleaf and bark.mesh==parts.silver,"wood and branches switch together at "+str(pair[0]))
		t.check(pine.buffer==start and trunk.get_shape_owners().size()==count,"no movement or collision change at "+str(pair[0]))
	if DisplayServer.get_name()!="headless":
		for pair in [[pine,cone],[birch,bark]]:
			var ok=pair[0].instance_count==pair[1].instance_count
			for i in pair[0].instance_count:
				if not pair[0].get_instance_transform(i).is_equal_approx(pair[1].get_instance_transform(i)):ok=false
			t.check(ok,"all trunks meet their crowns in the live render buffer")
	var s=g.zone.shift
	for d in [4,10,18,25]:
		s.set_day(d)
		s.snow_depth=.24 if d==25 else 0.
		s.wetness=.89 if d==18 else .0
		region.weather(g);g.terrain.tick(g)
		var want=Vector4(s.season,s.snow_depth,s.wetness,s.overcast)
		t.check(w.paints.values().all(func(m):return m.get_shader_parameter("climate").is_equal_approx(want)),"thaw / wet / snow "+str(d))

	# Hold all weather inputs fixed so a date change must invalidate
	# the shader cache independently of air temperature and wetness.
	for day in [0,1,4,6,14,17,20,21,27,0]:
		s.set_day(day)
		s.set_time(720.)
		s.wetness=.457;s.air=7.;s.snow_depth=0.;s.overcast=.46
		w.weather(s)
		var phase=(posmod(day,7)+.5)/7.
		var same=true
		for key in ["needles","silverleaf","thicket"]:
			if not is_equal_approx(w.paints[key].get_shader_parameter("growth"),phase):same=false
		t.check(same,"within-season date and rollover "+str(day))
	var pass_=region.grove.crowns_layer
	pass_.refresh(g,true)
	var latest={}
	for label in pass_.draws:latest[label]=pass_.draws[label].multimesh.buffer.duplicate()
	pass_.refresh(g,true)
	t.check(latest.keys().all(func(k):return latest[k]==pass_.draws[k].multimesh.buffer),"stable crown assignments on a stationary return")

func trip():
	if not OS.get_cmdline_user_args().has("--coast"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	plates(g.zone.woods)
	stand(g.zone.woods)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
