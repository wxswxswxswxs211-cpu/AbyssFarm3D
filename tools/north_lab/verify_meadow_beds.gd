extends "res://verify_coast.gd"
# Check ground clearance, streaming and compressed atlas registration in
# the same scene the player walks. This never saves a character or a world.
const Beds=preload("res://meadow_beds.gd")
const PortBlocks=preload("res://port_blocks.gd")
var grass
var graphics=false

func geometry():
	var low=grass.short_clumps
	var a=low.surface_get_arrays(0)
	var ok=a[Mesh.ARRAY_INDEX].size()==grass.Turf.STRANDS*9
	var roots={}
	for k in grass.Turf.STRANDS:
		var p=a[Mesh.ARRAY_VERTEX][5*k]
		var tip=a[Mesh.ARRAY_VERTEX][5*k+4]
		roots[p]=true
		if p.y>0. or tip.y<.155 or tip.y>.46:ok=false
		if p.distance_to(a[Mesh.ARRAY_VERTEX][k*5+1])>.019:ok=false
	t.check(ok and roots.size()==grass.Turf.STRANDS,"individual bent blades below the canopy")
	for form in [low,grass.mesh]:
		var arrays=form.surface_get_arrays(0)
		var p=arrays[Mesh.ARRAY_VERTEX]
		var indices=arrays[Mesh.ARRAY_INDEX]
		var valid=true
		for j in range(0,indices.size(),3):
			var body=p[indices[j]]
			if (p[indices[j+1]]-body).cross(p[indices[j+2]]-body).length_squared()<1.e-18:valid=false
		t.check(valid and p.size()<205 and indices.size()/3<=108,"valid layered shape "+str(indices.size()/3))
	for binding in ["sprigs","fibres"]:
		var plate=grass.plant.get_shader_parameter(binding)
		t.check(g.zone.woods.paints.rushes.get_shader_parameter(binding)==plate and g.terrain.meadow.material.get_shader_parameter(binding)==plate,"shared page "+binding)
		t.check(plate.get_size()==Vector2(4096,3072) and plate.get_image().get_mipmap_count()==12,"twelve herb plates "+binding)
		if graphics:
			var image=plate.get_image()
			t.check(image.get_mipmap_count()==12,"retained mip chain "+binding)
			if image.is_compressed():t.check(image.decompress()==OK,"decode "+binding)
			var items={}
			for j in 12:
				var frame=image.get_region(Rect2i(j%4*1024,j/4*1024,1024,1024))
				items[hash(frame.get_data())]=true
			t.check(items.size()==12,"different exposures "+binding)

func crops(farm):
	var brush=farm.crops.brush
	for key in ["print","ribs"]:
		var texture=brush.get_shader_parameter(key)
		t.check(texture.get_size()==Vector2(4096,2048) and texture.get_image().get_mipmap_count()==12,"harvest organ plates "+key)
		if graphics:
			var image=texture.get_image()
			if image.is_compressed():t.check(image.decompress()==OK,"decode harvest "+key)
			var distinct={}
			for n in 8:
				var panel=image.get_region(Rect2i(n%4*1024,n/4*1024,1024,1024))
				distinct[hash(panel.get_data())]=true
			t.check(distinct.size()==8,"unique harvest plates "+key)
	t.check(brush.get_shader_parameter("flags")==grass.plant.get_shader_parameter("sprigs") and brush.get_shader_parameter("sides")==grass.plant.get_shader_parameter("fibres"),"shared lower leaves")
	for k in ["rice","flower","stubble","hay"]:
		var form=farm.detailed[k]
		var a=form.surface_get_arrays(0)
		var points=a[Mesh.ARRAY_VERTEX]
		var index=a[Mesh.ARRAY_INDEX]
		var mark=a[Mesh.ARRAY_TEX_UV2]
		var hinge=a[Mesh.ARRAY_CUSTOM0]
		var valid=points.size()*3==hinge.size()
		var parts={}
		var pivots={}
		var stalk=[]
		for j in points.size():
			var part=roundi(mark[j].x)
			parts[part]=true
			if part in [3,7]:stalk.append(points[j])
			if part in [1,4] and valid:
				pivots[Vector3(hinge[3*j],hinge[3*j+1],hinge[3*j+2])]=true
		for joint in pivots:
			var e=INF
			for p in stalk:e=minf(e,p.distance_to(joint))
			if e>.074:valid=false
		for j in range(0,index.size(),3):
			var r=points[index[j]]
			if (points[index[j+1]]-r).cross(points[index[j+2]]-r).length_squared()<1.e-18:valid=false
			for v in [1,2]:
				if roundi(mark[index[j+v]].x)!=roundi(mark[index[j]].x):valid=false
		var count=index.size()/3
		var medium=form.get_meta("medium")
		var levels={"rice":[81,26,3],"flower":[166,50,2],"stubble":[10,10,0],"hay":[8,8,0]}
		t.check(form.surface_get_material(0)==brush and valid,"no detached heads or degenerate triangles "+k)
		t.check([count,medium,pivots.size()]==levels[k],"field meshes "+k)
		t.check(parts.size()==(4 if k=="flower" else (3 if pivots else 1)),"leaf, stalk, head partition "+k)
		print("YIELD ",k," triangles ",count," reduced ",medium," sockets ",pivots.size())

