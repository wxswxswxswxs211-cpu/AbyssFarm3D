extends SceneTree
# Discrete tests exercise the game rules without relying on frame pacing.
# The mounted, real-world test also checks saving, noise, held views and UI.
const Health=preload("res://thermal_strain.gd")
var g
var t=preload("res://checks.gd").new()
func _initialize():call_deferred("run")

func thermal():
	var h=Health.new()
	for i in 250:h.update(1.,36.8,0.,-10.,false,false,false,true,false)
	t.check(h.phase==0 and h.strain==0.,"cold air alone does not trigger illness")
	for i in 19:h.update(1.,35.5,85.,1.,false,false,false,true,false)
	t.check(h.phase==0 and h.strain>0.,"brief chill does not trigger cough")
	for i in 80:h.update(1.,36.7,0.,19.,true,true,false,true,false)
	t.check(h.strain==0.,"dry warmth removes brief exposure")
	var sequence=[]
	var events=[]
	var age=0.
	h.rng.seed=17
	for i in 1600:
		var before=h.phase
		h.update(.1,35.,86.,2.,false,false,false,true,false)
		if before!=h.phase:sequence.append(h.phase)
		age+=.1
		var event=h.next_event(true)
		if event!="":
			t.check(age>3.95 and event!="wipe","no stacked symptoms "+event)
			events.append(event);age=0.
	t.check(sequence==[Health.COLD,Health.FEVER],"progression to fever")
	t.check("cold" in events and "feverish" in events and events.size()<20,"intermittent respiratory events")
	var old=h.record()
	var other=Health.new()
	other.restore(JSON.parse_string(JSON.stringify(old)))
	t.check(other.phase==h.phase and absf(other.quiet-h.quiet)<.001 and is_equal_approx(h.strain,other.strain),"numeric JSON round trip")
	for i in 250:
		var before=h.phase
		h.update(1.,36.8,0.,17.,true,true,true,true,false)
		if before!=h.phase:sequence.append(h.phase)
	t.check(sequence==[1,2,1,0] and h.flush<.001,"recovery stages and clear fever")
	for i in 135:h.update(.4,38.5,24.,29.,false,false,false,true,true)
	t.check(h.strain==0. and h.sweat>.99 and h.next_event(false)=="","overheat does not mean infection")
	t.check(h.next_event(true)=="wipe" and h.next_event(true)=="","wipe waits for hand and cools down")
	h.restore({"strain":INF,"sweat":-1.,"phase":2,"quiet":9999.,"groan":"bad"})
	t.check(h.phase==0 and h.sweat==0. and h.quiet<5. and h.groan_in==0.,"malformed entries contain no persistent effects")
	h.restore({})
	t.check(h.record()==Health.new().record(),"present-day defaults for old saves")

