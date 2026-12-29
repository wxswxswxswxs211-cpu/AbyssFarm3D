extends "res://verify_field_route.gd"
const W=preload("res://wingbeat.gd")
const X=Vector3.RIGHT
const Z=Vector3.BACK
var sheet=null

func geometry(n,key,distant=false,air=false):
	var count=0;var verts=0;var batches=0
	var uv=true
	for m in n.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():continue
		var mesh=m.mesh
		batches+=mesh.get_surface_count()
		var mat=mesh.surface_get_material(0)
		if not sheet:sheet=mat
		if mat!=sheet or not mat.albedo_texture or not mat.albedo_texture.get_image().has_mipmaps():uv=false
		var a=mesh.surface_get_arrays(0)
		count+=a[Mesh.ARRAY_INDEX].size()/3
		verts+=a[Mesh.ARRAY_VERTEX].size()
		if a[Mesh.ARRAY_TEX_UV].size()!=a[Mesh.ARRAY_VERTEX].size():uv=false
	var label=key+(" far" if distant else " close")+(" flying" if air else " still")
	print("FEATHER ",label," faces=",count," v=",verts," passes=",batches)
	var limit=(140 if distant else 1330 if key=="pheasant" else 1050)
	t.check(uv and count>0 and count<limit and (not distant or batches<4),label)

func extent(n,sub):
	var bounds=null
	var d=n.get_node(sub)
	var m=n.global_transform.affine_inverse()*d.global_transform
	var points=d.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in points:
		var q=m*v
		bounds=AABB(q,Vector3.ZERO) if bounds==null else bounds.expand(q)
	return bounds

func stills(key,a):
	var base=a.position
	var tall=.276 if key=="pheasant" else .209
	var small=key in ["thrush","finch"]
	await show_at(key,base+Vector3(1.092,.309,-.819),base+U*tall+Z*.038,27. if not small else 24.)
	W.pose(a,.0,.0,.0,1.,.0,.0)
	var low=extent(a,"Body/Head").position.y
	var feet=minf(extent(a,"Body/L").position.y,extent(a,"Body/R").position.y)
	print("PECK ",key," eyes/bill min=",low," feet=",feet)
	t.check(low>-.006 and low<.046 and absf(feet)<.023,"peck at ground "+key)
	await show_at(key+"_peck",base+Vector3(1.07,.31,-.58),base+U*.21,29.)
	a.position+=U*1.359
	var last_wing=Vector3.ZERO
	var low_sweep=10.;var high_sweep=-10.
	var largest=.0;var asym=.0
	for i in 91:
		W.pose(a,.0,1.,.0,.0,.0,i*TAU/90.)
		var x=extent(a,"Body/West/Fan")
		var y=extent(a,"Body/East/Fan")
		var diff=y.get_center()-x.get_center()
		low_sweep=minf(low_sweep,x.get_center().y)
		high_sweep=maxf(high_sweep,x.get_center().y)
		asym=maxf(asym,maxf(absf(diff.y),absf(diff.z)))
		if i>0:largest=maxf(largest,last_wing.distance_to(x.get_center()))
		last_wing=x.get_center()
		if i==0:geometry(a,key,false,true)
		if i in [19,43,67]:
			var p=a.position
			var e=Vector3(1.132,-.136,-1.59) if i==19 else Vector3(1.181,1.113,-.592) if i==43 else Vector3(.398,.391,-1.843)
			await show_at(key+"_flight_"+str(i),p+e,p+U*.228+Z*.056,29. if i!=43 else 35.)
	t.check(asym<.001 and high_sweep-low_sweep>.291 and largest<.065,"articulated pair "+key)
	W.render(a,.0,.0,.0,.0,41.)
	geometry(a,key,true,false)
	W.render(a,.0,1.,.0,.0,41.)
	geometry(a,key,true,true)
	W.render(a,.0,1.,.0,.0,.1)
	t.check(a.get_node("Body").visible and not a.get_node("Far").visible,"return near "+key)
	a.position=base

func gallery():
	var perch=Vector3(-3.08,.027,8.805)
	for key in ["pheasant","rook","finch","thrush"]:
		var a=zoo.book.model(key)
		zoo.host.add_child(a)
		a.position=perch
		W.render(a,.0,.0,.0,.0)
		geometry(a,key)
		await stills(key,a)
		a.free()

func local_birds():
	var a=zoo.birds[0]
	var n=a.n
	var body=n.get_node("Body")
	var shared=g.zone.crow.find_child("Body",true,false)
	t.check(body.mesh==shared.mesh,"perch and yard share surface")
	var ap=g.zone.animals[1]
	t.check(ap.has_animation("Fly") and ap.has_animation("Takeoff") and ap.has_animation("Glide") and ap.has_animation("Land") and ap.has_animation("Peck"),"town clips")
	var town=g.zone.crow
	var yard=town.position
	var turn=.0;var winged=false
	var wing=town.find_child("West",true,false)
	var last=town.rotation.y
	g.zone.flight=.0
	for j in 488:
		g.zone.life(1./60.,yard)
		ap.advance(1./60.)
		turn=maxf(turn,absf(angle_difference(last,town.rotation.y)))
		last=town.rotation.y
		if wing.visible and j in range(123,145):winged=true
	print("TOWN turn ",rad_to_deg(turn)," landed ",town.position)
	t.check(winged and turn<.15 and town.position.distance_to(yard)<.02 and not wing.visible and ap.assigned_animation=="Peck","town arc and landing")
	var r=preload("res://crow_raider.gd").new()
	g.encounter.add_child(r)
	r.setup(g.encounter,g.START+U*6.,true)
	t.check(r.find_child("Body",true,false).mesh==body.mesh and r.ap.get_animation_library("")==ap.get_animation_library(""),"same model and library on hostile crow")
	var sample=false
	var pilot=r.find_child("West",true,false)
	for i in 80:
		r.tick(1./60.)
		if pilot.visible and absf(pilot.rotation.z)>.226:sample=true
	t.check(sample and pilot.visible,"manual clock advances wing")
	r.fall();r.tick(.066)
	t.check(not r.ap.is_playing(),"no wingbeat after hit")
	r.free()
	var old=zoo.poles
	zoo.poles=[a.from]
	zoo.launch(g,a,true)
	t.check(a.duration>0. and a.to==a.from,"one perch circuit")
	var yaw=n.rotation.y
	var speed=INF;var spin=.0
	var target=a.to
	for i in 144:
		var pos=n.position
		zoo.update_bird(g,a,g.pawn.position,.016,true)
		if a.duration>0. and i>5:
			speed=minf(speed,Vector2(pos.x-n.position.x,pos.z-n.position.z).length()/.016)
			spin=maxf(spin,absf(angle_difference(yaw,n.rotation.y)))
		yaw=n.rotation.y
	print("BANK ",rad_to_deg(spin)," deg, min ",speed," m/s")
	t.check(speed>.5 and speed<12. and spin<.3,"continuous direction on flyback")
	t.check(n.position.distance_to(target)<.01 and a.air<.01 and not body.get_node("West").is_visible_in_tree(),"fold on landing")
	zoo.poles=old

func run():
	await start("wingbeat","wing")
	await calendar(9,799.)
	air.set_weather(g,0,true)
	await warp(g.START)
	local_birds()
	await gallery()
	end()