func relocate(p:Vector2):
	g.pawn.position=Vector3(p.x,P.height(p.x,p.y)+.064,p.y)
	g.region.ensure(g)
	var frames=0
	while (grass.queue or grass.pending) and frames<382:
		grass.step(g)
		await process_frame
		frames+=1
	t.check(not grass.queue and not grass.pending and grass.samples.size()<=81,"bounded survey "+str(p))
	t.check(grass.turf.keys().all(func(k):return grass.samples.has(k) and (k-grass.patch_cell).length_squared()<=25),"joint eviction "+str(p))
	print("SURVEY ",grass.patch_cell," plots ",grass.turf.size()," steps ",frames)

func layout(p:Vector2,where:int):
	await relocate(p)
	var seen=0
	var gap=0
	var misplaced=0
	var physical=0
	var high=0
	var alterations=0
	var local_plants=0
	var mown=0
	var stem_hash=[]
	var paths=PortBlocks.approaches()
	var base=Vector2(Beds.Farm.CENTRE.x,Beds.Farm.CENTRE.z)
	for key in grass.turf:
		var d=grass.turf[key]
		if not is_instance_valid(d) or d.material_override!=grass.basecoat or d.multimesh.mesh!=grass.short_clumps:physical+=1
		var mm=d.multimesh
		if mm.instance_count>high:high=mm.instance_count
		if Beds.sector(key)!=where:continue
		var task=grass.Survey.new(g.region,key,grass.shade)
		var clumps=Beds.plant(task,grass.courts)
		var expected=task.packed(clumps)
		var actual=mm.buffer if graphics else expected
		if actual.size()!=expected.size() or mm.instance_count!=clumps.size():alterations+=1
		if Vector2(p).distance_to((Vector2(key)+Vector2(.5,.5))*20.)<32.:
			stem_hash.append([key,hash(actual)])
			if task.packed(Beds.plant(task,grass.courts))!=expected:alterations+=1
		for j in clumps.size():
			var tr=clumps[j][0]
			if graphics and j%37==0:
				if not mm.get_instance_transform(j).is_equal_approx(tr) or not mm.get_instance_custom_data(j).is_equal_approx(clumps[j][1]):alterations+=1
			var f=tr.origin+d.position
			var point=Vector2(f.x,f.z)
			if p.distance_squared_to(point)<100.:local_plants+=1
			if where==Beds.YARD:
				var q=point-Beds.Port.CENTER
				if absf(q.y)<8.88 or absf(q.x+110.)<6. or absf(q.x-165.)<6.:gap+=1
				if q.y<.0 and q.y> -45. and q.x>28. and q.x<151.:gap+=1
				if q.y>.0 and q.y<42. and q.x> -99. and q.x< -33.:gap+=1
				if absf(q.x-364.)<18. and q.y> -24. and q.y<0.:gap+=1
				if Rect2(-141.5,8.66,7.3,3.42).has_point(q):gap+=1
				for r in paths:
					if r.grow(.236).has_point(q):gap+=1
				for r in PortBlocks.footprints():
					if r.grow(.19).has_point(q):gap+=1
				if absf(f.y-Beds.Port.ORIGIN.y)>.01:misplaced+=1
			elif where==Beds.TREES:
				var q=point-base
				if not Beds.Farm.ORCHARD.has_point(q):gap+=1
				var dist=INF
				for row in Beds.Farm.ROWS:
					var lane=21.48+9.3*row- .193*sin((q.x+61.5)*.156)
					dist=minf(dist,absf(absf(q.y-lane)-3.949))
				if dist<.316:gap+=1
				if dist<.631:mown+=1
				if absf(f.y-Beds.Farm.CENTRE.y)>.003:misplaced+=1
			else:
				if task.excluded(point) or P.road_gap(f.x,f.z)<5.965:gap+=1
				if absf(g.region.ground_at(f.x,f.z)-f.y-.009)>.004:misplaced+=1
			seen+=1
	print("HERB ",p," resident ",seen," within 10m ",local_plants," peak ",high," clearance ",gap," alignment ",misplaced," stable ",alterations," track edges ",mown)
	t.check(not gap and not misplaced and not physical,"planted on soil only "+str(p))
	t.check(high<=Beds.STEPS*Beds.STEPS and alterations==0,"bounded reproducible buffer "+str(where))
	t.check(seen>1000 and local_plants>=100,"shorter stand at "+str(p))
	if where==Beds.TREES:t.check(mown>40,"mown border next to twin wheel marks")
	stem_hash.sort_custom(func(a,b):return a[0]<b[0])
	return stem_hash

