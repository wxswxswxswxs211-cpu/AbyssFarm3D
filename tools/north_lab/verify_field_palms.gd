extends "res://verify_hand_room.gd"
# Exercise the shipped camera rigs through both bolt and magazine movement.
var source=false
var check_now=false
var seen=0
var owner_sk
var arms
var bind=[]
var patches=[]
var stamp=""

func attach(id):
	var i=g.guns.equipped
	var m=g.guns.views[i].find_child("Hand_Mesh",true,false) if i==0 else g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	if owner_sk and not source:owner_sk.skeleton_updated.disconnect(trace)
	arms=m
	owner_sk=m.get_node(m.skeleton)
	bind.clear();patches.clear()
	var faces=0
	for j in m.skin.get_bind_count():
		var label=m.skin.get_bind_name(j)
		bind.append([owner_sk.find_bone(label) if label!="" else m.skin.get_bind_bone(j),m.skin.get_bind_pose(j)])
	for j in m.mesh.get_surface_count():
		if i!=0 and m.mesh.surface_get_material(j).resource_name not in ["Forearm","Gloves"]:continue
		var ar=m.mesh.surface_get_arrays(j)
		var indices=ar[Mesh.ARRAY_INDEX]
		faces+=indices.size()/3
		var v=ar[Mesh.ARRAY_VERTEX]
		var b=ar[Mesh.ARRAY_BONES]
		var w=ar[Mesh.ARRAY_WEIGHTS]
		var valid=v.size()*4==b.size() and w.size()==b.size()
		for k in v.size():
			var total=0.
			for l in 4:
				total+=w[k*4+l]
				valid=valid and b[k*4+l]>=0 and b[k*4+l]<bind.size()
			valid=valid and v[k].is_finite() and absf(total-1.)<.0003
		t.check(valid,"normalised skin "+id+"/"+str(j))
		patches.append(ar)
	print("RIG ",id," faces ",faces)
	if not source:
		t.check(faces<900 and faces>=200,"compact joined hands "+id)
		owner_sk.skeleton_updated.connect(trace)

func trace():
	if not check_now:return
	check_now=false
	seen+=1
	var poses=[]
	for joint in bind:poses.append(owner_sk.get_bone_global_pose(joint[0])*joint[1])
	var scale_x=arms.global_transform.basis.x.length()
	var valid=true
	var largest=0.
	var tip=0.
	var seam={}
	var tied=0
	for patch in patches:
		var v=patch[Mesh.ARRAY_VERTEX]
		var b=patch[Mesh.ARRAY_BONES]
		var w=patch[Mesh.ARRAY_WEIGHTS]
		var c=patch[Mesh.ARRAY_COLOR]
		var tri=patch[Mesh.ARRAY_INDEX]
		var xs=PackedVector3Array()
		for i in v.size():
			var p=Vector3.ZERO
			for k in 4:
				var slot=i*4+k
				p+=(poses[b[slot]]*v[i])*w[slot]
			xs.append(p)
			valid=valid and p.is_finite()
			if seam.has(v[i]):
				valid=valid and p.distance_to(seam[v[i]])*scale_x<.0001
				tied+=1
			else:seam[v[i]]=p
		for i in range(0,tri.size(),3):
			for k in 3:
				var a=tri[i+k];var h=tri[i+(k+1)%3]
				var stretch=xs[a].distance_to(xs[h])*scale_x
				largest=maxf(largest,stretch)
				if (arms.name=="Hand_Mesh" and minf(c[a].g,c[h].g)>.72) or (arms.name!="Hand_Mesh" and absf(v[a].x)>.605):tip=maxf(tip,stretch)
	if stamp.ends_with("idle") or tip>.113:print("PIECE ",stamp," mesh ",largest," palm ",tip," ties ",tied)
	t.check(valid and largest<.25 and tip<.113 and (patches.size()==1 or tied>=12),"no pulled knuckles or open cuff "+stamp)

func pose(id,key,photo=true):
	stamp=filter+id+"_"+key
	check_now=not source
	var count=seen
	await frame(.08)
	# The shotgun keeps its rest pose on some frames. There is no
	# skeleton_updated signal when all bones stayed still.
	if check_now:trace()
	if not source:t.check(seen==count+1,"sampled "+stamp)
	if photo:await picture(id+"_"+key)

