extends "res://verify_steps.gd"
# --audio-driver Dummy -s verify_motion_audio.gd -- --quay --crossing
# Capture the post-mix steps bus inside Godot. No microphone or OS audio.
func library():
	snd.rng.seed=728493
	var total=0
	for ground in snd.GROUND:
		var a=snd.bank["light_"+ground.to_lower()]
		var fast=snd.bank["brisk_"+ground.to_lower()]
		var intact=a.size()==4 and fast.size()==(4 if ground=="Stone" else 6)
		for clip in a+fast:
			intact=intact and not clip.loop and clip.get_length()>.2 and clip.get_length()<.46
		for slow in a:intact=intact and not slow in fast
		t.check(intact,"independent light and running contacts "+ground)
		total+=a.size()+fast.size()
		for mode in ["walk","sprint"]:
			var history=[]
			var varied=true
			for i in 13:
				snd.contact(ground,"stride/"+mode,i%2,.24,0.,"shoe")
				var sample=pick("ground").stream
				varied=varied and not sample in history and sample in (a if mode=="walk" else fast)
				history.append(sample)
				if history.size()>2:history.pop_front()
			t.check(varied,"ignore last two "+ground+mode)
	for key in ["boot","cloth"]+snd.TRACKS.keys():
		total+=snd.bank[key].size()
	for role in g.breath.TAKES:
		var pool=g.breath.cycles[role]
		var whole=pool.size()==g.breath.TAKES[role]
		for c in pool:whole=whole and not c.loop and c.get_length()>(1.53 if role.begins_with("ease") else .78)
		var prev
		for i in 10:
			var now=g.breath.choose(role)
			whole=whole and now and now!=prev
			prev=now
		t.check(whole,"complete breaths alternate "+role)
		total+=pool.size()
	t.check(total==131,"131 original mono cuts")
	snd.contact("Concrete","stride/crawl",1,.35,0.,"boot")
	t.check(pick("ground").stream in snd.bank.cloth,"crawl has no heel impact")
	snd.silence()

var releases={}
var releases_at=[]
func count_release():
	var key=g.breath.phase
	releases_at.append([key,Time.get_ticks_msec()])
	releases[key]=releases.get(key,0)+1

func timed_walk(seconds,ground,kind,shoe,exert,damp=0.,snow=0.):
	var begin=Time.get_ticks_usec()
	var mark=begin
	var gap={"sprint":.303,"jog":.385,"walk":.565,"":.57}.get(kind,.4)
	var i=0
	var prev=begin
	while Time.get_ticks_usec()-begin<seconds*1000000.:
		var now=Time.get_ticks_usec()
		if now>=mark and kind!="":
			snd.contact(ground,"stride/"+kind,i%2,.44,snow,shoe,damp)
			i+=1
			mark=begin+int(gap*1000000.*i)
		g.breath.tick((now-prev)/1000000.,exert,kind=="sprint",.44,false)
		prev=now
		await process_frame

func audition():
	var ix=AudioServer.get_bus_index("NorthSteps")
	t.check(ix>0 and AudioServer.get_bus_volume_db(ix)>-1.,"simulated steps bus at default gain")
	if ix<0:return
	var take=AudioEffectCapture.new()
	take.buffer_length=31.
	AudioServer.add_bus_effect(ix,take)
	var original=g.female
	g.female=false
	var breath=g.breath
	breath.rng.seed=706
	breath.player.finished.connect(count_release)
	breath.reset()
	for i in 4:await process_frame
	take.clear_buffer()
	await timed_walk(2.72,"Concrete","walk","shoe",98.)
	await timed_walk(3.56,"Concrete","sprint","shoe",82.)
	t.check(not breath.player.playing,"short sprint at full strength is quiet")
	await timed_walk(1.96,"Grass","sprint","shoe",40.)
	await timed_walk(2.01,"Dirt","sprint","boot",12.)
	t.check(breath.phase=="rise_m" and releases.get("rise_m",0)>0 and breath.player.stream in breath.cycles.rise_m,"full masculine exertion, repeated complete cycles")
	await timed_walk(3.24,"","","",21.)
	t.check(breath.phase=="ease_m" and breath.level<.32 and releases.get("ease_m",0)>0,"regain air while resting")
	breath.tick(.017,10.,true,1.,true)
	t.check(breath.phase=="" and breath.level==0. and not breath.player.playing,"pause clears breath")
	g.female=true
	await timed_walk(1.52,"Wood","jog","bare",91.)
	await timed_walk(1.51,"Metal","jog","boot",84.)
	await timed_walk(1.77,"Gravel","sprint","boot",32.)
	await timed_walk(1.74,"Stone","sprint","boot",12.,1.)
	t.check(breath.phase=="rise_w" and releases.get("rise_w",0)>0 and breath.player.stream in breath.cycles.rise_w,"wet stone with feminine exertion")
	await timed_walk(1.94,"Grass","jog","boot",25.,0.,.27)
	await timed_walk(2.76,"","","",36.)
	t.check(breath.phase=="ease_w" and releases.get("ease_w",0)>0 and breath.level<.16,"snow and recovery")
	print("RELEASES ",releases," ",releases_at)
	breath.player.finished.disconnect(count_release)
	var count=take.get_frames_available()
	var rate=AudioServer.get_mix_rate()
	t.check(count>rate*19 and take.get_discarded_frames()==0,"mixer frames "+str(count)+" at "+str(rate))
	var stereo=take.get_buffer(count)
	AudioServer.remove_bus_effect(ix,AudioServer.get_bus_effect_count(ix)-1)
	var pcm=PackedByteArray()
	pcm.resize(count*2)
	var peak=0.
	var sum_sq=0.
	for n in count:
		var u=(stereo[n].x+stereo[n].y)*.5
		peak=maxf(peak,absf(u))
		sum_sq+=u*u
		pcm.encode_s16(2*n,clampi(roundi(u*32767.),-32767,32767))
	var rms=sqrt(sum_sq/maxi(count,1))
	print("MIX measured peak ",linear_to_db(peak)," dBFS RMS ",linear_to_db(rms)," dBFS")
	t.check(.02<peak and peak<.78 and rms>.0015 and rms<.064,"signal, headroom and overall dynamic range")
	var dest=OS.get_environment("NORTH_QA_PROOF")
	if dest and count>0:
		var audio=AudioStreamWAV.new()
		audio.format=AudioStreamWAV.FORMAT_16_BITS
		audio.mix_rate=roundi(rate)
		audio.data=pcm
		t.check(audio.save_to_wav(dest.path_join("mixed_gait.wav"))==OK,"saved internal mix only to proof folder")
	g.female=original
	breath.reset()

func trip():
	if "--crossing" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	Engine.max_fps=75
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	snd=g.zone.steps
	library()
	if DisplayServer.get_name()!="headless":await audition()
	g.zone.stop_sounds()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