func trip():
	if not OS.get_cmdline_user_args().has("--coast"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	graphics=DisplayServer.get_name()!="headless"
	grass=g.region.herbs
	var sky=g.zone.shift
	geometry()
	var test_point=Beds.Port.CENTER+Vector2(-183.,-12.)
	var first=await layout(test_point,Beds.YARD)
	await layout(Beds.Port.CENTER+Vector2(272.,24.),Beds.YARD)
	await layout(Vector2(-1112.,30.),Beds.OPEN)
	await layout(Vector2(-4154.,4051.),Beds.TREES)
	var v=g.region.valley
	crops(v.stems)
	t.check(v.stems.turf.get_shader_parameter("sprigs")==grass.plant.get_shader_parameter("sprigs"),"orchard blades reuse sward")
	for i in v.soils.size():
		var soil=v.soils[i]
		t.check(soil.get_shader_parameter("sod_map")==g.terrain.field.maps.sod and soil.get_shader_parameter("loam_nr")==g.terrain.field.maps.loam_nr,"soil registered "+str(i))
	for d in [2,10,17,26]:
		sky.set_day(d);g.region.weather(g)
		var brush=v.stems.crops.brush
		var cycle=Vector4(sky.season,sky.snow_depth,sky.wetness,sky.overcast)
		t.check(brush.get_shader_parameter("climate")==cycle and is_equal_approx(brush.get_shader_parameter("progress"),g.zone.woods.growth(sky)),"harvest maturity and weather "+str(d))
		t.check(grass.basecoat.get_shader_parameter("climate")==grass.plant.get_shader_parameter("climate") and grass.basecoat.get_shader_parameter("growth")==grass.plant.get_shader_parameter("growth"),"short grass weather "+str(d))
	var again=await layout(test_point,Beds.YARD)
	t.check(first and first==again,"stable courtyard on the return trip")
	t.check(grass.courts.size()==1210*580,"entrance and driveway mask intact")
	await relocate(Vector2(0.,-38.))
	t.check(grass.turf.size()==0,"no second layer in the weather test road")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
