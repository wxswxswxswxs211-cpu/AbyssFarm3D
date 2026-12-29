extends "res://verify_engine.gd"
# Real game voices feed a private bus while driving. Capture just this bus,
# never microphone or other programs. Safe in isolated Dummy runs.
var peak=0.
var rate_hz=0.

func setup_bus():
	bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"VehicleAudit")
	rec=AudioEffectCapture.new()
	rec.buffer_length=1.
	AudioServer.add_bus_effect(bus,rec)
	for v in audio.voices:v.bus="VehicleAudit"
	rate_hz=AudioServer.get_mix_rate()

func pull():
	var size=rec.get_frames_available()
	if not size:return
	var frames=rec.get_buffer(size)
	take.append_array(frames.to_byte_array())

func gather(count,gas=0.,lock_brake=false,far=0.):
	var start=take.size()/8
	for i in count:
		frame_(gas,DT,lock_brake)
		if far>0.:g.cam.position=m.position+Vector3(0.,2.,far)
		else:g.camera_tick(DT)
		await physics_frame
		pull()
	var floats=take.slice(start*8).to_float32_array()
	var power=0.
	for f in range(mini(int(rate_hz*.18),floats.size()/2),floats.size()):
		var v=floats[f]
		power+=v*v
		peak=maxf(peak,absf(v))
	return sqrt(power/maxi(1,floats.size()))

func save_wave(id):
	if not proof:return
	var arr=take.to_float32_array()
	var samples=PackedByteArray();samples.resize(arr.size()*2)
	for i in arr.size():samples.encode_s16(i*2,clampi(roundi(arr[i]*32000.),-32767,32767))
	var wave=AudioStreamWAV.new();wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.stereo=true;wave.mix_rate=rate_hz;wave.data=samples
	t.check(wave.save_to_wav(proof.path_join(id+".wav"))==OK,"render "+id)

func mix():
	setup_bus()
	for i in 4:
		tune(i)
		await physics_frame
		take.clear();peak=0.;rec.clear_buffer()
		var a=await gather(87)
		var b_=await gather(52)
		var c=await gather(123,1.)
		var d=await gather(40)
		var stop=await gather(78,0.,true)
		t.check(is_zero_approx(m.speed),"halt before ignition "+str(i))
		t.press_key(KEY_I)
		var out=await gather(69)
		print("MIX ",i," start ",a," idle ",b_," load ",c," lift ",d," brake ",stop," stop ",out," peak ",peak," seconds ",take.size()/8./rate_hz)
		t.check(a>.002 and b_>.002 and c>.005 and d>.002 and stop>.001 and out>.001,"audible engine events "+str(i))
		t.check(peak<.98 and rec.get_discarded_frames()==0 and m.speed==0. and audio.cut,"no clipping, lost blocks or runaway car "+str(i))
		save_wave("drive_"+audio.MODELS[i])
	tune(2)
	rec.clear_buffer();take.clear()
	await gather(93)
	var close=await gather(38)
	var distant=await gather(43,0.,false,35.)
	await gather(18,0.,false,87.)
	var out=await gather(43,0.,false,87.)
	print("FALLOFF nearby ",close," 35m ",distant," 87m ",out)
	t.check(close>distant*3. and distant>.0001 and out<.0001,"distance attenuates motor then falls silent")
	t.press_key(KEY_ESCAPE)
	rec.clear_buffer()
	for i in 30:await physics_frame
	var n=rec.get_frames_available()
	var buffer=rec.get_buffer(n) if n>0 else PackedVector2Array()
	var max_amp=0.
	for i in range(n/2,n):max_amp=maxf(max_amp,buffer[i].length())
	t.check(max_amp<.0001,"no residual samples on pause")
	for v in audio.voices:v.bus="Master"
	AudioServer.remove_bus(bus)

func trip():
	# Keep the frame watchdog comparable on fast and slow GPUs. This
	# recording spans real audio blocks and cannot be fast-forwarded.
	Engine.max_fps=72
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	audio=m.engine
	await mix()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
