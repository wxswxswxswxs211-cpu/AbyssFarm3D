extends "res://verify_shot_path.gd"
const Pref=preload("res://north_options.gd")
var bus=-1
var soundscape
var forest=Vector3.ZERO
var plain=Vector3.ZERO
var room=Vector3(1.88,.05,1.415)
var plaza=Vector3(1.67,.04,9.088)

func terrain():
	for k in 116:
		var q=Vector3(771.+k*9.12,0.,897.-k*.44)
		q.y=soundscape.Land.height(q.x,q.z)+.016
		if q.y<2. or q.y>200. or soundscape.Land.clear_land(q.x,q.z):continue
		var density=g.region.grove.cover.get_noise_2d(q.x,q.z)
		if forest==Vector3.ZERO and density>.31:forest=q
		if plain==Vector3.ZERO and density<-.31:plain=q
		if forest!=Vector3.ZERO and plain!=Vector3.ZERO:break
	t.check(plain!=Vector3.ZERO and forest!=Vector3.ZERO,"wood and meadow samples")
	for pos in [plain,forest,plaza,room]:
		await warp(pos)
		t.head(pos,0.,-.044)
		var env=soundscape.sample(g)
		print("AREA ",pos," ",env)
		var type="room" if pos==room else "street" if pos==plaza else "timber" if pos==forest else "open"
		t.check(env.place==type,"landscape at actual position "+type)
	t.head(Vector3(1.88,4.2,1.415),0.,.01)
	t.check(not soundscape.sample(g).shelter,"open roof above a shop footprint")
	var center=Vector3.ZERO+U*74.
	var frames=[]
	var floor=Vector3(0.,1.5,0.)
	t.head(center,0.,-.044)
	for i in 4:
		var angle=PI*.5*i
		var wall=g.zone.collide(g.zone,center+floor+Vector3.FORWARD.rotated(U,angle)*7.,Vector3(16.,12.,.2))
		wall.rotation.y=angle;wall.force_update_transform()
		frames.append(wall)
	t.check(soundscape.sample(g).place=="street","courtyard with sky")
	var cover=g.zone.collide(g.zone,center+U*6.4,Vector3(17.,.15,17.))
	cover.force_update_transform()
	t.check(soundscape.sample(g).place=="hall","tall interior with same walls")
	cover.position.y-=3.4;cover.force_update_transform()
	t.check(soundscape.sample(g).place=="room","lower ceiling shortens tail")
	for wall in frames:wall.free()
	t.check(soundscape.sample(g).place!="room","exposed canopy stays outside")
	cover.free()
	await warp(plaza)

func bank():
	t.check(bus>0 and f.sound.bus==Pref.AUDIO.report,"weapons share settings bus")
	t.check(soundscape.dry.size()==24 and soundscape.tails.size()==8 and soundscape.reflections.size()==9,"bank counts")
	var keys=[]
	for id in soundscape.dry:
		var x=soundscape.dry[id]
		t.check(x and x is AudioStreamOggVorbis and x.get_length()>.08 and x.get_length()<.39 and not x.loop,"dry onset "+id)
	for family in soundscape.tails:
		for env in soundscape.BED:
			var x=soundscape.tails[family][env]
			t.check(x and x is AudioStreamOggVorbis and x.get_length()>.36 and x.get_length()<2.1 and not x.loop and x not in keys,family+" "+env)
			keys.append(x)
	t.check(keys.size()==40,"forty unique stereo tails")
	for v in soundscape.reflections:t.check(v.bus==f.sound.bus,"reflection routed with direct shot")
	var modes=[]
	for id in Book.GUNS.keys()+["sling1","sling2","pistol","double12","eagle","awm","barrett"]:
		var profile=model(id,"buck12" if id in Book.MIXED or id in ["sling2","double12"] else "")
		var choice=soundscape.pair(profile,false)
		var shift=soundscape.pitch(profile)
		var stamp=[choice,shift]
		if stamp not in modes:modes.append(stamp)
		t.check(choice[0] in soundscape.dry and (choice[1] in soundscape.tails or profile.family=="arrow") and shift>.76 and shift<1.23,"voice "+id)
	print("TONES ",modes.size())
	t.check(modes.size()>=69,"separate action and pitch combinations")

