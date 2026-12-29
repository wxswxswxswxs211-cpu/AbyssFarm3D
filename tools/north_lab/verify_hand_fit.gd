extends "res://verify_armory.gd"
# Disposable --hand-fit. Test body and view separately, including the mesh
# shared anatomy of a carried item, a gun and ordinary hands.
const Fit=preload("res://sidearm_fit.gd")
const Patch=preload("res://skin_checks.gd")
var frames=0
var maximum=.0
var woman=false
var side=false
var inspect_sk
var sample_armed=false
var snapshot={}
var arm
var cross_checks={}
var fitted_joints=[]
var palm_patch
var sleeve_patch

func shape(mesh):
	var key=mesh.mesh.get_instance_id()
	if key in cross_checks:return
	cross_checks[key]=true
	var edges={}
	var good=true
	var sk=mesh.get_node(mesh.skeleton)
	var cut=[]
	var count=0
	var coverage={}
	for name_ in ["Gloves","Forearm"]:
		var i=Patch.surface(mesh,name_)
		var a=mesh.mesh.surface_get_arrays(i)
		var v=a[Mesh.ARRAY_VERTEX]
		var b=a[Mesh.ARRAY_BONES]
		var w=a[Mesh.ARRAY_WEIGHTS]
		var ix=a[Mesh.ARRAY_INDEX]
		count+=ix.size()/3
		var lip={}
		for j in v.size():
			var weight=0.
			for k in 4:
				var slot=j*4+k
				good=good and b[slot]<mesh.skin.get_bind_count() and w[slot]>=.0
				weight+=w[slot]
				if name_=="Gloves" and w[slot]>.08:
					var part=mesh.skin.get_bind_name(b[slot])
					coverage[part]=coverage.get(part,0)+1
			good=good and v[j].is_finite() and absf(weight-1.)<.00025
			lip[v[j]]=true
		cut.append(lip)
		for j in range(0,ix.size(),3):
			for k in 3:
				var a0=v[ix[j+k]]
				var a1=v[ix[j+(k+1)%3]]
				var edge=[a0,a1] if a0<a1 else [a1,a0]
				edges[edge]=edges.get(edge,0)+1
	var seams=0
	for pt in cut[0]:
		if pt in cut[1]:seams+=1
	var faults=0
	for edge in edges:
		if edges[edge]==2:continue
		for pt in edge:
			var suffix="_r" if pt.x<0. else "_l"
			var wrist=sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
			if (wrist-pt).dot(Fit.rest_frame(sk,signf(pt.x)).z)<.145:
				faults+=1
				if faults<5:print("DART ",edge," ",edges[edge])
				break
	print("MESH ",woman," faces=",count," ring=",seams," boundary=",faults)
	t.check(count>=6392 and count<8400 and good,"skinned finger, nail and sleeve budget")
	t.check(faults==0 and seams==40,"no gap inside or above the wrists")
	for suffix in ["_l","_r"]:
		for finger in ["thumb","index","middle","ring","pinky"]:
			var parent=sk.find_bone("hand"+suffix)
			var chain=parent>=0
			for i in 3:
				var label=finger+"_flex"+str(i+1)+suffix
				var joint=sk.find_bone(label)
				chain=chain and joint>=0 and sk.get_bone_parent(joint)==parent and coverage.get(label,0)>=6
				parent=joint
			t.check(chain,"three weighted segments "+finger+suffix)

func record():
	if not sample_armed or not fp.posed:return
	sample_armed=false
	var binds=[]
	for joint in fitted_joints:
		binds.append(inspect_sk.get_bone_global_pose(joint[0])*joint[1])
	var touching=0
	var shared={}
	var gap=.0
	var valid=true
	var contact=INF
	var forward_pad=Vector3.ZERO
	var pads=0
	var tips={}
	var indexed=Vector3.ZERO
	var closest=INF
	var grip_pt=fp.last_left if side else fp.last_right
	var sleeve_dist=INF
	for patch in [palm_patch,sleeve_patch]:
		var v=patch[Mesh.ARRAY_VERTEX]
		var b=patch[Mesh.ARRAY_BONES]
		var w=patch[Mesh.ARRAY_WEIGHTS]
		var palm=patch==palm_patch
		for j in v.size():
			var p=Vector3.ZERO
			for k in 4:
				var slot=j*4+k
				if w[slot]>.0:p+=(binds[b[slot]]*v[j])*w[slot]
			valid=valid and p.is_finite()
			if palm:shared[v[j]]=p
			elif v[j] in shared:
				touching+=1
				gap=maxf(gap,p.distance_to(shared[v[j]]))
			if (v[j].x>.0)!=side:continue
			var d=p.distance_to(grip_pt)
			if palm:
				if patch[Mesh.ARRAY_TEX_UV][j].x>.65:
					var finger=String(inspect_sk.get_bone_name(fitted_joints[b[j*4]][0])).get_slice("_",0)
					tips[finger]=true
					if finger=="index":indexed+=p
					forward_pad+=p
					pads+=1
				closest=minf(closest,d)
				var local=fp.last_model.affine_inverse()*p-Vector3(0,.042,.015)
				if absf(local.z)<.037 and absf(local.y)<.017:
					var delta=absf(absf(local.x)-.0211)
					contact=minf(contact,delta)
			else:sleeve_dist=minf(sleeve_dist,d)
	var tip=fp.last_model.affine_inverse()*(forward_pad/maxi(1,pads))-Vector3(0,.042,.015)
	snapshot={"tip":tip,"n":tips.size(),"index":indexed,"valid":valid,"gap":gap,"touching":touching,"skin":closest,"cuff":sleeve_dist,"gap_to_panel":contact}

