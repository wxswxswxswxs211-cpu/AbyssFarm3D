extends SceneTree
# Use the real skeleton and pose stack, plus the daylight scene for visual
# comparisons. Never open a player save or save new progress.
var t=preload("res://checks.gd").new()
var g
var s
var gpu=false
var prefix=""
var poses={}
var near_poses={}
var snap=""
var out=""
var camera_bind:Skin
var eye:Skeleton3D

func _initialize():call_deferred("run")

var profile={}
var samples=[]
func project(p):
	return Vector2i(roundi(p.x*500.),roundi(p.y*500.))

func skin_probe():
	profile.clear();samples.clear()
	var mesh=g.skin.mesh
	var skin=g.skin.skin
	for i in mesh.get_surface_count():
		var role=mesh.surface_get_material(i).resource_name
		if role not in ["Face","Gloves","Forearm"]:continue
		var a=mesh.surface_get_arrays(i)
		var points=a[Mesh.ARRAY_VERTEX]
		var bones=a[Mesh.ARRAY_BONES]
		var weights=a[Mesh.ARRAY_WEIGHTS]
		var dim=bones.size()/points.size()
		var morphs=mesh.surface_get_blend_shape_arrays(i)
		var p=points.duplicate()
		for j in morphs.size():
			var v=g.skin.get_blend_shape_value(j)
			if is_zero_approx(v):continue
			var q=morphs[j][Mesh.ARRAY_VERTEX]
			for k in p.size():p[k]+=(q[k]-points[k])*v
		if role=="Face":
			# Rasterize the actual selected nose, brow and jaw in their
			# own bind space, keeping the furthest forward triangle.
			var idx=a[Mesh.ARRAY_INDEX]
			for tri in range(0,idx.size(),3):
				var a0=p[idx[tri]]
				var a1=p[idx[tri+1]]
				var a2=p[idx[tri+2]]
				if maxf(a0.y,maxf(a1.y,a2.y))<1.502 or maxf(a0.z,maxf(a1.z,a2.z))<-.044:continue
				var mn=project(a0.min(a1).min(a2));var mx=project(a0.max(a1).max(a2))
				var normal=(a1-a0).cross(a2-a0)
				if absf(normal.z)<.000000001:continue
				for u in range(mn.x,mx.x+1):
					for v in range(mn.y,mx.y+1):
						var pt=Vector2(u,v)*.002
						var u1=((pt.x-a0.x)*(a2.y-a0.y)-(pt.y-a0.y)*(a2.x-a0.x))/normal.z
						var u2=((a1.x-a0.x)*(pt.y-a0.y)-(a1.y-a0.y)*(pt.x-a0.x))/normal.z
						if minf(u1,u2)<-.001 or u1+u2>1.001:continue
						var front=a0.z+((a0.x-pt.x)*normal.x+(a0.y-pt.y)*normal.y)/normal.z
						var key=Vector2i(u,v)
						profile[key]=maxf(front,profile.get(key,-1.))
			continue
		for j in p.size():
			if p[j].x<=0.:continue
			var terms=[]
			for k in dim:
				var at=j*dim+k
				var w=weights[at]
				if w<.0005:continue
				var b=bones[at]
				var name_=skin.get_bind_name(b)
				terms.append([g.rig.find_bone(name_) if name_ else skin.get_bind_bone(b),skin.get_bind_pose(b),w])
			samples.append([p[j],terms,role])

func touch(sk,d):
	var inv=d.frame.affine_inverse()
	var gap=2.
	var bottom=3.
	var point=Vector3.ZERO
	var role=""
	for row in samples:
		var pt=row[0]
		var at=Vector3.ZERO
		for term in row[1]:at+=sk.get_bone_global_pose(term[0])*(term[1]*pt)*term[2]
		var q=inv*at
		var k=project(q)
		if not k in profile or q.y<1.508:continue
		if absf(q.x)<.045:bottom=minf(bottom,q.y)
		var d0=q.z-profile[k]
		if d0<gap:gap=d0;point=q;role=row[2]
	d.gap=gap
	d.lower=bottom
	if snap.begins_with("cold") or snap.begins_with("wipe"):return
	print("SKIN ",prefix,"/",snap," ",role," d",snappedf(gap*1000.,.1)," at ",point," low ",bottom)

func measured(sk,store):
	if not snap:return
	var frame=sk.get_bone_global_pose(sk.find_bone("head"))*sk.get_bone_global_rest(sk.find_bone("head")).affine_inverse()
	var d={"frame":frame}
	for bone in ["hand_l","pinky_flex1_l","middle_flex2_l","lowerarm_l","upperarm_l","head","foot_l","foot_r","spine_03"]:
		var v=sk.get_bone_global_pose(sk.find_bone(bone))
		d[bone]=v
	if sk==g.rig and s.reach>.815:
		if not store.has(snap):touch(sk,d)
		else:return
	store[snap]=d

