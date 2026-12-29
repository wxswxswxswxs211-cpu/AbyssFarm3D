extends "res://verify_aperture_skin.gd"
const Adapt=preload("res://focal_response.gd")

func value(model,bright,air,step):
	model.reset(1)
	model.adapt(0.,.032,12.,false,false,false)
	for j in range(step):model.adapt(1./step,bright,air,false,false,false)
	return Vector2(model.radius,model.nipped)

func rates():
	var model=Adapt.new()
	var full=model.irradiance(1.,.39,.98,0.,0.,.23,0.,false,false,false,false)
	var grey=model.irradiance(1.,.39,.98,.77,.82,.23,0.,false,false,false,false)
	var cabin=model.irradiance(1.,.39,.98,0.,0.,.23,0.,true,false,false,false)
	var shade=model.irradiance(1.,.39,.98,0.,0.,.23,0.,false,true,false,false)
	var away=model.irradiance(1.,.39,.12,0.,0.,.23,0.,false,false,false,false)
	var autumn=model.irradiance(1.,.39,.12,0.,0.,0.,0.,false,false,false,false)
	var room=model.irradiance(1.,.39,.98,0.,0.,.23,1.,false,false,false,false)
	var lamp=model.irradiance(0.,-.63,.96,0.,0.,.23,1.,false,false,false,true)
	var flame=model.irradiance(0.,-.63,.96,0.,0.,.23,1.,false,false,true,false)
	var night=model.irradiance(0.,-.63,.96,0.,0.,.23,1.,false,false,false,false)
	t.check(1.>=full and full>shade and shade>=away and away>autumn and autumn>grey,"direction snow rim and fog attenuation")
	t.check(full>cabin and cabin>room and room>night and night>0.,"cabin against room")
	t.check(night<lamp and lamp<flame and flame<full,"light sources in shelter")
	t.check(value(model,full,-18.,30).distance_to(value(model,full,-18.,144))<.006,"30 and 144 Hz adaptation")
	t.check(model.radius>1.5 and model.radius<1.71 and model.nipped<.15,"sunlight contracts iris before exposed skin cools")
	var day=model.radius
	for i in 60:model.adapt(1./60,night,-18.,false,false,false)
	t.check(model.radius>day+.9 and model.radius<2.88,"slower dusk")
	for i in 720:model.adapt(1./15,night,-18.,false,false,false)
	t.check(model.radius>3. and model.radius<3.43 and model.nipped>.94,"winter field")
	for i in 600:model.adapt(1./15,room,-18.,true,false,true)
	t.check(model.nipped<.18 and model.nipped>.14,"covered nose in shelter")
	for i in 600:model.adapt(1./15,flame,-18.,true,true,true)
	t.check(model.nipped==0.,"recovery by fire")
	var wave=[]
	for gender in 4:
		model.reset(gender)
		wave.append(model.blink_at)
		var highest=0.
		var count=0
		var prev=0.
		var normal=true
		for j in 2400:
			model.blink(1./60,false)
			highest=maxf(highest,model.lid)
			if prev<=.88 and model.lid>.88:count+=1
			normal=normal and model.lid>=0. and model.lid<=1.
			prev=model.lid
		t.check(normal and highest==1. and count>=6 and count<23,"independent blink rhythm "+str(gender))
		for c in range(gender):t.check(wave[c]!=wave[gender],"offset not in lockstep "+str(c)+"/"+str(gender))
		for side in [-1.,1.]:
			model.reset(gender)
			var report=[]
			for j in range(-14,130):
				model.follow(1./60,float(j)/60.,2.,side,1.,false,0.)
				if j in [-1,47,79,126]:report.append(model.eye.x*side)
			t.check(report[0]>1.9 and report[1]>.17 and report[1]<.55 and report[2]<-1.62 and absf(report[3])<.61,"look then turn then return "+str(side)+"/"+str(gender))
			for j in 12:model.follow(1./60,.0,2.,side,1.,true,0.)
			t.check(model.eye==Vector2.ZERO,"resume sightline "+str(side)+"/"+str(gender))

func world():
	g=load("res://review.tscn").instantiate()
	if FileAccess.file_exists(g.auto_path()) or FileAccess.file_exists(g.path_save()):
		g.free();quit(2);return
	root.add_child(g)
	for i in 10:await physics_frame
	t.g=g;g.set_physics_process(false)
	var s=g.signs
	var k=g.kit
	g.active="";g.refresh()
	var a=g.zone.shift
	a.daylight=1.;a.snow_depth=.31;a.overcast=0.;a.fog=0.;a.interior=0.
	a.sun_dir=Vector3(.0,.88,.475).normalized()
	k.hearth_close=false;k.indoors_now=false;k.air_here=-18.
	s.restore({})
	var camera=g.cam.global_transform
	for i in 195:s.tick(1./60.)
	s.scan_target=1.;s.scan_span=2.;s.scan_at=2.16
	for i in 9:s.tick(1./60.)
	t.check(s.scan==0. and s.eyes.eye.x>1.93,"both eyes lead actual head")
	for i in 27:s.tick(1./60.)
	t.check(s.scan>.58 and s.eyes.eye.x<s.eyes.last.z+1.,"onset of neck rotation")
	for mat in [g.looks.face_mat,g.looks.fibre_mat]:
		t.check(mat.get_shader_parameter("optics").is_equal_approx(s.eyes.last),"material shares target")
		t.check(mat.get_shader_parameter("eyelife").is_equal_approx(s.eyes.skin),"lids and lashes agree")
	t.check(s.eyes.last.w>.84 and s.eyes.skin.y>.094,"real shift and air exposed")
	g.focus=true
	for i in 16:s.tick(1./60.)
	t.check(s.eyes.eye==Vector2.ZERO and s.eyes.last.x==0. and s.eyes.last.y==0.,"action centres gaze")
	t.check(camera.is_equal_approx(g.cam.global_transform),"no camera drift")
	g.focus=false
	s.recover=.8;g.looks.expression("close_lids",.8);g.looks.expression("strain",.8)
	s.hold(true)
	t.check(s.eyes.last==Adapt.DEFAULT and g.looks.fibre_mat.get_shader_parameter("close_lids")==0. and g.looks.face_mat.get_shader_parameter("strain")==0.,"held view opens eyes")
	t.check(s.eyes.skin.x==0. and s.eyes.skin.y>.09,"hold preserves tint")
	a.daylight=0.;k.air_here=18.;k.hearth_close=true
	for i in 210:s.tick(1./60.)
	t.check(s.eyes.skin.y<.135 and s.eyes.last.w<.55 and s.eyes.last.z>2.3,"inside adaptation during fire")
	s.restore({})
	t.check(s.eyes.last==Adapt.DEFAULT and s.eyes.skin==Vector2.ZERO,"fresh survivor clears cues")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()

