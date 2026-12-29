extends "res://verify_valley.gd"
const Mouse=preload("res://red_squirrel.gd")

func counts(rows):
	for idx in 3:
		var high=0;var low=0
		for key in ["limb","crown"]:
			var name_=key+str(idx)
			var solid=rows.near_parts[name_]
			var distant=rows.far_parts[name_]
			high+=solid.surface_get_array_index_len(0)/3
			low+=distant.surface_get_array_index_len(0)/3
			t.check(solid.surface_get_material(0)==distant.surface_get_material(0) and solid.get_aabb().end.y>3. and distant.get_aabb().end.y>3. and absf(solid.get_aabb().end.y-distant.get_aabb().end.y)<.32,"same height / paint "+name_)
		print("POME ",idx," prior=4242 near=",high," far=",low," climb=",rows.aisles[idx])
		t.check(low<260 and high<1100 and high>low*3,"orchard topology "+str(idx))
	var im=rows.leaf.get_shader_parameter("sheet").get_image()
	if im.is_compressed():t.check(im.decompress()==OK,"read flowering season")
	t.check(im.get_size()==Vector2i(2048,2048),"flower plate resolution")
	var blooms=0
	for j in range(0,im.get_height(),2):
		for i in range(0,im.get_width(),2):
			if im.get_pixel(i,j).a>.523:blooms+=1
	# Same fractional bounds as the original 640 x 640 plate.
	var coverage=blooms*640.*640./(im.get_width()*im.get_height())
	t.check(coverage>1496 and coverage<15626 and im.has_mipmaps(),"spring umbel coverage "+str(coverage))

func stream_check():
	var rel=BASE+Vector3(Estate.ORCHARD.end.x,.0,32.)
	var cache=[]
	for part in fence.orchard_batches:
		cache.append(part[0].multimesh.buffer.duplicate())
	for row in [[0.,true],[95.,true],[105.,false],[81.,false],[71.,true]]:
		fence.select_orchard(rel+X*row[0])
		var m=fence.stems.rows.near_parts if row[1] else fence.stems.rows.far_parts
		var ok=fence.near_orchard==row[1]
		var count=0
		for i in fence.orchard_batches.size():
			var part=fence.orchard_batches[i]
			var mm=part[0].multimesh
			ok=ok and mm.buffer==cache[i] and mm.mesh==m[part[1]]
			count+=mm.instance_count
		t.check(count==216 and ok,"six batches and unchanged transforms "+str(row[0]))
	t.check(fence.profiles.size()==108 and fence.trunks.size()==108,"one climb profile per tree")
	for d in [4,10,17,24]:
		await calendar(d,814.)
		air.snow_depth=.0 if d<24 else .25
		g.region.weather(g)
		t.check(fence.loose.all(func(b):return b.visible==(d==17)) and int(fence.stems.rows.leaf.get_shader_parameter("climate").x)==air.season,"leaves and crown "+str(d))
		if d in [4,10]:
			await show_at("bloom"+str(d),BASE+Vector3(-17.93,2.71,21.781),BASE+Vector3(-14.72,3.192,21.579),46.)
		if d==4:
			air.set_weather(g,0,true);g.zone.paint_sky();g.terrain.tick(g)
			fence.select_orchard(BASE+Vector3(128.,.0,17.))
			await show_at("long",BASE+Vector3(6.,4.19,14.),BASE+Vector3(-21.,2.39,26.),21.)
			fence.select_orchard(BASE)
			await show_at("same",BASE+Vector3(6.,4.19,14.),BASE+Vector3(-21.,2.39,26.),21.)

func low_paw(n,path):
	var paw=n.get_node(path)
	var pose=n.global_transform.affine_inverse()*paw.global_transform
	var low=INF
	for v in paw.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		low=minf(low,(pose*v).y)
	return low

func route():
	var s=zoo.nuts[0]
	var n=s.n
	s.phase=0.;s.alert=.0;s.height=.0;s.flip=.0;s.time=PI/1.826
	var limit=.0
	var near=.0
	for i in 79:
		Mouse.move(g,s,1.+i*.016,1.2,.016)
		if i<=16:continue
		var a=low_paw(n,"Body/PawL");var b=low_paw(n,"Body/PawR")
		limit=maxf(limit,maxf(absf(a),absf(b)))
		near=maxf(near,minf(absf(a),absf(b)))
		if i in [19,38,66,75]:
			var side=s.axis.cross(U) if i<60 else (-s.axis.cross(U)*.53+s.axis*.66)
			await show_at("climb"+str(i),n.position+side*.96+s.axis*.178+U*.014,n.position+s.axis*.082+U*.034,27.)
	print("CLAW swing=",limit," support=",near)
	t.check(limit<.022 and near<.013 and s.height>.99,"alternating reach relative to bark tangent")

func run():
	await start("pomology","graft")
	await calendar(9,819.)
	air.set_weather(g,0,true)
	await warp(g.START)
	fence=g.region.valley
	counts(fence.stems.rows)
	t.check(g.wild.profiles.size()==4 and zoo.nuts[0].bark is Dictionary,"street and grove share the forks")
	await route()
	await warp(BASE+Vector3(-18.,.059,26.))
	await stream_check()
	await warp(g.START)
	t.check(fence.orchard_batches.is_empty() and fence.profiles.is_empty() and fence.loose.is_empty(),"no obsolete draws on exit")
	end()