func settle():
	for j in 3:await process_frame

func image(label):
	if not gpu:return
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if out!="":t.check(im.save_png(out.path_join(prefix+"_"+label+".png"))==OK,"snapshot "+prefix+"/"+label)

func front(side=false):
	g.first=false
	g.portrait=false
	g.camera_tick(.055)
	g.actor.show()
	g.body_shadow.invalidate()
	g.body_shadow.sync(g)
	g.cam.fov=31.
	var p=s.mist.lips(g)
	var frame=g.rig.global_basis.orthonormalized()
	g.cam.look_at_from_position(p+frame*(Vector3(-.824,.04,.431) if side else Vector3(.354,.013,1.084)),p+frame*Vector3(0.,-.068,.063))
	g.ui.hide()

func stage(key,move,seconds,angle=false):
	s.finish();s.hands_clear=true;s.glance_only=false;s.body_mix=1.
	s.idle=1.;s.inhale=.0;s.shift=0.;s.scan=0.
	s.illness.sweat=float(move=="wipe");s.illness.flush=float(move=="feverish")
	s.washed=0.
	if move:
		s.begin(move)
		s.variant=0
		if move!="wipe":s.track=move+("_f0" if g.female else "_m0")
		s.performance(seconds)
	s.expression(0.)
	snap=key
	front(angle)
	await settle()
	front(angle)
	await settle()
	t.check(poses.has(key),"living rig sampled "+prefix+" "+key)
	await image(key)

func hand_test(key,kind,seconds):
	await stage(key,kind,seconds)
	if not poses.has(key):return
	var p=poses[key]
	var wrist=p.frame.affine_inverse()*p.hand_l.origin
	var finger=p.frame.affine_inverse()*p.pinky_flex1_l.origin
	print("CONTACT ",prefix," ",key," hand ",wrist," palm ",finger)
	var target_y=1.692 if kind=="wipe" else 1.538
	t.check(absf(wrist.y-target_y)<.022 and wrist.z>.042 and wrist.z<.134,"contact point "+key)
	t.check(p.gap>=.0 and p.gap<.039,"hand clear of nose and brow "+key)
	if kind=="wipe":t.check(p.lower>1.649,"eyes clear "+key)
	t.check((finger-wrist).x<-.023,"hand crosses the face "+key)
	g.first=true
	g.camera_tick(.05)
	s.show(.033)
	await settle()
	t.check(g.hand_view.visible and near_poses.has(key),"first person "+key)
	var match_pose=near_poses.has(key) and eye.find_bone("middle_flex2_l")>=0
	if match_pose:
		var near=near_poses[key]
		var a=p.hand_l.basis.inverse()*p.middle_flex2_l.basis
		var b=near.hand_l.basis.inverse()*near.middle_flex2_l.basis
		match_pose=a.is_equal_approx(b) or a.get_rotation_quaternion().angle_to(b.get_rotation_quaternion())<.012
	t.check(s.near_skin.skin==camera_bind and match_pose,"same finger bend and stable camera binding "+key)
	await image("near_"+key)
	g.first=false
	g.camera_tick(.05)
	s.show(.0)
	t.check(s.near_skin.skin==camera_bind,"return camera wrist bind "+key)
	t.check(not g.hand_view.visible,"world view cleanup "+key)

func vapour():
	s.finish();s.expression(0.)
	await stage("winter","",0.,true)
	s.mist.clear();s.mist.rng.seed=863
	var start=s.mist.total
	for i in 22:s.mist.tick(g,.018,.512+i*.003,-12.,0.)
	t.check(s.mist.total-start>=3 and s.mist.living>=3,"plume leaving head")
	await settle();await image("vapour")
	g.first=true;g.camera_tick(.15)
	s.mist.tick(g,.05,.1,20.,0.)
	await settle();await image("air")
	t.check(s.mist.living==0,"third person cloud removed on view change")
	for i in 22:s.mist.tick(g,.018,.512+i*.003,-12.,0.)
	await settle();await image("breath")
	s.mist.clear()
	g.first=false

