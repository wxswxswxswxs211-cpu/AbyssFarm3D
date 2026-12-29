extends "res://verify_steps.gd"
# Drive the real animation and controller, capturing the steps bus on
# both sides of the return. Keep the test isolated from system audio.
const V=preload("res://valley_plan.gd")
var live_audio=false
var dry=AudioEffectCapture.new()
var mixed=AudioEffectCapture.new()
var bus_index=-1
var contacts=[]
var ticks=0

func capture():
	bus_index=AudioServer.get_bus_index(snd.space.BUS)
	t.check(bus_index>0 and AudioServer.get_bus_effect_count(bus_index)==1 and AudioServer.get_bus_effect(bus_index,0)==snd.space.room,"one room on steps only")
	dry.buffer_length=21.;mixed.buffer_length=21.
	AudioServer.add_bus_effect(bus_index,dry,0)
	AudioServer.add_bus_effect(bus_index,mixed)
	for i in 5:await process_frame

func measure_bus():
	var frames=mini(dry.get_frames_available(),mixed.get_frames_available())
	var rate=AudioServer.get_mix_rate()
	t.check(frames>rate*8 and dry.get_discarded_frames()+mixed.get_discarded_frames()==0,"captured full run and recovery "+str(frames))
	if frames<=0:return
	var original=dry.get_buffer(frames)
	var wet=mixed.get_buffer(frames)
	var data=PackedByteArray();data.resize(frames*4)
	var sums=Vector3.ZERO
	var peak=0.
	var stereo=0.
	for i in frames:
		sums+=Vector3(original[i].length_squared(),wet[i].length_squared(),(original[i]-wet[i]).length_squared())
		peak=maxf(peak,maxf(absf(wet[i].x),absf(wet[i].y)))
		stereo+=absf(wet[i].x-wet[i].y)
		data.encode_s16(i*4,clampi(roundi(wet[i].x*32767.),-32767,32767))
		data.encode_s16(i*4+2,clampi(roundi(wet[i].y*32767.),-32767,32767))
	var delta=linear_to_db(sqrt(sums.z/maxf(.001,sums.x)))
	var drift=linear_to_db(sqrt(sums.y/maxf(.001,sums.x)))
	print("RETURN dB relative ",delta," gain change ",drift," peak ",linear_to_db(peak)," stereo ",stereo," seconds ",frames/rate)
	t.check(stereo>.006 and delta> -46. and delta< -11. and absf(drift)<1.5 and peak<.673,"short stereo return retains transients")
	var track=AudioStreamWAV.new()
	track.format=AudioStreamWAV.FORMAT_16_BITS
	track.mix_rate=roundi(rate);track.stereo=true;track.data=data
	t.check(track.save_to_wav(OS.get_environment("NORTH_QA_PROOF").path_join("ward_run.wav"))==OK,"isolated running mix")

func change_step(input,slow,fast):
	var before=snd.events
	snd.space.tick(DT)
	g.travel(DT,input,slow,fast)
	g.breath.tick(DT,g.energy,g.run,g.burden.factor,false)
	g.anim.advance(DT)
	if snd.events!=before:
		var signed_depth=M.ORIGIN.z+M.DOORS[M.HOSPITAL].z-g.pawn.position.z
		var info=[ticks,signed_depth,snd.last_ground,snd.last_motion,snd.space.goal,snd.space.walls,snd.space.overhead]
		print("STEP ",info)
		contacts.append(info)
	ticks+=1

func run_ward():
	var start=M.DOORS[M.HOSPITAL]
	visit_at(start.x,start.z+16.85)
	g.active="";g.yaw=0.
	g.slots.merge({"boots":"feet","shoes":"p3"},true)
	g.refresh()
	g.anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	g.zone.shift.set_day(11);g.zone.shift.set_weather(g,0,true)
	g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.;g.zone.shift.wetness=0.
	snd.rng.seed=1399;g.breath.rng.seed=7028;g.breath.reset()
	port.opened[M.HOSPITAL]=true;port.tick(g,1.43)
	await physics_frame
	for i in 23:change_step(Vector2.ZERO,false,false)
	g.energy=31.
	snd.silence()
	g.ui.hide()
	g.camera_tick(.1)
	if live_audio:await capture()
	var high=0.
	var low=0.
	var misread=0
	var out_count=0
	var in_count=0
	for i in 490:
		if g.pawn.position.z<=M.ORIGIN.z+start.z-15.75:break
		change_step(Vector2.UP,i<99,i>=99)
		if live_audio:await physics_frame
		if i%20==0:g.camera_tick(.2)
	var travelled=g.pawn.position-location(start.x,start.z+16.85)
	t.check(travelled.z< -30. and M.indoor(g.pawn.position)==M.HOSPITAL,"through open door "+str(travelled))
	t.check(g.gait.last_beat>=0 and snd.last_sole=="boot","same boots across threshold")
	for a in contacts:
		if a[1]<-.8 and a[2]!="Concrete":misread+=1
		if a[1]< -6.:
			out_count+=1;low+=a[4]
		elif a[1]>3.:
			in_count+=1;high+=a[4]
	t.check(misread==0,"ambulance bay and pavement continuous")
	var outside=low/maxi(out_count,1)
	var inside=high/maxi(in_count,1)
	print("WET outside ",outside," covered ",inside," energy ",g.energy," demand ",g.breath.level)
	t.check(out_count>=5 and in_count>=5 and inside>outside+.028,"wall and canopy response to geometry")
	t.check(g.breath.level>.25 and g.energy>0.,"winded on arrival")
	var n=snd.events
	for i in 413:
		change_step(Vector2.ZERO,false,false)
		if live_audio:await physics_frame
	t.check(n==snd.events and g.breath.level<.185,"stop, exhale, no phantom contacts")
	if live_audio:
		t.check(not g.breath.in_cycle,"last breath finishes naturally")
		measure_bus()

func trip():
	if "--crossing" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	live_audio=DisplayServer.get_name()!="headless"
	Engine.max_fps=86
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;snd=g.zone.steps
	g.running_tests=true
	await run_ward()
	for a in [V.CENTRE+Vector3(74.,.022,-52.),V.CENTRE+Vector3(61.,.042,42.),V.CENTRE+V.spot(4,4),M.ORIGIN+Vector3(g.gait.RIDGE.path_x(116.),0.,116.),Vector3(7124.,-17.89,-832.)]:
		g.pawn.position=a
		var detected=g.gait.surface(g,a)
		t.check(detected=="Dirt","untagged soil "+str(a)+" "+detected)
	if live_audio:
		snd.space.release();snd.space.release()
		t.check(AudioServer.get_bus_effect_count(bus_index)==2 and AudioServer.get_bus_effect(bus_index,0)==dry and AudioServer.get_bus_effect(bus_index,1)==mixed,"release preserves unrelated effects")
		AudioServer.remove_bus_effect(bus_index,1)
		AudioServer.remove_bus_effect(bus_index,0)
	g.zone.stop_sounds()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
