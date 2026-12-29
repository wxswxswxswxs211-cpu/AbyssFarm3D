extends "res://verify_frontage.gd"
# Inspect the actual instanced geometry in Forward+. A coincident jamb may
# disappear in a still and flash into view only as the camera moves.
const FLAT=preload("res://housing_block.gd")
# Aperture centre at floor level, width axis, structural head height.
const OPENINGS=[
	[Vector3(-2.2,0,-3.1),Vector3.BACK,2.29],
	[Vector3(2.2,0,-3.1),Vector3.BACK,2.29],
	[Vector3(-5.65,0,-6),Vector3.RIGHT,2.29],
	[Vector3(5.65,0,-6),Vector3.RIGHT,2.29],
	[Vector3(5.65,3.2,-6.35),Vector3.RIGHT,2.31],
	[Vector3(7.45,3.2,-8.9),Vector3.BACK,2.31],
	[Vector3(2.2,3.2,-8.9),Vector3.BACK,2.42]
]
func inspect_jambs(before):
	var house=g.zone.get_node("House14")
	var pieces=[]
	var surfaces={}
	for c in house.get_children():
		if not c is MultiMeshInstance3D:continue
		var mat=c.material_override
		if not mat or not mat.albedo_texture:continue
		if mat.resource_name.begins_with("coat/"):
			surfaces[mat.resource_name.get_slice("/",1)]=true
		for j in c.multimesh.instance_count:
			var pose=c.transform*c.multimesh.get_instance_transform(j)
			pieces.append([pose.origin,pose.basis.get_scale().abs()])
	t.check(pieces.size()>100,"read instance transforms")
	if not before:t.check(surfaces.has_all(["veneer","lime","enamel","lino","linen","aggregate"]),"interior finishes on actual house")
	var flush=0
	for spec in OPENINGS:
		var origin=spec[0]
		var axis=spec[1]
		var normal=axis.cross(Vector3.UP).abs()
		var ends=[]
		var head=-1.
		for pair in pieces:
			var r=pair[0]-origin
			var size=pair[1]
			if absf(r.dot(normal))>.01 or size.dot(normal)<.23:continue
			var across=size.dot(axis)
			var gap=absf(r.dot(axis))
			if size.y>2.23 and size.y<2.46 and absf(gap-.9)<.08 and absf(r.y-size.y*.5)<.01:
				var lap=.9-gap+across*.5
				if absf(lap)<.001:flush+=1
				ends.append(lap)
			if gap<.001 and absf(across-1.95)<.1 and absf(r.y-spec[2])<.1:
				head=spec[2]-r.y+size.y*.5
		var msg=str(origin)+" reveal "+str(ends)+" top "+str(snappedf(head,.001))
		t.check(ends.size()==2,"two wooden sides "+msg)
		if before or ends.size()!=2:continue
		t.check(ends.min()>=.03 and ends.max()<=.055 and head>=.028 and head<=.064,"conceal masonry "+msg)
		t.check(1.8-ends[0]-ends[1]>1.69 and spec[2]-head>2.21,"preserve clearance "+msg)
	t.check(flush==(12 if before else 0),"coincident jambs "+str(flush))

func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	var before=OS.get_cmdline_user_args().has("--before")
	prefix="old_" if before else "new_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	m=g.motor;m.release(g)
	var at=FLAT.ENTRY
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	g.pawn.position=at+Vector3(3.,.02,-3.)
	g.region.ensure(g)
	await t.wait_frames(2)
	sun(false)
	inspect_jambs(before)
	for k in 5:
		await frame(at,Vector3(3.1+k*.19,1.62,-2.62-k*.142),Vector3(2.15,1.44,-4.),"jamb"+str(k))
	await frame(at,Vector3(.06,1.61,-1.23),Vector3(-.17,1.48,-7.33),"lobby")
	await frame(at,Vector3(4.6,1.61,-4.41),Vector3(6.36,1.54,-6.67),"rear")
	await frame(at,Vector3(6.1,4.82,-7.94),Vector3(7.6,4.56,-9.27),"loft")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