func sweep_contact():
	for kind in ["cold","wipe"]:
		var margin=1.
		var gap=0.
		s.finish();s.hands_clear=true;s.glance_only=false;s.body_mix=1.
		s.begin(kind);s.variant=0
		var wrist_path=[]
		var highest=.0
		var at=""
		var elbow=.0
		var shoulder=.0
		var err=0
		for i in (36 if kind=="cold" else 60):
			snap=kind+str(i)
			s.performance(1./30.)
			s.expression(.0333)
			await process_frame
			if not poses.has(snap):await process_frame
			if not snap in poses:err+=1;continue
			var data=poses[snap]
			if "gap" in data:
				if data.gap<margin:
					margin=data.gap;at=snap
				if s.reach>.98:gap=maxf(gap,data.gap)
			if wrist_path:
				var prior=wrist_path.back()
				var next=rad_to_deg(data.hand_l.basis.get_rotation_quaternion().angle_to(prior.basis.get_rotation_quaternion()))
				highest=maxf(highest,next)
			if i>0 and kind+str(i-1) in poses:
				var old=poses[kind+str(i-1)]
				elbow=maxf(elbow,rad_to_deg(data.lowerarm_l.basis.get_rotation_quaternion().angle_to(old.lowerarm_l.basis.get_rotation_quaternion())))
				shoulder=maxf(shoulder,rad_to_deg(data.upperarm_l.basis.get_rotation_quaternion().angle_to(old.upperarm_l.basis.get_rotation_quaternion())))
			wrist_path.append(data.hand_l)
		print("PATH ",prefix," ",kind," nearest ",margin," ",at," gap ",gap," rotation ",highest," missing ",err," sh ",shoulder," elbow ",elbow)
		t.check(err==0 and margin>.0 and margin<.028 and gap<.05,"sampled palm path "+kind)
		t.check(maxf(highest,maxf(elbow,shoulder))<39.,"no palm roll discontinuity "+kind)
		s.finish()
	snap=""

func body(index):
	prefix=["ilya","lan","chuan","mira"][index]
	g.identity.use_style(g.identity.choose(index%2,1 if index in [1,2] else 0))
	g.actor_change()
	g.anim.play("idle",0.);g.anim.seek(.08,true);g.anim.pause()
	g.rig.skeleton_updated.connect(measured.bind(g.rig,poses))
	eye=g.hand_view.get_child(0).find_children("*","Skeleton3D",true,false)[0]
	eye.skeleton_updated.connect(measured.bind(eye,near_poses))
	var mesh=s.near_skin.mesh
	for i in mesh.get_surface_count():
		t.check(mesh.surface_get_material(i).resource_name!="Cilia","no view lashes "+str(i))
	camera_bind=s.near_skin.skin
	t.check(camera_bind.get_bind_count()==g.skin.skin.get_bind_count() and eye.find_bone("middle_flex2_l")>=0 and mesh.resource_name=="ArticulatedHand","articulated camera bind and response "+prefix)
	poses.clear();near_poses.clear()
	skin_probe()
	await settle()
	await stage("rest","",0.)
	snap="alive";s.inhale=.95;s.shift=.78;s.scan=.98
	await settle()
	if poses.has("rest") and poses.has("alive"):
		var a=poses.rest
		var b=poses.alive
		for foot in ["foot_l","foot_r"]:
			t.check(a[foot].origin.distance_to(b[foot].origin)<.0005,"no idle skating "+foot)
		t.check(a.head.origin.distance_to(b.head.origin)>.002 and a.head.basis.z.angle_to(b.head.basis.z)>.04,"weight shift and glance")
	await image("alive")
	await hand_test("cough","cold",.376)
	await stage("cough_side","cold",.376,true)
	await stage("malaise","feverish",.69)
	await stage("raise","wipe",.33)
	await hand_test("brow","wipe",.546)
	await hand_test("arc","wipe",.865)
	await stage("pass","wipe",.865,true)
	await hand_test("release","wipe",1.216)
	await stage("lower","wipe",1.52)
	await vapour()
	if not gpu:await sweep_contact()
	g.slots.glove="used"
	g.slots.cap="head"
	g.refresh()
	await stage("cap_cough","cold",.376)
	await stage("cap_wipe","wipe",.88)
	g.slots.cap="used";g.slots.glove="hands";g.refresh()
	s.restore({})
	snap=""

func run():
	if not OS.get_cmdline_user_args().has("--seasons"):quit(2);return
	gpu=DisplayServer.get_name()!="headless"
	out=OS.get_environment("NORTH_QA_PROOF")
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene
	t.g=g
	for i in 8:await physics_frame
	g.set_physics_process(false)
	g.running_tests=true
	g.active="";g.refresh()
	g.zone.daylight(false)
	g.first=false;g.portrait=false;g.cancel()
	g.ui.hide()
	g.play.posture(0,true)
	g.run=false;g.jumped=false;g.pawn.velocity=Vector3.ZERO
	g.kit.air_here=17.
	g.slots.cap="used"
	g.pitch=0.
	s=g.signs
	s.silent=true
	for index in (2 if gpu else 4):await body(index)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
