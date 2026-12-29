extends "res://verify_contact.gd"
const SLOT="user://engine_off_test.json"
var audio
var rec
var bus=-1
var take=PackedByteArray()

func tune(index):
	park(0.)
	m.garage.chosen[0]=m.garage.ENGINES[index]
	for id in m.garage.ENGINES:
		g.slots[id]="used" if id==m.garage.chosen[0] else "world"
	m.garage.redraw(m)
	g.refresh()
	m.sync_body()
	g.first=true;g.camera_tick(DT)

func silent():
	return audio.voices.all(func(v):return not v.playing and not v.stream and not v.has_stream_playback())

func spin(frames,gas=0.,brake=false):
	for i in frames:frame_(gas,DT,brake)

func profiles():
	var pitches=[]
	for i in 4:
		tune(i)
		var prefix=audio.MODELS[i]
		var count=audio.starts
		spin(1)
		t.check(audio.starts==count+1 and audio.mode=="running" and audio.voices[2].stream==audio.sample(prefix+".start"),prefix+" cold start")
		t.check(audio.voices[0].stream==audio.sample(prefix+".idle") and audio.voices[1].stream==audio.sample(prefix+".pull"),prefix+" own audio pair")
		t.check(audio.voices[1].stream.loop and audio.voices[0].stream.loop and not audio.voices[2].stream.loop,prefix+" loop flags")
		spin(100)
		t.check(m.gear==0 and m.speed==0. and m.rpm==m.garage.IDLE[i] and audio.blend<.001 and audio.voices[0].volume_db>-22. and audio.voices[1].volume_db< -48.,prefix+" at rest")
		var idle_pitch=audio.pitch;var at=m.position
		spin(65,1.,true)
		t.check(m.position==at and m.gear==0 and m.rpm>3960. and audio.pitch>idle_pitch+.84 and audio.blend>.9,prefix+" neutral blip on brake")
		spin(60)
		t.check(m.rpm==m.garage.IDLE[i] and absf(audio.pitch-idle_pitch)<.035,prefix+" blip decays to idle")
		var shifted=audio.shifts
		spin(72,1.)
		t.check(audio.shifts>shifted and m.gear==2 and audio.voices[3].stream==audio.clips.gear,prefix+" audible upshift")
		spin(25,1.)
		var under_load=audio.blend
		var peak=audio.pitch
		var tip=audio.voices[0].position
		var angle=m.slope
		m.slope.x=-.11
		for n in 40:audio.tick(g,m,DT,.7,false)
		var downhill=audio.blend
		m.slope.x=.11
		for n in 40:audio.tick(g,m,DT,.7,false)
		t.check(audio.blend>downhill+.1,prefix+" at equal rpm climb is louder")
		m.slope=angle
		var rev=m.rpm
		# Gear hysteresis only permits both gears on a narrow speed band.
		m.speed=9.1
		m.gear=2;m.revs(.64,.58)
		for n in 32:audio.tick(g,m,DT,.58,false)
		var a=audio.pull_pitch;var first=m.rpm
		m.gear=3;m.revs(.64,.58)
		for n in 32:audio.tick(g,m,DT,.58,false)
		var lower=audio.pull_pitch
		t.check(first>m.rpm and lower+.1<a,prefix+" same speed in another gear uses different pitch")
		pitches.append(snappedf(lower,.001))
		t.press_key(KEY_I)
		t.check(not audio.cut and m.speed>0.,prefix+" cannot cut power by accidental key while moving")
		spin(31)
		print("ENGINE ",prefix," rpm ",rev," load ",under_load," lift ",audio.blend," pitches ",a," / ",lower," pose ",m.position-LANE)
		t.check(under_load>.49 and audio.blend<under_load-.17 and audio.pitch<peak,prefix+" lift but wheels still spinning")
		t.check(audio.voices[0].position.distance_to(m.position)<1.62 and audio.voices[0].position.distance_to(tip)>1.,prefix+" engine follows chassis")
		spin(77,0.,true)
		spin(38,-1.)
		t.check(m.gear==-1 and audio.blend>.42 and audio.starts==count+1,prefix+" reverse without restarting")
		spin(60,0.,true)
		t.press_key(KEY_I)
		t.check(audio.cut and m.rpm==0. and not m.ready_to_move() and audio.voices[2].stream==audio.sample(prefix+".stop") and not audio.voices[0].stream,prefix+" hand ignition off")
		t.press_key(KEY_I)
		t.check(audio.starts==count+1,prefix+" no double tap")
		spin(36,1.)
		t.check(m.speed==0. and audio.cut,prefix+" throttle cannot override off")
		t.press_key(KEY_I)
		spin(90)
		t.check(audio.starts==count+2 and m.ready_to_move(),prefix+" restart")
		m.release(g)
		t.check(not audio.voices[0].stream and not audio.voices[1].stream and audio.voices[2].stream==audio.clips[prefix+".stop"],prefix+" shutdown when leaving")
	t.check(pitches.all(func(x):return pitches.count(x)==1),"four powertrain ratios yield distinct intake speeds")