func run():
	if not OS.get_cmdline_user_args().has("--seasons") or DisplayServer.get_name()!="headless":quit(2);return
	thermal()
	g=load("res://review.tscn").instantiate()
	if FileAccess.file_exists(g.auto_path()) or FileAccess.file_exists(g.path_save()):
		g.free();quit(2);return
	root.add_child(g)
	for i in 9:await physics_frame
	t.g=g;g.set_physics_process(false)
	var s=g.signs
	var k=g.kit
	t.check(g.identity.locked and not g.studio_active(),"isolated winter")
	var hold=g.active
	g.active="";g.refresh()
	g.run=false;g.jumped=false;g.pawn.velocity=Vector3.ZERO
	g.play.posture(0,true)
	s.restore({})
	t.check(g.rig.get_node_or_null("LivingStance")!=null,"live skeleton has breathing and arms")
	t.check(g.hand_view.get_child(0).find_child("ResponseHands",true,false)!=null,"view skeleton has matching modifier")
	var sex=g.female
	for key in ["m","f"]:
		g.female=key=="f"
		for kind in ["cold","feverish"]:
			var played={}
			var previous=""
			var unique=true
			for i in 30:
				var name_=s.pick(kind)
				var sample=s.sample(name_)
				unique=unique and name_!=previous and name_.begins_with(kind+"_"+key)
				if sample:played[name_]=sample.get_length()
				previous=name_
			t.check(unique and played.size()==(3 if kind=="cold" else 2),"rotating voice "+key+kind)
			for name_ in played:
				t.check(played[name_]>.35 and played[name_]<2. and not s.sample(name_).loop,"finite "+name_)
	g.female=sex
	for first in [false,true]:
		g.first=first
		g.camera_tick(.05)
		k.air_here=-11.
		s.hold(false)
		s.mist.tick(g,.066,.54,-11.,0.)
		t.check(s.mist.living>0 and s.mist.parts.size()==14,"cold plume "+str(first))
		t.check(s.mist.lips(g).distance_to(g.eye())<.4,"head anchor "+str(first))
		# Force the upper bound as well as exercising a randomly timed puff.
		var p=s.mist.parts[posmod(s.mist.cursor-1,s.mist.COUNT)]
		p.life=1.27*1.08
		var emitted=s.mist.total
		s.mist.tick(g,.08,.53,15.,0.)
		t.check(p.age<p.life and p.age>.146,"dissolve instead of popping in warmth")
		for i in 28:s.mist.tick(g,.04,.53,15.,0.)
		t.check(s.mist.living==0 and s.mist.total==emitted and p.age==p.life,"clear in warmth")
		s.mist.tick(g,.11,.58,-10.,1.)
		s.hold(true)
		t.check(s.mist.living==0 and s.paused,"menu hush "+str(first))
		s.hold(false)
	var old_site=g.motor.site
	var old_seat=g.motor.seat
	g.motor.seat=0
	for slot in [124,120,114]:
		g.motor.site=slot
		s.mist.tick(g,.16,.54,-13.,.0)
		t.check((s.mist.living>0)==(slot!=120),"bike and dinghy exhale, sedan shelters "+str(slot))
	g.motor.seat=old_seat;g.motor.site=old_site
	s.mist.clear()
	k.temperature=38.8;k.air_here=32.;k.heat_stress=true
	for i in 45:s.tick(.1)
	t.check(s.illness.sweat>.7 and s.illness.phase==0,"summer wet skin, no fever")
	t.check(s.anim=="wipe","wipe during idle")
	s.tick(.27);s.show(.02)
	t.check(s.reach>.2 and g.hand_view.visible,"near hand")
	g.lock="take"
	s.tick(.04)
	t.check(s.reach==0. and s.glance_only,"pickup takes priority")
	g.lock=""
	s.restore({})
	var previous=g.slots.duplicate()
	var former=k.equipped("head")
	if former:g.slots[former]="used"
	g.slots.ng_riot_duty="head"
	g.refresh()
	for i in 60:s.tick(.1)
	t.check(s.illness.sweat>.7 and s.anim=="" and s.hands_clear,"hot under riot helmet, forearm stays clear")
	s.begin("cold");s.variant=0
	s.performance(.15)
	t.check(s.voiced and s.cough>.7 and s.reach==0. and s.mist.shield(g),"closed shield cough without palm")
	s.finish()
	g.outfitter.lift=1.
	s.begin("cold");s.variant=0
	s.performance(.31)
	t.check(s.reach>.9 and not s.mist.shield(g),"lifted visor clears the hand")
	g.outfitter.lift=.56
	s.performance(.05)
	t.check(s.reach==0. and s.voiced,"lowering visor interrupts only the hand")
	g.outfitter.lift=1.
	s.performance(.053)
	t.check(s.reach==0.,"no jump back on raising visor")
	g.outfitter.lift=.0
	s.finish()
	g.slots.ng_riot_duty=previous.ng_riot_duty
	g.slots.ng_cross_apron="head"
	g.refresh()
	s.begin("cold");s.variant=0;s.performance(.15)
	t.check(s.reach==0. and s.mist.shield(g),"motorcycle helmet chin guard")
	s.finish()
	g.slots.ng_cross_apron=previous.ng_cross_apron
	g.slots.ng_steel_duty="head"
	g.refresh()
	t.check(s.contact_allowed("cold") and not s.brow_clear(),"steel brim, open mouth")
	g.slots.ng_steel_duty=previous.ng_steel_duty
	if former:g.slots[former]="head"
	g.refresh()
	var prior_mask=g.mask.visible
	g.mask.visible=true
	t.check(not s.contact_allowed("cold") and not s.brow_clear(),"covered face stays clear")
	g.mask.visible=prior_mask
	t.check(g.slots==previous,"keep original loadout")
	s.restore({})
	g.first=false
	k.temperature=35.;k.air_here=-4.;k.heat_stress=false;k.hearth_close=false
	k.indoors_now=false
	for id in k.wet:
		if g.slots[id] in k.WORN:k.wet[id]=86.
	var peak=0.
	var seen=[]
	for i in 1170:
		s.tick(.1)
		peak=maxf(peak,s.shiver)
		if s.voiced and s.anim and s.anim not in seen:seen.append(s.anim)
	t.check(peak>.35,"intermittent shiver at idle")
	g.run=true
	s.tick(.03)
	t.check(not s.hands_clear and s.shiver==0.,"sprint suppresses hand and shiver")
	g.run=false
	k.hearth_close=true
	for i in 16:s.tick(.05)
	t.check(s.shiver==0.,"by stove shiver subsides")
	k.hearth_close=false
	t.check(s.illness.phase==2 and seen.has("cold") and seen.has("feverish"),"wet and cold survivor coughs then groans")
	t.check(s.reading()<36.,"severe cold remains readable")
	k.temperature=36.8
	t.check(s.reading()>38. and s.caption()=="发烧","residual fever after rewarming")
	var before=g.identity.thirst_clock
	g.identity.thirst_clock=.0
	g.identity.tick(1.)
	t.check(g.identity.thirst_clock>2.,"fever adds thirst")
	g.identity.thirst_clock=before
	t.check(is_equal_approx(g.supplies.reading(g,g.supplies.stock.find_key("nw_meter")),s.reading()),"digital thermometer and body agree")
	g.ui.redraw_bag()
	t.check(g.ui.health.text.contains("发烧"),"inventory fever label")
	g.active=hold;g.refresh()
	g.kit.temperature=36.8
	g.field_test=false
	var file_name="user://isolated_signals.json"
	g.store_game(file_name)
	var previous_record=s.illness.record()
	var saved=JSON.parse_string(FileAccess.get_file_as_string(file_name))
	t.check(saved is Dictionary and saved.has("symptoms"),"real gameplay writes illness")
	s.restore({});g.restore(file_name)
	t.check(s.illness.phase==2 and absf(s.illness.strain-previous_record.strain)<.003 and s.anim=="","restore and no ghost sound")
	g.identity.respawn()
	t.check(s.illness.phase==0 and s.illness.strain==0. and not s.voice.playing,"new survivor does not inherit fever")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
