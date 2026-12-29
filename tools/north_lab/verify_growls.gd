extends "res://verify_field_route.gd"

func run():
	await start("growls","growl")
	var e=g.encounter
	e.reset()
	var index=0
	var hashes=[]
	var origin=g.pawn.position
	for k in 6:
		var z=e.spawn(k,origin+Vector3.RIGHT*(1.+.58*k))
		var v=z.voice
		for n in v.TAKES[k]:
			var clip="fever.%d.%d"%[k,n]
			var take=v.fetch(clip)
			var hash_=FileAccess.get_sha256("res://sfx/"+clip+".ogg")
			t.check(not hash_.is_empty() and not hash_ in hashes,"unique "+clip)
			hashes.append(hash_)
			t.check(take!=null and not take.loop and take.get_length()>.5 and take.get_length()<3.2,"independent take "+clip)
		t.check(v.position.y>0. and v.position.y<z.capsule.shape.height and v.get_parent()==z,"jaw origin "+str(k))
		z.call_out("idle")
		t.check(v.audible() and v.channel.bus==preload("res://north_options.gd").AUDIO.voices,"local breath "+str(k))
		t.check(not v.play(k,"idle"),"no double trigger "+str(k))
		z.notice(origin)
		t.check(v.previous=="alert" and v.audible(),"acquisition cuts breath "+str(k))
		t.check(not v.play(-1,"idle") and not v.play(k,"unknown"),"guard unknown cues "+str(k))
		z.enter("strike")
		t.check(v.previous=="strike" and v.last_clip=="fever.%d.1"%k and v.channel.stream==v.fetch(v.last_clip),"windup priority "+str(k))
		t.check(not v.play(k,"alert") and not v.play(k,"hurt"),"flinch cannot drown attack "+str(k))
		await t.wait_frames(3)
		t.check(v.channel.has_stream_playback() and v.channel.max_distance<=28.01,"spatial playback "+str(k))
		var db=v.channel.volume_db
		v.update_mix(true,.35)
		t.check(v.channel.volume_db<db-8. and v.channel.attenuation_filter_cutoff_hz<2800.,"inside vehicle "+str(k))
		v.update_mix(false,.31)
		t.check(is_equal_approx(v.channel.volume_db,db),"leave vehicle "+str(k))
		v.last_ms=-10000
		z.damage("arm",2,true)
		t.check(v.previous=="hurt" and v.audible(),"impact "+str(k))
		z.damage("head",1000,true)
		t.check(v.previous=="dead" and z.hp==0 and v.channel.pitch_scale<.89,"last breath "+str(k))
		index+=v.sequence
		v.stop()
		t.check(not v.audible() and not v.channel.stream,"release "+str(k))
	t.check(index==30 and hashes.size()==15,"full cue matrix")
	e.reset()
	var far=e.spawn(5,origin+Vector3.FORWARD*32.)
	far.call_out("alert")
	t.check(not far.voice.audible(),"no distant decoding")
	var pack=[]
	for i in 8:
		var z=e.spawn(i%6,origin+Vector3.RIGHT*(2.+i))
		pack.append(z)
		z.call_out("idle")
		t.check(z.voice.audible()==(i<2),"crowd idle cap "+str(i))
	for i in 8:
		pack[i].call_out("alert")
		t.check(pack[i].voice.audible()==(i<6),"distant group cap "+str(i))
	pack[7].enter("strike")
	t.check(pack[7].voice.audible() and pack[7].voice.mix_db<-5.,"side attack audible under pressure")
	pack[0].enter("strike")
	t.check(pack[0].voice.audible() and is_zero_approx(pack[0].voice.mix_db),"nearest voice unmixed")
	press(KEY_ESCAPE)
	t.check(g.frozen,"actual pause")
	for z in pack:
		z.call_out("dead")
		t.check(not z.voice.audible() and (not z.voice.channel or not z.voice.channel.stream),"no queued on pause")
	await t.wait_frames(3)
	press(KEY_ESCAPE)
	t.check(not g.frozen,"resume")
	pack[0].call_out("hurt")
	t.check(pack[0].voice.audible(),"next cue allowed")
	g.silence_for_exit()
	t.check(not pack[0].voice.audible() and not pack[0].voice.channel.stream,"queued exit")
	await t.wait_frames(3)
	end()