func failures():
	tune(0)
	m.fuel=0.
	spin(60)
	var f=audio.faults
	t.press_key(KEY_I)
	t.check(audio.faults==f+1 and audio.voices[2].stream==audio.clips.fail,"empty tank cranks once")
	spin(249,1.)
	t.check(audio.faults==f+1 and m.speed==0. and m.rpm==0.,"holding gas never retries the starter")
	spin(5)
	spin(2,1.)
	t.check(audio.faults==f+2,"new attempt after releasing the throttle")
	tune(1)
	m.parts[0]=false
	t.press_key(KEY_I)
	t.check(audio.faults==f+3 and audio.voices[2].stream==audio.clips.gear,"no engine means a key click")
	tune(2)
	spin(60)
	m.water.failed=true
	spin(1)
	t.check(audio.voices[2].stream==audio.clips["v8.stop"] and m.rpm==0. and not audio.voices[0].stream,"flood damage cuts power")
	tune(0)
	spin(50,1.);m.fuel=.00006
	spin(4,1.)
	t.check(m.fuel==0. and m.speed>0. and m.rpm==0. and audio.mode=="off","fuel exhaustion during coast")
	for i in range(1,4):
		m.release(g)
		m.sit(g,i);var n=audio.starts
		t.press_key(KEY_I);spin(8,1.)
		t.check(audio.starts==n and silent() and m.rpm==0.,"no controls from passenger "+str(i))

func paused():
	tune(0)
	spin(18)
	t.press_key(KEY_ESCAPE)
	var n=audio.starts
	t.check(g.frozen and silent(),"pause immediately clears queued engine playback")
	t.press_key(KEY_I)
	t.press_key(KEY_ESCAPE)
	spin(15)
	t.check(not g.frozen and audio.starts==n and audio.voices[0].playing and not audio.voices[2].stream,"resume only restarts continuous loops, no repeated crank")
	t.press_key(KEY_I)
	t.check(audio.cut and m.seat==0,"save while off")
	g.store_game(SLOT)
	var row=JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	var wrong=row.duplicate(true)
	wrong.motor.off=0.
	t.check(row.motor.off and not g.street.valid(wrong),"reject a nonboolean contact switch")
	var old=row.duplicate(true)
	old.motor.erase("off")
	t.check(g.street.valid(old),"pre-ignition saves still load")
	spin(60)
	t.press_key(KEY_I);spin(35)
	g.restore(SLOT)
	spin(10,1.)
	t.check(audio.cut and m.seat==0 and m.speed==0. and silent(),"restore ignition off without lingering audio")
	t.press_key(KEY_I);spin(50)
	t.check(audio.mode=="running" and audio.voices.size()==4 and audio.voices[0].playing,"one voice set after reload")
	g.silence_for_exit()
	t.check(silent(),"quit with active loops releases every engine stream")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists(SLOT) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	audio=m.engine
	profiles()
	failures()
	paused()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
