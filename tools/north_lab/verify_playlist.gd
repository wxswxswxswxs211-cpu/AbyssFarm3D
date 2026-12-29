extends "res://verify_demo_menu.gd"
# Exercise the actual decoder and playlist, without seeking, a sound card
# or real-time waits. All times below are seconds of mixed audio.
const Music=preload("res://north_score.gd")
const Pref=preload("res://north_options.gd")
const MISSING="res://sfx/score.missing.ogg"
const ORDER=["Switchyard","Hollowing","Thaw"]
const BLOCK=1024

func render(playback:AudioStreamPlayback,seconds:float)->float:
	var left=roundi(seconds*AudioServer.get_mix_rate())
	var energy=0.
	var samples=0
	while left>0:
		var n=mini(left,BLOCK)
		var audio=playback.mix_audio(1.,n)
		if audio.size()!=n:return -1.
		for i in range(0,n,32):
			energy+=audio[i].length_squared()
			samples+=2
		left-=n
	return sqrt(energy/maxi(1,samples))

func cycles(list):
	var player=list.instantiate_playback()
	player.start()
	for lap in 2:
		for i in list.stream_count:
			var track=list.get_list_stream(i)
			var label="cycle %d, track %d "%[lap+1,i+1]
			var direct=track.instantiate_playback()
			direct.start()
			var ref=render(direct,10.)
			direct.stop()
			var first=render(player,10.)
			expect(ref>.001 and absf(first-ref)<ref*.04,label+"matches the intended recording")
			var body=render(player,track.get_length()-10.04)
			expect(body>.001 and body<.15,label+"continues through the body")
			var tail=render(player,.04)
			expect(tail>=0. and tail<.001,label+"quiet seam")
		expect(player.is_playing(), "continues past the final track "+str(lap+1))
	expect(render(player,10.)>.001 and player.get_loop_count()==2,"two full cycles return to music")
	player.stop()
	expect(not player.is_playing(),"stop is final")

func trip():
	var list=Music.playlist()
	var old=FileAccess.file_exists(Music.TRACKS.back())
	expect(list and list.loop and not list.shuffle,"repeat the playlist in sequence")
	expect(list and list.stream_count==(4 if old else 3),"all available recordings")
	if list and list.stream_count>=3:
		for i in ORDER.size():
			var track=list.get_list_stream(i)
			expect(track is AudioStreamOggVorbis and not track.loop and track.tags.get("title")==ORDER[i],"single play "+ORDER[i])
		if old and list.stream_count==4:
			var wav=list.get_list_stream(3)
			expect(wav is AudioStreamWAV and wav.loop_mode==AudioStreamWAV.LOOP_DISABLED,"legacy song cannot trap rotation")
		expect(absf(list.get_length()-(638. if old else 278.))<.02,"complete playing time")
		cycles(list)
	var partial=Music.playlist([MISSING,Music.TRACKS[1],MISSING,Music.TRACKS[2]])
	expect(partial and partial.stream_count==2 and partial.get_list_stream(0).tags.title==ORDER[1] and partial.get_list_stream(1).tags.title==ORDER[2],"missing songs leave no empty slots")
	var single=Music.playlist([MISSING,Music.TRACKS[2]])
	expect(single and single.stream_count==1 and single.loop,"one available song can continue")
	expect(Music.playlist([MISSING])==null,"empty library stays silent")
	var options=Pref.factory()
	expect(options.music==70,"lower initial music level")
	for value in [0,25,100]:
		var saved=Pref.validate({"version":1,"options":{"music":value}})
		expect(saved.music==value,"preserve saved music "+str(value))
		Pref.mix(saved)
		expect(AudioServer.is_bus_mute(Pref.channel(Pref.AUDIO.music))==(value==0) and not AudioServer.is_bus_mute(Pref.channel(Pref.AUDIO.steps)),"independent mute "+str(value))
	Pref.mix(options)
	print("RESULT ",passes," checks, ",failed," failures")
	quit(1 if failed else 0)
