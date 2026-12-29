extends "res://verify_field_route.gd"
const S=preload("res://red_squirrel.gd")
const X=Vector3.RIGHT
const Z=Vector3.BACK

func budget(root,label,maximum:int):
	var faces=0;var verts=0;var batches=0
	var ok=true;var cloth=null
	for m in [root]+root.find_children("*","MeshInstance3D",true,false):
		if not m is MeshInstance3D or not m.is_visible_in_tree():continue
		var mesh=m.mesh
		for j in mesh.get_surface_count():
			var mat=mesh.surface_get_material(j)
			if not cloth:cloth=mat
			var arrays=mesh.surface_get_arrays(j)
			batches+=1
			var count=arrays[Mesh.ARRAY_VERTEX].size()
			faces+=arrays[Mesh.ARRAY_INDEX].size()/3
			verts+=count
			ok=ok and cloth==mat and arrays[Mesh.ARRAY_TEX_UV].size()==count
			for v in arrays[Mesh.ARRAY_VERTEX]:
				if not v.is_finite():ok=false
	print("PROFILE ",label," faces=",faces," vertices=",verts," surfaces=",batches)
	t.check(faces>25 and faces<=maximum and ok and verts<faces*1.3+48,label+" indexed geometry")
	t.check(cloth and cloth.albedo_texture and cloth.albedo_texture.get_image().has_mipmaps(),label+" shared mip chain")
	return cloth

func pose_dog(n,ap,clip,at):
	ap.stop(true)
	ap.play(clip,.0)
	ap.advance(.0)
	ap.seek(ap.current_animation_length*at,true)
	ap.advance(.0);ap.pause()

func gait(n,ap):
	var mesh=n.find_child("Animal_Dog",true,false)
	var rig=mesh.get_node(mesh.skeleton)
	var raw=mesh.mesh.surface_get_arrays(0)
	var p=raw[Mesh.ARRAY_VERTEX]
	var ids=raw[Mesh.ARRAY_BONES]
	var weights=raw[Mesh.ARRAY_WEIGHTS]
	var index=raw[Mesh.ARRAY_INDEX]
	var normal=true
	for i in p.size():
		var s=.0
		for k in 4:
			s+=weights[4*i+k]
			if ids[4*i+k]>=mesh.skin.get_bind_count():normal=false
		if absf(s-1.)>.0002:normal=false
	t.check(normal,"normalized weights")
	for clip in ["Idle","Alert","Run","Walk","Trot"]:
		var min_y=INF
		var extent=.0;var previous=Vector3.INF
		var dist=.0
		var valid=ap.has_animation(clip)
		for i in 15:
			pose_dog(n,ap,clip,(i+.05)/15.)
			var frame=[]
			for k in mesh.skin.get_bind_count():
				frame.append(rig.get_bone_global_pose(mesh.skin.get_bind_bone(k))*mesh.skin.get_bind_pose(k))
			var foot=frame[8]*Vector3(.0714,.018,-.17)
			if previous.is_finite():dist+=foot.distance_to(previous)
			previous=foot
			var pts=PackedVector3Array()
			for k in p.size():
				var q=(frame[ids[k*4]]*p[k])*weights[k*4]
				if weights[k*4+1]>0.:q+=(frame[ids[k*4+1]]*p[k])*weights[k*4+1]
				pts.append(q)
				min_y=minf(min_y,q.y)
				valid=valid and q.is_finite()
			for j in range(0,index.size(),3):
				for k in 3:extent=maxf(extent,pts[index[j+k]].distance_to(pts[index[j+(k+1)%3]]))
		print("MOTION ",clip," low=",min_y," span=",extent," paw=",dist)
		t.check(valid and min_y>-.048 and extent<.242,"no spikes "+clip)
		if clip in ["Run","Walk","Trot"]:t.check(dist>.14,"feet travel "+clip)

func portrait(name,n,dir,aim,height,fov):
	if photos:
		await t.wait_frames(3)
		await t.wait_pose()
	var eye=n.position+n.basis*dir+U*height
	await show_at(name,eye,n.position+n.basis*aim,fov)

