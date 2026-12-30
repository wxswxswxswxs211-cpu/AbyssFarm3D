extends "res://verify_fever_fits.gd"
const Hands=preload("res://fever_hands.gd")
const CAST=[["watch_queue",0],["port_flat",0],["west_avenue_0_1",0],["cedar_road",0],
	["port_fire",2],["anvil_outlet",2],["anvil_apron",2],["port_police",1],
	["watch_surgery",1],["mirth_bandstand",0],["rail",5],["lorry",4],["bridge_mall",5],["span_market",5]]

func digits(b,side):
	var suffix="_l" if side>0 else "_r"
	var result=[]
	for name in Hands.CHAINS:
		for n in 3:result.append(name+"_0"+str(n+1)+suffix)
	return result

func skin(b,base,layer,unseen):
	var hand=0
	var mesh=b.fit.frames[0].mesh
	var a=mesh.surface_get_arrays(0)
	var c=a[Mesh.ARRAY_COLOR]
	var bones=mesh.resource_name+"/"
	var id=base+str(layer)
	var use={}
	var good=true
	var bind=b.fit.book.skin
	for k in c.size():
		if roundi(c[k].r*63.)!=16:continue
		var side=1 if a[Mesh.ARRAY_VERTEX][k].x>0 else -1
		var code=roundi(c[k].b*16.)
		if not (code==(2 if side>0 else 1)):good=false
		var sum_weight=.0
		for n in 4:
			var weight=a[Mesh.ARRAY_WEIGHTS][k*4+n]
			sum_weight+=weight
			if weight>.015:
				var joint=a[Mesh.ARRAY_BONES][k*4+n]
				var name=bind.get_bind_name(joint)
				if not name:name=b.sk.get_bone_name(bind.get_bind_bone(joint))
				use[name]=1
		good=good and absf(sum_weight-1.)<.002
	for k in range(0,a[Mesh.ARRAY_INDEX].size(),3):
		if roundi(c[a[Mesh.ARRAY_INDEX][k]].r*63.)==16:hand+=1
	t.check(good and hand>99,"no opposite arm influences "+id)
	for side in [-1,1]:
		for key in digits(b,side):t.check(use.has(key),"weighted "+key+" "+id)
	if not unseen.has(bones):
		print("DIGITS ",bones,layer," ",hand," ",a[Mesh.ARRAY_INDEX].size()/3," ",use.size())
		unseen[bones]=true
	return hand

# Look at the same pose relative to the hand so that arm length,
# handedness and the actor's turn cannot hide a deformed silhouette.
func station(b,s,side):
	var f=Vector3(side*.835,-.508,.211).normalized()
	var up=Vector3(side*.52,.854,-.002).normalized()
	var axes=Basis(up.cross(f)*side,up,f).orthonormalized()
	var rest=b.gait.rest["hand"+s]
	return b.sk.global_transform*b.gait.pose("hand"+s)*rest.affine_inverse()*Transform3D(axes,rest.origin)

func closeup(b,side,label,dorsal):
	var m=station(b,"_l" if side>0 else "_r",side)
	var target=m*Vector3(-.007,-.012,.066)
	var dir=(m.basis*Vector3(-.33,1. if dorsal else -1.,.354)).normalized()
	var up=(m.basis*Vector3.BACK).normalized()
	if not photos:return
	# Isolate the static review camera. Never touch the pose or joint scale.
	cam.look_at_from_position(target+dir*(.596 if b.combat.anvil() and side>0 else .485),target,up)
	cam.fov=36.
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(album+"/"+prefix+label+".jpg",.982)==OK,"frame "+label)

func articulation(b,id):
	var guard=Fight.Anvil
	var large=b.combat.anvil()
	b.combat.hand=1.
	b.attack=guard.DRIVE if large else "横挠"
	var closed=.0;var rest=.0;var step=.0
	var last=Vector3.INF
	for i in 41:
		var p=i*.025
		b.pose("strike",p,.0,.02)
		var sign_x=1.
		var m=station(b,"_l",sign_x)
		var scale=1.342 if large else .907 if b.fit.female else 1.
		var marker=b.gait.rest.hand_l.origin+Vector3(.835,-.508,.211).normalized()*(.168*scale)
		var world=b.sk.global_transform*b.gait.pose("ring_03_l")*b.gait.rest.ring_03_l.affine_inverse()*marker
		var local=m.affine_inverse()*world
		if i==0:rest=local.length()
		if i==24:closed=local.length()
		if i:step=maxf(step,last.distance_to(local))
		last=local
		if i in [0,14,24] and id in ["port_flat","anvil_outlet","anvil_apron","port_fire","port_police","watch_queue"]:
			await closeup(b,1.,id+"_"+str(i),false)
			if i!=14:await closeup(b,1.,id+"_up"+str(i),true)
	print("FLEX ",id," ",rest," ",closed," max local ",step)
	t.check(closed<rest*.922 and closed>rest*.27,"index pair closes "+id)
	t.check(step<.044,"knuckles remain attached "+id)

func palms(b,id):
	for level in 3:
		b.fit.show_level(level)
		if id=="span_market":b.pose("cling",.0,.0,.0)
		else:b.pose("idle",.0,.0,.0)
		var s=supports(b)
		t.check(s.hands.min()>-.013 and s.hands.max()<.016,"palm support "+id+str(level))
		print("CONTACT ",id," ",level," ",s.hands)
		if level==0:
			var w=b.joint("hand_l")
			await view(id+"_low",w+Vector3.FORWARD*.058,w+Vector3(-.481,.235,-.331),27.)

func run():
	if not OS.get_cmdline_user_args().has("--hand-motion") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless";prefix="contact_"
	mount()
	var unseen={}
	for pair in CAST:
		var id=pair[0]
		var b=actor(id,pair[1])
		var last=100000
		for i in 3:
			b.fit.show_level(i)
			var count=skin(b,id,i,unseen)
			t.check(count<last,"reduction "+id)
			last=count
		b.fit.show_level(0)
		if b.kind>=4:await palms(b,id)
		else:await articulation(b,id)
		clear()
	var a=actor("anvil_apron",2)
	var other=actor("anvil_works",2,Vector3.LEFT*2.)
	var parked=other.gait.pose("pinky_03_l")
	a.attack=Fight.Anvil.DRIVE
	a.pose("strike",.381,.0,.04)
	t.check(parked.is_equal_approx(other.gait.pose("pinky_03_l")),"shared mesh, separate joint positions")
	a.shed(2,self)
	a.set_cuts(2,false,"横挠")
	a.pose("stagger",.43,.0,.05)
	t.check(a.pieces.size()==1,"staff jacket and hand detach once")
	var mesh=a.pieces[0].node.mesh
	a.pose("idle",.0,.0,.2)
	t.check(mesh==a.pieces[0].node.mesh,"detached silhouette stable")
	clear();stage.free();await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
