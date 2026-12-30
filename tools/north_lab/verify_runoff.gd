extends "res://verify_aperture_skin.gd"
const Film=preload("res://runoff.gd")

func cycle(r,dt,air=15.,fire=false,rain=0.,snow=0.,line=0.,cap=false,hood=false,visor=false,gloves=false,coat=false,trousers=false,shoes=false):
	r.advance(dt,air,fire,rain,snow,line,cap,hood,visor,gloves,coat,trousers,shoes)

func state(r):
	return [r.face,r.locks,r.ends,r.frost,r.wrists,r.hands,r.shins,r.toes]

func seasons(hz):
	var frame=1./hz
	var r=Film.new()
	for i in 5*hz:cycle(r,frame,17.,false,1.)
	t.check(r.face>r.ends and r.ends>r.locks and r.hands>r.wrists,"rain travels along exposed skin "+str(hz))
	var wet=state(r)
	for i in 2*hz:cycle(r,frame)
	t.check(r.face<wet[0] and r.face>.47 and r.locks>.2,"shelter stops new rain while film remains "+str(hz))
	for i in 9*hz:cycle(r,frame,20.,true)
	t.check(state(r)==state(Film.new()),"hearth evaporates "+str(hz))
	for i in 6*hz:cycle(r,frame,7.,false,1.,0.,0.,true,false,false,true,true,true,true)
	t.check(r.locks==0. and r.face>.31 and r.face<.6 and r.ends>.34,"ear ends and cheeks under wool cap "+str(hz))
	t.check([r.wrists,r.hands,r.shins,r.toes]==[0.,0.,0.,0.],"long sleeves trousers boots and gloves "+str(hz))
	r.reset()
	cycle(r,29.,8.,false,1.,0.,0.,true,false,true)
	t.check(r.face+r.locks+r.ends==0. and r.hands>0.,"visor covers cheeks "+str(hz))
	r.reset()
	cycle(r,23.,8.,false,1.,0.,0.,true,true)
	t.check(r.face+r.locks+r.ends==0.,"balaclava under cap "+str(hz))
	r.reset()
	for i in 2*hz:cycle(r,frame,4.,false,.0,.0,.097)
	t.check(r.toes==1. and r.shins+r.hands+r.face+r.wrists==0.,"ankles only "+str(hz))
	cycle(r,2.,4.,false,.0,.0,.48)
	t.check(r.shins==1. and r.hands==0.,"knees only "+str(hz))
	cycle(r,.8,4.,false,.0,.0,.897)
	t.check(r.hands==1. and r.wrists>.95 and r.face==0.,"deep ford below head "+str(hz))
	cycle(r,1.,4.,false,.0,.0,1.396)
	t.check(r.face>.9 and r.locks==0.,"water under hair "+str(hz))
	cycle(r,.6,4.,false,.0,.0,1.68)
	t.check(state(r)==[1.,1.,1.,0.,1.,1.,1.,1.],"immersed "+str(hz))
	r.reset()
	for i in 21*hz:cycle(r,frame,-8.,false,.0,1.)
	t.check(r.frost>.54 and r.locks<.124 and r.hands<.26,"snow not rain "+str(hz))
	cycle(r,1.,9.)
	t.check(r.frost>.0 and r.locks>.065,"snow melts rather than vanishing "+str(hz))
	return wet