func weapon(id):
	await equip(id)
	var fx=g.guns
	attach(id)
	await pose(id,"idle")
	var focus=InputEventMouseButton.new()
	focus.button_index=MOUSE_BUTTON_RIGHT
	focus.pressed=true
	fx.input(focus)
	await frame(.33)
	await pose(id,"ads")
	focus.pressed=false;fx.input(focus)
	fx.inspect_weapon()
	for n in range(1,10):
		fx.tick(fx.duration*.1)
		await pose(id,"roll"+str(n),n in [3,6])
	fx.stop()
	fx.ammo[fx.equipped].rounds=0
	if id=="double12":g.slots.buck12="p3"
	fx.reload(false)
	t.check(fx.mode=="reload","begin "+id)
	var dt=fx.duration*.025
	for n in range(1,40):
		fx.tick(dt)
		await pose(id,"load"+str(n),n in [6,8,11,16,21,26,31,36])
	fx.stop()
	if not source:owner_sk.skeleton_updated.disconnect(trace)
	owner_sk=null

func run():
	var flags=OS.get_cmdline_user_args()
	if not flags.has("--hand-room") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	source=flags.has("--before")
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene
	t.g=g
	await t.wait_frames(4)
	await t.wait_frames(5)
	g.set_physics_process(false)
	g.pawn.position=Vector3(0,.03,2.54)
	g.yaw=0.;g.pawn.rotation.y=0.;g.pitch=-.086
	g.zone.shift.set_time(800.)
	if not source:
		hand_shell(g.skin)
		hand_shell(g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0])
	for side in 2:
		filter=("old_" if source else "palm_")+("l_" if side else "r_")
		if side:press(KEY_Y)
		g.slots.glove="hands" if side else "world"
		for id in ["sling1","sling2","double12"]:await weapon(id)
		for id in ["pistol","axe","glass","opener","knife"]:
			await equip(id)
			await picture(id)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)

func hand_shell(body):
	var m=body.mesh
	for k in m.get_surface_count():
		if m.surface_get_material(k).resource_name!="Gloves":continue
		var a=m.surface_get_arrays(k)
		var v=a[Mesh.ARRAY_VERTEX]
		var b=a[Mesh.ARRAY_BONES]
		var w=a[Mesh.ARRAY_WEIGHTS]
		var indices=a[Mesh.ARRAY_INDEX]
		var edge_count={}
		var skins={}
		var shared=true
		for i in range(0,indices.size(),3):
			for j in 3:
				var u=indices[i+j]
				var next=indices[i+(j+1)%3]
				var x=Vector3i((v[u]*10000.).round())
				var y=Vector3i((v[next]*10000.).round())
				var edge=[x,y] if x<y else [y,x]
				edge_count[edge]=edge_count.get(edge,0)+1
				var links={}
				for t_ in 4:
					if w[u*4+t_]>.001:links[b[u*4+t_]]=w[u*4+t_]
				if skins.has(x) and skins[x]!=links:shared=false
				skins[x]=links
		var closed=true
		for edge in edge_count:
			var p=Vector3(edge[0]+edge[1])*.00005
			if absf(p.x)>.605 and edge_count[edge]!=2:closed=false
		# World hands keep the continuous anatomical wrist. Every boundary
		# edge belongs to the forearm. First person has a separate compact mesh.
		var anatomical=body==g.skin and preload("res://field_apparel.gd").relaxed(g)
		var expected=(1144 if g.female else 1152) if anatomical else 304
		if anatomical:
			var wrist={}
			for index in m.get_surface_count():
				if m.surface_get_material(index).resource_name!="Forearm":continue
				for point in m.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]:
					wrist[Vector3i((point*10000.).round())]=true
			var boundary=0
			for e in edge_count:
				if edge_count[e]==2:continue
				boundary+=1
				if edge_count[e]!=1 or not wrist.has(e[0]) or not wrist.has(e[1]):closed=false
			t.check(boundary==(44 if g.female else 40),"only the two wrist loops remain")
		t.check(indices.size()/3==expected and closed,"joined pad, two hands and no open tip")
		t.check(shared,"matching left and right weights along welded knuckle seams")
		return
	t.check(false,"missing hand surface")