func transfer():
	t.head(room,0.,.01)
	soundscape.fire(f,model("eagle"),"")
	var a=soundscape.last
	var v=soundscape.reflections[a.voice]
	t.head(plaza,0.,.01)
	soundscape.fire(f,model("eagle"),"")
	var b=soundscape.last
	var w=soundscape.reflections[b.voice]
	t.check(v.stream==soundscape.tails.hand.room and w.stream==soundscape.tails.hand.street and v!=w,"first echo survives moving outdoors")
	t.check(a.attack!=b.attack and a.level==b.level,"heavy sidearm alternate takes")
	soundscape.fire(f,model("sling1"),"")
	var normal=soundscape.last
	soundscape.fire(f,model("sling1"),"quiet_field")
	var home=soundscape.last
	soundscape.fire(f,model("sling1"),"quiet_armory")
	var quiet=soundscape.last
	t.check(home.level<normal.level and home.level>quiet.level and home["return"]<normal["return"] and home["return"]>quiet["return"],"silencer and improvised sleeve")
	var k=soundscape.next
	soundscape.fire(f,model("ns_cross"),"")
	t.check(soundscape.last.voice==-1 and soundscape.next==k,"no rifle tail on bow")
	for j in 28:soundscape.fire(f,model("ns_akm"),"")
	t.check(soundscape.reflections.size()==9 and soundscape.next==(k+28)%9,"bounded automatic fire")
	f.restore({})
	for voice in soundscape.reflections:t.check(not voice.stream and not voice.playing,"restore clears echo")
	give("sling1");g.kit.select("sling1");f.tick(1.);f.stop()
	t.head(plaza,0.,.07)
	var plays=soundscape.plays
	var noisy=g.encounter.noise.count
	f.fire()
	t.check(soundscape.plays==plays+1 and soundscape.last.id=="sling1" and g.encounter.noise.count==noisy+1 and f.sound.playing,"single trigger and single world alert")
	f.fire()
	t.check(soundscape.plays==plays+1,"held during reset does not retrigger")
	f.live.clear();f.tick(1.);f.ammo[0].rounds=0;f.fire()
	t.check(soundscape.plays==plays+1,"no emission with empty chamber")
	soundscape.silence();f.sound.stop()

func capture(file,events):
	var recorder=AudioEffectCapture.new()
	recorder.buffer_length=25.
	AudioServer.add_bus_effect(bus,recorder)
	await create_timer(.14).timeout
	for ev in events:
		var position=ev[1]
		t.head(position,0.,.01)
		var profile=model(ev[0],"buck12" if ev[0]=="double12" else "")
		soundscape.fire(f,profile,ev[3] if ev.size()>3 else "")
		var r=soundscape.last
		print("MIX ",file," ",r.id," ",r.ground.place," ",r.attack," ",r.voice," ",snappedf(r.level,.01)," ",snappedf(r["return"],.01))
		await create_timer(ev[2]).timeout
	var n=recorder.get_frames_available()
	var stereo=recorder.get_buffer(n)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	t.check(recorder.get_discarded_frames()==0 and n>int(AudioServer.get_mix_rate()),"captured mixer "+file)
	if not n:return
	var output=AudioStreamWAV.new()
	output.format=AudioStreamWAV.FORMAT_16_BITS
	output.mix_rate=roundi(AudioServer.get_mix_rate())
	output.stereo=true
	var bytes=PackedByteArray();bytes.resize(n*4)
	var peak=0.
	var spread=0.
	var mean=0.
	for i in n:
		var s=stereo[i]
		peak=maxf(peak,maxf(absf(s.x),absf(s.y)))
		mean+=s.length_squared()
		spread+=absf(s.x-s.y)
		bytes.encode_s16(i*4,clampi(roundi(s.x*32767.),-32767,32767))
		bytes.encode_s16(i*4+2,clampi(roundi(s.y*32767.),-32767,32767))
	var rms=sqrt(mean/(2.*n))
	print("LEVELS ",file," ",n," ",peak," ",rms," ",spread/n)
	t.check(peak>.04 and peak<.9 and rms>.002 and spread/n>.0001,"stereo and headroom "+file)
	output.data=bytes
	t.check(output.save_to_wav(album.path_join(file+".wav"))==OK,"internal stereo recording "+file)

func run():
	Engine.max_fps=90
	await start("space","sound")
	f=g.guns;g.running_tests=true;g.field_test=false
	soundscape=f.acoustics;bus=AudioServer.get_bus_index(Pref.AUDIO.report)
	await calendar(8,845.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	clean=g.slots.duplicate();keep=g.quick.duplicate()
	bank()
	await terrain()
	transfer()
	if photos:
		await create_timer(.44).timeout
		soundscape.random.seed=29857
		await capture("room_to_field",[["ns_gold",room,1.19],["ns_gold",plaza,1.79],["ns_gold",forest,1.68],["ns_gold",plain,2.28]])
		await capture("reports",[["pistol",plain,1.47],["ns_gold",plain,1.96],["sling1",plain,.103],["sling1",plain,.103],["sling1",plain,1.76],["ns_akm",plaza,1.51],["double12",room,1.21],["awm",forest,1.6],["barrett",plain,2.22]])
		await capture("damping",[["sling1",room,1.1],["sling1",room,1.18,"quiet_field"],["sling1",room,1.12,"quiet_armory"]])
	reset_inventory()
	end()