func world():
	g=load("res://review.tscn").instantiate()
	if FileAccess.file_exists(g.auto_path()) or FileAccess.file_exists(g.path_save()):
		g.free();quit(2);return
	root.add_child(g)
	for i in 9:await physics_frame
	t.g=g;g.set_physics_process(false)
	var s=g.signs
	var r=s.runoff
	var k=g.kit
	var before=g.slots.duplicate()
	for id in g.slots:
		if g.slots[id] in ["face","head","feet","hands","top","legs"]:g.slots[id]="used"
	g.refresh();s.restore({})
	var held=k.wet.duplicate()
	var core=k.temperature
	g.zone.shift.air=21.;k.air_here=21.
	k.raining=true;k.outdoors=true;k.hearth_close=false
	for i in 360:r.tick(g,s,1./60.)
	t.check(r.face>.84 and r.ends>.44 and r.locks>.332 and r.hands>.67,"outdoors")
	t.check(held==k.wet and k.temperature==core,"visual film never changes clothing or warmth")
	t.check(g.looks.face_mat.get_shader_parameter("rainfall")>.84,"head reads film")
	t.check(g.looks.under.get_active_material(0).get_shader_parameter("rain_coat").x>.32,"head and groom agree")
	t.check(r.previous.x>.52 and r.previous.y>.69 and r.previous.z>.3 and r.previous.w>.3,"both rig packets")
	var temp=r.face
	k.outdoors=false
	for i in 55:r.tick(g,s,1./60.)
	t.check(r.face<temp and r.face>.65,"overhead cover retains water")
	k.hearth_close=true
	for i in 570:r.tick(g,s,1./60.)
	t.check(r.face+r.locks+r.ends==0. and r.previous==Vector4.ZERO,"fire clears rig packet")
	k.hearth_close=false;k.outdoors=true
	g.slots.ng_cross_apron="head";g.slots.glove="hands";k.wet.glove=62.
	g.refresh()
	for i in 180:r.tick(g,s,1./60.)
	t.check(r.face+r.locks==0. and r.wrists>.18 and r.hands==0.,"full helmet and gloves")
	t.check(absf(r.dye.x-.62)<.001,"sleeve material channels")
	g.slots.ng_cross_apron="used";g.slots.cap="head"
	g.refresh()
	for i in 180:r.tick(g,s,1./60.)
	t.check(r.face>.16 and r.ends>.18 and r.locks==0.,"cap independent of visor")
	var crown=r.locks
	g.slots.cap="used";g.slots.glove="used"
	g.slots.winter_pants="legs"
	g.refresh()
	t.check(r.long_leg and not r.shod and r.hand_id=="" and r.dye.x==0.,"changing layers immediately rebinds both hand rigs")
	for i in 60:r.tick(g,s,1./60.)
	t.check(r.locks>crown and r.hands>.11,"bare hands and scalp exposed after taking off cap")
	r.reset()
	for i in 125:r.tick(g,s,1./60.)
	t.check(r.shins==0. and r.toes>.1,"trousers suppress rainfall only on covered legs")
	k.outdoors=false
	g.slots=before;k.wet=held
	g.refresh();s.restore({})
	t.check(state(r)==state(Film.new()) and r.previous==Vector4.ZERO and g.looks.face_mat.get_shader_parameter("rainfall")==0.,"restore clears previous survivor")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()

func run():
	var opts=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" and opts.has("--seasons"):
		var a=seasons(30)
		var b=seasons(144)
		for j in a.size():t.check(abs(a[j]-b[j])<.0001,"frame independent "+str(j))
		await world()
	elif opts.has("--fitting") and DisplayServer.get_name()!="headless":
		await gallery()
	else:quit(2)

func capture(id):
	var s=g.signs
	s.runoff.publish(g,s)
	await t.wait_frames(4)
	await RenderingServer.frame_post_draw
	var image=ui.room.get_texture().get_image()
	t.check(image.get_size()==RES and image.save_png(proof_path(id))==OK,"capture "+id)
	return image

func measure(no,yes,id,aim):
	var change=Vector2i.ZERO
	var samples=0
	var hard=0
	var lum=.0
	var flux=.0
	for y in range(0,RES.y,4):
		for x in range(0,RES.x,4):
			var before=no.get_pixel(x,y).get_luminance()
			var after=yes.get_pixel(x,y).get_luminance()
			if before<.022:continue
			var spread=absf(before-after)
			if spread>.009:
				if y<610:change.x+=1
				elif y>730 and x>350 and x<845:change.y+=1
			if spread>.322:hard+=1
			samples+=1
			lum+=before;flux+=after
	print("FILM ",id," change ",change," hard ",hard," n ",samples," ratio ",flux/maxf(.01,lum))
	t.check(samples>22000 and flux>lum*.72 and flux<lum*1.27,"no crushed shadows or overexposure "+id)
	if aim=="clear":
		t.check(change.x<12 and change.y<12 and hard==0,"water evaporates completely "+id)
	elif aim=="rain":
		t.check(change.x>1700 and change.y>680 and hard<60,"wet roots and cheeks "+id)
	else:
		t.check(change.x>272 and change.y<34 and hard<105,"crown only "+id)

func gallery():
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio();ui.room.size=RES;prefix="sleet_"
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			var id=[["ilya","chuan"],["mira","lan"]][sex][origin]
			g.slots.cap="used"
			ui.select_person(sex,origin)
			await process_frame
			await shot(id+"_ref",.161 if sex==origin else -.251,{"beard":0,"skin":0},.289,.03)
			var s=g.signs
			var r=s.runoff
			r.reset()
			var plain=await capture(id+"_dry")
			for i in 903:cycle(r,1./60.,11.,false,1.)
			var rain=await capture(id+"_wet")
			measure(plain,rain,id+" rain","rain")
			for mesh in [g.skin,s.near_skin]:
				var body=mesh.get_instance_shader_parameter(&"bare_film")
				t.check(body is Vector4 and body.is_equal_approx(r.previous) and body.y>.94,"rig "+str(mesh.name)+" "+id)
			t.check(g.looks.face_mat.get_shader_parameter(&"rainfall")==1.,"rain on brow "+id)
			for i in 850:cycle(r,1./60.,13.,true)
			var back=await capture(id+"_rest")
			measure(plain,back,id+" hearth","clear")
			# Isolate dry snow from the small contribution of melted snow.
			r.frost=.8
			var snow=await capture(id+"_snow")
			measure(plain,snow,id+" snow","snow")
			r.reset()
			r.publish(g,s)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
