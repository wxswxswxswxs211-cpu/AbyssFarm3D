extends "res://verify_hand_room.gd"

func tap():
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=true;g.route_input(ev)
	ev.pressed=false;g.route_input(ev)

func lighting():
	var light=g.pocket
	g.zone.shift.set_time(108.)
	g.zone.paint_sky()
	g.pawn.position=Vector3(.0,.023,2.27)
	g.yaw=.25;g.pitch=-.22;g.first=true
	g.active=""
	g.slots.flip="p2"
	g.slots.lighter="p1"
	for id in ["lighter","flip"]:
		g.kit.select(id)
		for side in 2:
			var name_=id+("_right" if side==0 else "_left")
			if g.left_hand!=(side==1):press(KEY_Y)
			await frame();await frame()
			await picture(name_+"_dark")
			tap();await frame()
			t.check(light.active==id and light.glow.visible and light.tip.visible and not g.lit,"ignite on click "+name_)
			t.check(light.sound.stream==light.noises["strike" if id=="lighter" else "cap"],"correct start sound "+name_)
			if not light.wick:continue
			for first in [true,false]:
				g.first=first
				await frame();await frame()
				var appearance="eye" if first else "body"
				var label=name_+"_"+appearance
				t.check(light.wick.is_inside_tree() and light.wick==((g.pov_prop if first else g.hand_prop).find_child("Wick",true,false)),"real wick "+label)
				var prev=light.tip.global_position
				var energy=light.glow.light_energy
				g.pawn.position.x+=.24
				g.yaw+=.18
				await frame(.084);await frame(.057)
				var gap=light.tip.global_position.distance_to(light.wick.global_position)
				t.check(gap<.012 and light.tip.global_position.distance_to(prev)>.05,"light follows hand "+label+" %.4f"%gap)
				t.check(light.tip.global_position.distance_to(light.glow.global_position)<.112 and not is_equal_approx(energy,light.glow.light_energy) and light.glow.shadow_enabled,"close flicker and shadows "+label)
				if first:t.check(g.cam.is_position_in_frustum(light.tip.global_position),"flame within screen "+label)
				await picture(label)
				g.pawn.position.x-=.24;g.yaw-=.18
			g.first=true
			if id=="lighter" and side==0:
				g.pitch=-.92;await frame();await frame()
				await picture("looking_down")
				g.pitch=-.22
			press(KEY_L)
			t.check(not light.active and not light.tip.visible and not light.glow.visible and not g.lit,"close cap "+name_)
			await frame()
	# Move out of the shop's fluorescent spill without changing the time.
	tap();await frame()
	g.pawn.position=Vector3(.5,.026,-5.37)
	g.yaw=PI;g.pitch=-.12
	g.zone.shift.set_time(94.);g.zone.paint_sky()
	await frame();await t.wait_frames(3)
	await picture("back_wall")
	g.pawn.position=Vector3(-2.,.032,-6.38);g.yaw=3.42;g.pitch=-.31
	await frame();await frame()
	await picture("corner_lit")
	tap();await frame();await t.wait_frames(3)
	await picture("corner_unlit")
	g.pawn.position=Vector3(.5,.026,-5.37)
	g.yaw=PI;g.pitch=-.12
	await frame()
	await picture("back_unlit")
	tap();await frame()
	g.pawn.position=Vector3(.0,.023,2.27)
	g.yaw=.24;g.pitch=-.22
	g.kit.select("flip")
	g.refresh()
	await frame()
	t.check(light.active=="flip" and light.tip.visible and is_instance_valid(light.wick),"survives refresh")
	g.kit.select("lighter")
	t.check(not light.active and not light.glow.visible,"swap puts it out")
	tap();await frame()
	press(KEY_Y);await frame();await frame()
	t.check(light.active=="lighter" and light.glow.visible,"hand switch preserves the flame")
	g.pawn.position=Vector3(4580.,g.Sea.SEA-1.5,580.)
	g.pocket.sync(g,.016)
	t.check(not light.active and not light.glow.visible,"going into the sea")
	g.pawn.position=Vector3(0.,.022,2.27)
	g.first=true;g.yaw=.0;g.pitch=-.24
	g.kit.select("lighter")
	g.use("lighter")
	await frame();await frame()
	t.check(light.active=="lighter","away from the hob")

func meals():
	var n=g.nutrition
	g.run=false;g.kit.temperature=36.8
	for i in 5:
		g.food=[0,10,26,56,92][i]
		g.energy=0.
		g.burden.pace(g,false,.5,.0)
		t.check(n.stage(g.food)==i and n.name_of(g.food)==n.LABELS[i] and absf(g.energy-4.*(1.-.24*g.burden.factor)*n.RATES[i])<.0005,"food controls recovery "+str(i))
	g.food=25;n.digestion=0.
	g.identity.hunger_clock=0.
	n.meal(g,40,315.);n.advance(g,50.)
	t.check(g.food==65 and n.digestion==265. and is_equal_approx(g.identity.hunger_clock,27.),"cooked meal")
	n.meal(g,40,315.);n.meal(g,26,185.)
	t.check(g.food==100 and n.digestion==420.,"bounded digestion")
	n.digestion=17.;n.meal(g,26,185.)
	t.check(n.digestion==17.,"cannot stockpile when full")
	g.food=50;n.digestion=0.;g.identity.hunger_clock=0.
	n.advance(g,100.)
	t.check(g.food==48,"basic rate")
	g.run=true;g.kit.temperature=34.
	n.advance(g,100.)
	t.check(g.food==44,"cold and running")
	g.run=false;g.kit.temperature=36.8
	g.food=16;g.identity.hunger_clock=49.9;n.advance(g,.18)
	t.check(g.food==15 and g.note.contains("饥饿") and n.rumble.playing,"one warning on crossing")
	g.food=1;g.identity.hunger_clock=49.9;n.advance(g,.2)
	t.check(g.food==0 and g.note.contains("生命"),"starvation")
	g.food=17;n.meal(g,26,185.)
	g.active="lighter";g.refresh();await frame()
	t.check(g.store_game("user://pocket.json"),"save")
	var d=JSON.parse_string(FileAccess.get_file_as_string("user://pocket.json"))
	g.food=2;n.digestion=0.;g.pocket.snuff()
	g.restore("user://pocket.json")
	await frame();await frame()
	t.check(g.food==43 and n.digestion==185. and g.pocket.active=="lighter" and g.pocket.tip.visible,"read both "+g.note)
	d.erase("digestion");d.erase("pocket")
	var out=FileAccess.open("user://earlier.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(d));out.close()
	var before=FileAccess.get_sha256("user://earlier.json")
	g.restore("user://earlier.json")
	t.check(g.food==43 and n.digestion==0. and not g.pocket.active and before==FileAccess.get_sha256("user://earlier.json"),"legacy data preserved")
	for k in ["food","digestion"]:
		for v in ["2",true,-1.,999.,[0],null]:
			d[k]=v
			t.check(not n.valid(d),"invalid "+k+" "+str(v))
		d[k]=38.

func run():
	if not OS.get_cmdline_user_args().has("--pocket") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	filter="pocket_"
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(5)
	await t.wait_frames(4)
	g.set_physics_process(false)
	await lighting()
	await meals()
	g.silence_for_exit()
	await t.wait_frames(3)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
