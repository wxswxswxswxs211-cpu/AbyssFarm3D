extends "res://verify_frontage.gd"
const Tenements=preload("res://port_blocks.gd")
func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	if OS.get_environment("NORTH_QA_PROOF").is_empty() or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	prefix="town_"
	change_scene_to_file("res://review.tscn")
	for i in 11:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	g.pawn.position=M.ORIGIN+Vector3(-166.,.037,-18.)
	g.region.ensure(g)
	var stream=port.root.get_node("PortApartments")
	await t.wait_frames(2)
	surfaces(stream)
	for part in 4:
		sun(part==1)
		if part==2:
			g.zone.shift.set_day(24)
			g.zone.shift.snow_depth=.235
			g.zone.shift.set_time(824.)
			g.zone.shift.set_weather(g,2,true)
			g.region.weather(g)
			g.zone.paint_sky()
		if part==3:
			g.zone.shift.set_weather(g,3,true)
			g.zone.shift.wetness=.962
			g.zone.paint_sky();g.region.weather(g)
		stream._process(1.)
		g.zone.paint_sky()
		var key=["day","late","snow","rain"][part]
		var climate=g.zone.shift
		var wet=Vector2(climate.wetness,climate.snow_depth)
		var clock=stream.facade.get_shader_parameter("light_cycle")
		t.check(stream.facade.get_shader_parameter("weather").is_equal_approx(wet) and stream.paving.get_shader_parameter("weather").is_equal_approx(wet),key+" yard and roof have same snow & rain")
		t.check(is_equal_approx(clock.x,climate.daylight) and (part!=2 or clock.y>.5 and wet.y>.2 and stream.paving.get_shader_parameter("season")==3),key+" season, daylight and condensation")
		await frame(M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),key+"_street",67.)
		await frame(M.ORIGIN,Vector3(-202.8,1.59,-22.68),Vector3(-197.,2.2,-26.),key+"_base",64.)
		await frame(M.ORIGIN,Vector3(-177.,6.72,-23.),Vector3(-196.,9.6,-30.),key+"_brick",58.)
		if part==0:
			for pair in marked:
				var pose=pair[0]
				var id=pair[1]
				var side=signf(id)
				await frame(M.ORIGIN,pose*Vector3(-5.7,2.21,22.3*side),pose*Vector3(.0,8.21,8.5*side),"art"+str(absi(id)),70.)
			for j in 8:
				var row=Tenements.WINGS.filter(func(r):return r[0]==j)[0]
				var pose=Transform3D(Basis(Vector3.UP,row[3]*PI*.5),Vector3(row[1],0,row[2]))
				var x=-10.5 if j<4 else -8.5
				var z=3. if j<4 else 0.
				await frame(M.ORIGIN,pose*Vector3(x-7.2,1.62,z+1.74),pose*Vector3(x,3.66,z),"house"+str(j),74.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()

var marked=[]

func panes(mesh):
	var a=mesh.surface_get_arrays(0)
	var indices=a[Mesh.ARRAY_INDEX]
	var vertices=a[Mesh.ARRAY_VERTEX]
	var coords=a[Mesh.ARRAY_TEX_UV]
	if not indices or indices.is_empty():indices=range(vertices.size())
	var count=0
	var full=true
	for i in range(0,indices.size(),3):
		var low=Vector2(9999.,9999.)
		var high=Vector2.ZERO
		var foot=88.
		var lintel=-2.
		for j in 3:
			var k=indices[i+j]
			var uv=coords[k]*1024.
			low=low.min(uv);high=high.max(uv)
			foot=minf(foot,vertices[k].y)
			lintel=maxf(lintel,vertices[k].y)
		if minf(absf(low.x-129.),absf(low.x-401.))>=2. or absf(low.y-130.)>=3. or absf(high.y-248.)>=3.:continue
		full=full and absf(fposmod(foot,4.)-1.36)<.032 and absf(lintel-foot-2.04)<.032
		count+=1
	return count/2 if full else -1

func surfaces(stream):
	var expected=[72,54,126,126,39,39,39,39]
	for kind in 8:
		var draw=stream.get_node("URBAN_%d"%kind)
		var count=panes(draw.multimesh.mesh)
		t.check(count==expected[kind],"aligned two metre openings %d got %d"%[kind,count])
		t.check(draw.material_override==stream.facade,"shared weather coating on housing %d"%kind)
	var paint=stream.facade
	var designs={}
	for district in [stream,port.road.find_child("HarborEast",true,false)]:
		t.check(district!=null,"residential cluster resident")
		if not district:continue
		for n in district.get_children():
			if not n is MultiMeshInstance3D or not n.name.begins_with("URBAN_"):continue
			var mm=n.multimesh
			if not mm.use_custom_data:continue
			for j in mm.instance_count:
				var tint=mm.get_instance_custom_data(j)
				if tint.r<.01:continue
				var pose=mm.get_instance_transform(j)
				var id=roundi(tint.r*5.)*(-1 if tint.g>.5 else 1)
				var at=Vector2i(roundi(pose.origin.x),roundi(pose.origin.z))
				t.check(id==Tenements.MURALS.get(at,0) and absf(tint.b-.375)<.01 and not designs.has(abs(id)),"one wall for landmark "+str(id))
				designs[absi(id)]=true
				marked.append([pose,id])
	t.check(designs.size()==4 and marked.size()==4,"four unique paintings on solid walls")
	for pair in [["panels",4,4],["end_walls",2,2]]:
		var image=paint.get_shader_parameter(pair[0]).get_image()
		if pair[0]=="panels":t.check(image.get_size()==Vector2i(2048,4096),"sixteen 512 x 1024 landing studies")
		if image.is_compressed():t.check(image.decompress()==OK,"resident art decoded for inspection")
		var swatches={}
		var size=image.get_size()/Vector2i(pair[1],pair[2])
		for row in pair[2]:
			for column in pair[1]:
				var region=image.get_region(Rect2i(Vector2i(column,row)*size,size))
				swatches[hash(region.get_data())]=true
		t.check(swatches.size()==pair[1]*pair[2] and image.has_mipmaps(),pair[0]+" original illustrations & distance levels")
	for name_ in ["fired","lime","slab"]:
		var pigment=paint.get_shader_parameter(name_)
		var relief=paint.get_shader_parameter(name_+"_nr")
		t.check(pigment!=relief and pigment.get_size()==relief.get_size(),name_+" colour, relief and roughness")
	var yard=stream.paving
	for name_ in ["sod","loam","powder"]:
		t.check(g.terrain.field.maps[name_]==yard.get_shader_parameter(name_+"_map") and g.terrain.field.maps[name_+"_nr"]==yard.get_shader_parameter(name_+"_nr"),"yard shares "+name_+" with fields")
	var mask=yard.get_shader_parameter("plan").get_image()
	for i in Tenements.LAWNS.size():
		var group=stream.get_node("Garden_%02d"%i)
		var lot=Tenements.LAWNS[i]
		for key in ["Rushes","Scrub"]:
			var ok=group.has_node(key)
			if ok:
				var draw=group.get_node(key)
				var mm=draw.multimesh
				ok=mm.instance_count>0 and draw.visibility_range_end>lot.size.length()+2.
				for j in mm.instance_count:
					var origin=mm.get_instance_transform(j).origin
					var pos=Vector2(origin.x,origin.z)
					ok=ok and lot.has_point(pos) and mask.get_pixelv(Vector2i((pos-Tenements.YARD.position)*2.)).r<.1
			t.check(ok,"local draw centre, clear routes %d "%i+key)
