extends "res://verify_freight.gd"
# --headless -s verify_steps.gd -- --quay --crossing (disposable profile)
var snd
func active_layers():
	var n=0
	for pool in snd.voices.values():
		for p in pool:
			if p.playing:n+=1
	return n
func pick(layer):
	return snd.voices[layer][snd.cursor]
func samples():
	snd.rng.seed=8171
	t.check(snd.bank.boot.size()==7 and snd.bank.cloth.size()==4,"11 new original clips")
	t.check(snd.voices.size()==3 and active_layers()==0,"no running loop while idle")
	for ground in ["Concrete","Grass","Gravel","Stairs","Wood"]:
		snd.silence()
		var prev={}
		for i in 8:
			snd.contact(ground,"stride/sprint",i%2,.42,0.)
			var unique=true
			for k in snd.LAYERS:
				var source=pick(k)
				unique=unique and source.playing and source.stream!=prev.get(k) and not source.stream.loop
				prev[k]=source.stream
			t.check(unique and pick("ground").stream in g.zone.sets[ground],"distinct takes "+ground+" "+str(i))
			if i==1:t.check(active_layers()==6,"preserve preceding step tails on "+ground)
	snd.silence()
	var gains=[]
	for clip in ["crawl","crouch","walk","jog","sprint"]:
		snd.silence()
		snd.contact("Concrete","stride/"+clip,0,.25,0.)
		gains.append(pick("ground").volume_db)
		t.check(active_layers()==(3 if clip in ["jog","sprint"] else 1),"movement audio layers "+clip)
	var sorted=gains.duplicate();sorted.sort()
	t.check(sorted==gains,"quietest when crawling, loudest when sprinting")
	var dry=pick("boot").volume_db
	var unladen=pick("cloth").volume_db
	snd.contact("Grass","stride/sprint",1,1.,.23)
	t.check(pick("boot").volume_db<dry-3. and pick("cloth").volume_db>unladen+1.,"soft snow muffles boot, heavy pack rustles")
	snd.silence()

func move_frame(dir,sprint):
	g.travel(DT,dir,false,sprint)
	g.anim.advance(DT)

func rhythm():
	visit_at(548.,3.1)
	g.yaw=PI/2.;g.active="";g.refresh();g.energy=100.
	g.zone.shift.set_weather(g,0,true);g.zone.shift.ice=0.;g.zone.shift.snow_depth=0.
	var old=snd.events
	for i in 20:move_frame(Vector2.ZERO,false)
	t.check(g.pawn.is_on_floor() and snd.events==old,"no footsteps at rest")
	var frames=[]
	var beats=[]
	for i in 145:
		var before=snd.events
		move_frame(Vector2.UP,true)
		if snd.events!=before:
			frames.append(i);beats.append(g.gait.last_beat)
	print("Foot contacts ",frames," ",beats," dt=",DT," ",g.pawn.position," ",snd.last_ground)
	t.check(g.run and snd.last_motion=="stride/sprint" and snd.last_ground=="Concrete","shift plus forward on harbour pavement")
	t.check(frames.size()>=6 and frames.size()<=9,"cadence follows sprint clip")
	for i in range(1,frames.size()):
		var span=(frames[i]-frames[i-1])*DT
		t.check(span>=.24 and span<.42 and beats[i]!=beats[i-1],"alternating contacts "+str(i))
	old=snd.events
	for i in 60:move_frame(Vector2.ZERO,false)
	t.check(snd.events==old,"release movement")
	for i in 68:move_frame(Vector2.UP,false)
	t.check(snd.events>old and snd.last_motion=="stride/jog","regular jog uses running layers too")
	old=snd.events
	g.play.jump_or_climb()
	t.check(g.jumped,"begin jump")
	for i in 22:move_frame(Vector2.UP,true)
	t.check(g.jumped and snd.events==old,"no floating footfalls")
	for i in 91:move_frame(Vector2.ZERO,false)
	t.check(snd.events==old+1 and snd.last_motion=="stride/land","one impact when landing")
	m.sit(g,0)
	t.check(active_layers()==0 and g.gait.last_beat==-1,"getting in stops shoe/cloth and clears beat")
	old=snd.events
	for i in 30:g._physics_process(DT)
	t.check(snd.events==old,"driving cannot trigger footsteps")

func trip():
	if not OS.get_cmdline_user_args().has("--crossing"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight
	snd=g.zone.steps
	samples()
	rhythm()
	g.zone.stop_sounds()
	t.check(active_layers()==0,"clean audio shutdown")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
