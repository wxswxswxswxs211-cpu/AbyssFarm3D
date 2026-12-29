extends "res://verify_steps.gd"
# Isolates footwear without changing surface, animation, or mix settings.
func samples():
	super.samples()
	for k in snd.TRACKS:
		var ok=snd.bank[k].size()==snd.TRACKS[k]
		for a in snd.bank[k]:ok=ok and not a.loop and a.get_length()>.19 and a.get_length()<.51
		t.check(ok,"short one-shots "+k)
	var soles={"":"bare","shoes":"shoe","boots":"boot","wrap0":"wrap"}
	var reach={}
	var baseline=g.slots.duplicate()
	var place=g.pawn.position
	for id in soles:
		var sole=soles[id]
		for k in soles:
			if k:g.slots[k]="feet" if k==id else "used"
		t.check(snd.worn(g)==sole,"reads equipped "+sole)
		for ground in snd.GROUND:
			var prev
			for tick in 5:
				var clip="stride/walk" if tick==2 else "stride/land" if tick==3 else "stride/sprint"
				snd.silence()
				snd.contact(ground,clip,tick%2,.33,0.,sole)
				var p=pick("boot")
				t.check(p.playing and p.stream in snd.bank[sole] and prev!=p.stream and pick("ground").stream in snd.bank[ground] and p.bus=="NorthSteps" and snd.last_sole==sole,sole+" "+ground+" "+clip)
				prev=p.stream
		snd.contact("Concrete","stride/jog",0,.0,0.,sole)
		reach[sole]=snd.reach("stride/jog",0.)
		for mode in ["powder","wade","dry"]:
			snd.silence()
			snd.contact("Concrete","stride/jog",1,.25,.23 if mode=="powder" else 0.,sole,1. if mode=="wade" else .0)
			var layer=snd.weather_voices[snd.cursor]
			t.check((not layer.playing and snd.last_weather=="") if mode=="dry" else (layer.playing and layer.stream in snd.bank[mode] and layer.bus=="NorthSteps"),mode+" on "+sole)
		snd.silence()
		snd.contact("Metal","stride/crawl",0,.2,0.,sole)
		t.check(active_layers()==1 and not pick("boot").playing,"no heel on crawl "+sole)
		visit_at(548.,3.1)
		g.yaw=PI/2.;g.active="";g.refresh();g.energy=100.
		g.zone.shift.set_weather(g,0,true);g.zone.shift.ice=0.;g.zone.shift.snow_depth=0.;g.zone.shift.wetness=.0
		for i in 22:move_frame(Vector2.ZERO,false)
		var before=snd.events
		for i in 40:move_frame(Vector2.UP,true)
		t.check(snd.events>before and snd.last_sole==sole and pick("boot").stream in snd.bank[sole] and snd.last_weather=="","running from harbour "+sole)
	t.check(reach.wrap<reach.bare and reach.bare<reach.shoe and reach.shoe<reach.boot,"distinct footstep reach")
	g.zone.shift.wetness=.92;g.zone.shift.air=20.
	snd.touch(g,"Concrete","stride/jog",0)
	t.check(snd.last_weather=="wade","rain on hard surface")
	g.pawn.position=Vector3.ZERO
	snd.touch(g,"Concrete","stride/jog",1)
	t.check(snd.last_weather=="","indoors no wet ground")
	g.pawn.position=Vector3(4351,g.Sea.SEA-.27,1290.)
	snd.touch(g,"Gravel","stride/walk",0)
	t.check(snd.last_weather=="wade","shallow coast")
	g.pawn.position=place
	g.slots.assign(baseline)
	g.refresh()
	snd.silence()
	var clean=true
	for p in snd.weather_voices:clean=clean and not p.playing and not p.stream
	t.check(clean,"rain audio cleared")