func attach():
	if is_instance_valid(inspect_sk) and inspect_sk.skeleton_updated.is_connected(record):inspect_sk.skeleton_updated.disconnect(record)
	fp=grip(g.hand_view)
	field=grip(g.actor)
	arm=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	inspect_sk=fp.get_skeleton()
	fitted_joints=[]
	for i in arm.skin.get_bind_count():
		var key=String(arm.skin.get_bind_name(i))
		var bone=arm.skin.get_bind_bone(i) if not key else inspect_sk.find_bone(key)
		fitted_joints.append([bone,arm.skin.get_bind_pose(i)])
	inspect_sk.skeleton_updated.connect(record)

func sample(id,label,keep_photo=false):
	snapshot={}
	sample_armed=true
	await frame(.075)
	if sample_armed:record()
	var desc=("left " if side else "right ")+id+" "+label
	t.check(snapshot and fp.posed and field.posed and snapshot.valid and snapshot.gap<.0001 and snapshot.touching==40,"skin "+desc)
	if not snapshot:return
	var fixed=maxf(fp.primary_error,fp.support_error)
	t.check(fixed<.002 and snapshot.skin<.046 and snapshot.cuff>.031,"contact "+desc)
	if id in ["ns_gold","ns_silver"]:
		var centre=snapshot.tip
		t.check(snapshot.n==5 and centre.is_finite(),"five distinct fingertips "+desc+" "+str(centre))
		maximum=maxf(maximum,snapshot.gap_to_panel)
		t.check(snapshot.gap_to_panel<.005,"side panel distance "+desc+" %.2f mm"%(snapshot.gap_to_panel*1000.))
	frames+=1
	if keep_photo:await picture(id+"_"+label)

func cycle(id,shots):
	reset_inventory()
	t.head(g.START,0.,-.06)
	give(id);give(id+"_box")
	if Book.mag(id):give(id+"_clip")
	t.check(g.kit.select(id),"select "+id)
	f.tick(1.);f.stop()
	shape(arm);shape(g.skin)
	t.check(g.skin.mesh.resource_name==Fit.RESULT and arm.mesh.resource_name==Fit.RESULT,"world and camera "+id)
	palm_patch=arm.mesh.surface_get_arrays(Patch.surface(arm,"Gloves"))
	sleeve_patch=arm.mesh.surface_get_arrays(Patch.surface(arm,"Forearm"))
	for name_ in ["Gloves","Forearm"]:
		var i=Patch.surface(g.skin,name_)
		var p=arm.get_active_material(i)
		var z=g.skin.get_active_material(i)
		var ok=p is ShaderMaterial and z is ShaderMaterial
		for key in ["uniform_skin","base","tone","limb_kind","wrapped_palm","palm_fiber"]:
			ok=ok and p.get_shader_parameter(key)==z.get_shader_parameter(key)
		t.check(ok and p.get_shader_parameter("wrapped_palm")== (name_=="Gloves"),"tone "+name_+" "+id)
	f.reload(false)
	t.check(f.mode=="reload","reload "+id)
	var dt=f.duration/12.
	for k in range(1,12):
		f.tick(dt)
		await sample(id,"mag"+str(k),shots and k in [4,8])
	f.tick(5.)
	await sample(id,"ready",shots)
	click(MOUSE_BUTTON_RIGHT)
	g.camera_tick(.45)
	await sample(id,"sights",shots)
	click(MOUSE_BUTTON_RIGHT,false)
	g.camera_tick(.45)
	f.inspect_weapon()
	for i in range(1,8):
		f.tick(f.duration*.125)
		await sample(id,"turn"+str(i),shots and i in [3,5])
	f.stop()
	var inv=g.slots.duplicate()
	await sample(id,"return")
	t.check(g.slots==inv,"hands leave inventory unchanged")

func run():
	await start("hand-fit","fit")
	f=g.guns;g.running_tests=true;g.field_test=false
	await calendar(8,822.)
	air.set_weather(g,0,true)
	g.zone.paint_sky();g.pawn.show()
	var saved=g.slots.duplicate()
	var keys=g.quick.duplicate()
	for gender in 2:
		woman=gender==1
		g.active=""
		g.slots=saved.duplicate()
		g.quick=keys.duplicate()
		var style=g.identity.choose(gender)
		style.height=155 if woman else 195
		style.skin=2 if woman else 1
		style.weight=3 if woman else 0
		g.identity.fitted=true;g.identity.use_style(style)
		g.slots.glove="hands" if woman else "world"
		if woman:
			g.slots.shirt="p4";g.slots.cloth1="top"
		g.actor_change()
		attach()
		clean=g.slots.duplicate();keep=g.quick.duplicate()
		var base=g.skin.mesh
		for which in 2:
			side=which==1
			if g.left_hand!=side:press(KEY_Y)
			filter="fit_"+("w_" if woman else "m_")+("l_" if side else "r_")
			for id in ["ns_gold" if not woman else "ns_silver","ns_1911","ns_akm","ns_derr"]:
				await cycle(id,id not in ["ns_1911","ns_derr"] and (which==gender))
				reset_inventory()
				t.check(g.skin.mesh==base and arm.mesh.resource_name==Fit.RESULT,"continuous survivor mesh "+id)
			t.check(g.left_hand==side,"preserve side")
		if inspect_sk.skeleton_updated.is_connected(record):inspect_sk.skeleton_updated.disconnect(record)
	print("GRIPS ",frames," frames, ",cross_checks.size()," meshes, ",maximum*1000.," mm max nearest deviation")
	t.check(frames==336 and cross_checks.size()>=4,"all view poses and both survivors")
	end()