func run():
	rates()
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless":
		if args.has("--seasons"):await world();return
		print("RESULT ",t.count," checks, ",t.errors," failures")
		quit(int(t.errors!=0));return
	if not args.has("--fitting"):quit(2);return
	await gallery()

func take(label,iris,level,tint,side=.0,lid=.0):
	g.looks.expression("optics",Vector4(side,0.,iris,level))
	g.looks.expression("eyelife",Vector2(lid,tint))
	await t.wait_frames(4)
	await RenderingServer.frame_post_draw
	var im=ui.room.get_texture().get_image()
	t.check(im.get_size()==RES and im.save_png(proof_path(label))==OK,"direct field portrait "+label)
	return im

func alteration(first,second,limit):
	var boxes=[Rect2i(),Rect2i()]
	var count=[0,0]
	var sums=[0.,0.]
	for y in range(0,RES.y,2):
		for x in range(0,RES.x,2):
			var a=first.get_pixel(x,y)
			var b=second.get_pixel(x,y)
			if maxf(absf(a.r-b.r),maxf(absf(a.b-b.b),absf(a.g-b.g)))<limit:continue
			var j=int(x>RES.x*.5)
			var q=Vector2i(x,y)
			if count[j]==0:boxes[j]=Rect2i(q,Vector2i.ONE)
			else:boxes[j]=boxes[j].expand(q)
			count[j]+=1
			sums[j]+=a.get_luminance()-b.get_luminance()
	return [count,boxes,sums]

func gallery():
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	ui.room.size=RES
	prefix="focus_"
	for gender in 2:
		ui.select_person(gender)
		for origin in 2:
			var id=[["ilya","chuan"],["mira","lan"]][gender][origin]
			g.slots.cap="used"
			ui.select_person(gender,origin)
			await process_frame
			g.looks.expression("optics",Adapt.DEFAULT)
			g.looks.expression("eyelife",Vector2.ZERO)
			await shot(id+"_plain",0.,{"beard":0,"skin":0},.174,.011)
			g.looks.fix_lids(0.,true)
			var small=await take(id+"_sun",1.52,1.,0.)
			var night=await take(id+"_night",3.11,.028,0.)
			var lateral=await take(id+"_glance",1.52,1.,0.,2.183)
			var blink=await take(id+"_blink",1.52,1.,0.,0.,1.)
			var winter=await take(id+"_winter",1.52,1.,1.)
			var clear=await take(id+"_clear",1.52,1.,0.)
			var pupil=alteration(small,night,.055)
			var gaze=alteration(small,lateral,.08)
			var close=alteration(small,blink,.08)
			var wind=alteration(small,winter,.017)
			var repeat=alteration(small,clear,.019)
			print("EYE ",id," iris ",pupil," side ",gaze," lids ",close," air ",wind," reset ",repeat)
			for face in 2:
				var bounds=pupil[1][face]
				t.check(pupil[0][face]>145 and pupil[2][face]>0.,"night pupil and reflection "+id+str(face))
				t.check(gaze[0][face]>230 and close[0][face]>900,"saccade and lids "+id+str(face))
				t.check(bounds.size.x<143 and bounds.size.y<149,"isolated optics "+id+str(face))
				t.check(wind[0][face]>1700 and repeat[0][face]<80,"local winter colour reversible "+id+str(face))
			# Frame the entire head and neck as well as the close-up.
			ui.camera.size=.296
			ui.camera.position.y-=.028
			var exposed=await take(id+"_summer",1.9,.77,.0)
			var winter_full=await take(id+"_cold",1.9,.77,1.)
			var tone=alteration(exposed,winter_full,.021)
			for j in 2:
				t.check(tone[0][j]>2400 and tone[1][j].size.y<477,"bounded cheek flush "+id+str(j))
			# A literal crop, no paintover or post effects.
			var centre=(pupil[1][0].get_center()+pupil[1][1].get_center())/2
			centre.x=clampi(centre.x,538,RES.x-538)
			centre.y=clampi(centre.y,146,RES.y-146)
			for pair in [[small,"day"],[night,"dark"],[lateral,"side"],[blink,"shut"]]:
				var clip=pair[0].get_region(Rect2i(centre-Vector2i(538,146),Vector2i(1076,292)))
				t.check(clip.save_png(proof_path(id+"_"+pair[1]))==OK,"eye detail "+id+" "+pair[1])
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