func dogs():
	var a=g.zone.dog
	var b=zoo.chase.dog
	var first=budget(a,"yard",1575)
	var second=budget(b,"hill",1540)
	t.check(first==second and g.zone.shepherd.dog_mesh.size()==2 and g.zone.shepherd.dog_mesh[true]!=g.zone.shepherd.dog_mesh[false],"separate coats, same atlas")
	var ap=g.zone.animals[0]
	gait(a,ap)
	gait(b,zoo.chase.stride)
	for dir in [Z,-Z,X,-X]:
		for k in 101:g.zone.life(.016,a.position+dir*3.2)
		t.check((-a.basis.z).dot(dir)>.997 and ap.assigned_animation=="Alert","turn toward "+str(dir))
	g.zone.life(.04,a.position+Z*30.)
	t.check(ap.assigned_animation=="Idle","relax")
	a.rotation.y=1.994
	pose_dog(a,ap,"Idle",.16)
	await portrait("store",a,Vector3(1.3,.0,-1.59),U*.393,.603,28.)
	await portrait("face",a,Vector3(.877,.0,-1.343),Vector3(.0,.536,-.315),.621,21.)
	pose_dog(a,ap,"Alert",.4)
	await portrait("alert",a,Vector3(1.8,.0,-.787),U*.388,.434,30.)
	var bp=zoo.chase.stride
	pose_dog(b,bp,"Idle",.284)
	await portrait("edge",b,Vector3(-1.431,.0,-1.13),U*.377,.522,32.)
	for i in 4:
		pose_dog(b,bp,"Run",i*.25+.09)
		await portrait("rush"+str(i),b,Vector3(-1.81,.0,-.751),U*.343,.441,31.)

func acorn():
	var s=zoo.nuts[0]
	var n=s.n
	s.phase=0.;s.alert=.0;s.height=.0;s.flip=.0;s.time=.728
	S.move(g,s,.744,9.,.016)
	var near=budget(n,"red",1210)
	t.check(n.get_node("Body").visible and not n.get_node("Distant").visible,"close")
	await portrait("wood",n,Vector3(-.796,.0,-.783),U*.141,.224,19.)
	S.move(g,s,.785,22.,.016)
	t.check(n.get_node("Distant").visible and not n.get_node("Body").visible,"distant")
	t.check(budget(n,"far",112)==near,"one shared fur map")
	S.move(g,s,.788,19.,.016)
	t.check(n.get_node("Distant").visible,"hysteresis")
	s.time=PI/1.826-.012
	S.move(g,s,1.,8.,.012)
	t.check(n.get_node("Body").rotation.x>.72 and n.get_node("Body/Hazel").visible,"balance on hind legs")
	t.check(budget(n,"sitting",1152)==near,"no extra maps")
	await portrait("pause",n,Vector3(-.631,.0,-.737),U*.146,.181,21.)
	var worst=.0;var spin=.0;var down=false
	for i in 297:
		var before=n.position
		var old=n.basis.get_rotation_quaternion()
		S.move(g,s,1.+i*.016,1.2 if i<75 else 9.,.016)
		if i==38:
			await show_at("up",n.position+s.axis*.721+s.axis.cross(U)*.677-U*.111,n.position+U*.03,31.)
		if i==70:
			t.check(s.height>.935 and (-n.basis.z).dot(U)>.992,"ascend")
		if i>=75:s.alert=.0
		if i==139:
			down=(-n.basis.z).dot(U)<-.965
			await show_at("down",n.position+s.axis*.992+s.axis.cross(U)*.632-U*.141,n.position+U*.037,33.)
		worst=maxf(worst,n.position.distance_to(before))
		spin=maxf(spin,rad_to_deg(n.basis.get_rotation_quaternion().angle_to(old)))
	print("TRUNK ",worst," spin=",spin)
	t.check(down and s.height==0.,"turn down and land")
	t.check(worst<.154 and spin<46.,"no jump at root or inversion")

func run():
	await start("guard-coat","coat")
	await calendar(8,793.)
	air.set_weather(g,0,true)
	await warp(g.START)
	t.check(zoo.chase.state!="away","chase near woods")
	await dogs()
	await acorn()
	end()
