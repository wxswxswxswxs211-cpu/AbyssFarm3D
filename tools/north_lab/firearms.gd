extends Node
const Line=preload("res://fireline.gd")
var line=Line.new()
const Book=preload("res://arsenal_book.gd")
var bash=preload("res://stock_check.gd").new()
var rack=preload("res://armory_posts.gd").new()
const GUNS=["sling1","sling2","pistol","double12"]
const SRC=["ref_m4","ref_romero","","ref_romero"]
const NAMES=["M4","Romero","K9","并列双管"]
const SUPPLY=preload("res://range_supply.gd")
const FORMS=preload("res://range_forms.gd")
const DEFAULT=SUPPLY.DEFAULT
const RECOVERY=[.102,1.04,.215,.37]
const RECOIL=[.016,.033,.021,.038]
const BRACE=[1.,.37,.57]
var trigger_held=false
var supply=SUPPLY.new()
var reports=[]
var quiet=preload("res://quiet_mount.gd").new()
var attachment:Label
var g
var ammo=supply.restore({})
var views=[]
var clips=[]
var players=[]
var equipped=-1
var weapon_id=""
var ads=false
var r_time=-1.
var remaining=0.
var duration=0.
var mode=""
var pulse=0.
var kick=0.
var acoustics=preload("res://report_space.gd").new()
var response=preload("res://shot_response.gd").new()
var burst=preload("res://report_light.gd").new()
var flash:OmniLight3D
var sound=AudioStreamPlayer.new()
var live=[]
var feedback=""
var feedback_time=0.
var panel:Control
var mark:Label
var body:Node3D
var trace_id=0
var arms_palette=preload("res://view_skin.gd").new()
var impacts=preload("res://impacts.gd").new()
var clearance=preload("res://muzzle_clearance.gd").new()
var parts=[]
var rigs=[]
var sight_time=0.
var sight_weight=0.
var kept=0
var incoming=0
var spent={}
enum Shell {ABSENT,SEATED,OUT,IN}
func setup(game):
	g=game
	bash.setup(self)
	sound.bus=preload("res://north_options.gd").AUDIO.report
	add_child(sound)
	flash=OmniLight3D.new();g.cam.add_child(flash);flash.omni_range=3.45;flash.light_color=Color("ffb354");flash.position=Vector3(.15,.02,-.91);flash.hide()
	burst.attach(self)
	var forms=FORMS.new()
	line.setup(g,self)
	rack.setup(g)
	reports=[load_wav("m4_report"),load_wav("romero_report"),load_wav("catch")]
	sound.max_polyphony=5
	quiet.setup(g,self)
	acoustics.setup(self)
	# Bake the source barrels at rest once. The two break-actions share
	# the actual character's arms at every stage, including the hinge.
	for i in GUNS.size():
		views.append(g.hand_view);players.append(null);clips.append({})
		rigs.append(null);parts.append(null)
		if i==2:continue
		var ob=g.zone.make_asset(SRC[i])
		g.cam.add_child(ob);ob.hide()
		var ap=ob.find_children("*","AnimationPlayer",true,false)[0]
		ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var names={}
		var keys={"idle":"|Idle|","fire":"|Fire|","reload":"|Reload|","empty":"|Reload_Empty|","draw":"|Draw|"} if i==0 else {"idle":"2hrAim"}
		for name in ap.get_animation_list():
			for k in keys:
				var pattern=keys[k]
				if (not i and name.begins_with("Armature") and pattern in name) or (i and name.ends_with(pattern)):names[k]=name
		ap.play(names.idle);ap.advance(.006)
		if i==3:forms.twin_barrels(ob)
		static_gun(i,ob)
		if i<2:
			g.WORLD[GUNS[i]][0]=NAMES[i]
			g.WORLD[GUNS[i]][3]=.88 if i==0 else .6
		if i:
			ob.free()
			continue
		views[i]=ob;players[i]=ap;clips[i]=names
		rigs[i]=ob.find_children("*","Skeleton3D",true,false)[0]
		parts[i]=ob.find_child("Mag1",true,false)
	arms_palette.setup(g)
	impacts.setup(g)

func ui_setup():
	line.ui(g)
	panel=preload("res://ammunition_readout.gd").new()
	g.ui.hud.add_child(panel)
	attachment=g.ui.txt(g.ui.hud,"",40,632,405,20,12,"d1d7dc")
	attachment.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	g.ui.outline(attachment)
	attachment.hide()
	mark=g.ui.txt(g.ui.hud,"",624,370,118,28,12,"f3eee6",true);g.ui.outline(mark)
func static_gun(i,ob):
	# Keep the source animation, camera sleeves, sockets and loading tracks.
	preload("res://refit_arms.gd").new().restore_source(g.zone,GUNS[i],ob)
func _exit_tree():
	acoustics.silence()
	sound.stop();sound.stream=null
	line.action.stop();line.action.stream=null
func custom():
	return weapon_id in Line.RIG or weapon_id in Book.GUNS
func scope():
	return weapon_id in Line.AIM or Book.level(weapon_id)>0
func lens():
	return float(Book.level(weapon_id)) if Book.level(weapon_id)>0 else Line.AIM.get(weapon_id,46.)
func is_gun(id):
	return id in Book.GUNS or id in Line.RIG or id in GUNS or id=="pistol_duty" or id in SUPPLY.EXTRA
# Keep save coordinates on the supporting surface. The model is mounted
# upright for the hand and the back, but rests on its broad side in the world.
func ground(id,key,at_point,length):
	var root=Node3D.new()
	g.zone.add_child(root)
	root.position=at_point
	var prop=g.zone.fit(key,root,Vector3.ZERO,length)
	var raw=g.zone.bounds(root)
	if raw.size.x<=raw.size.z:
		prop.rotation.z=PI*.5
	else:
		prop.rotation.x=-PI*.5
		prop.rotation.y=-PI*.5
	var box=g.zone.bounds(root)
	prop.position-=Vector3(box.get_center().x,box.position.y,box.get_center().z)
	root.rotation.y={"sling2_hut":PI*.5-.036,"sling1":.109,"sling2":-.146,
		"double12_angling":-.12,"mag9":.41,"mag9_far":-.55}.get(id,.24 if key=="pistol" else -.17)
	if id.begins_with("ns_"):
		var angle=sin(float(id.hash()%128))
		var offset=.074 if id in Book.GUNS and Book.action(id)=="bow" else .201 if id in Book.SLING else .63
		root.rotation.y=angle*offset+(PI if id.hash()%2 else .0)
	root.set_meta("pickup_height",box.size.y)
	root.set_meta("pickup_size",box.size)
	return root
func sync():
	var index=Line.RIG[g.active] if g.active in Line.RIG else 2 if g.active=="pistol_duty" else SUPPLY.EXTRA.get(g.active,GUNS.find(g.active))
	if g.active in Book.GUNS:index=2 if Book.hand(g.active) else 0
	if equipped==index and (index<0 or weapon_id==g.active):return
	reset()
	equipped=index
	weapon_id=g.active
	if equipped>=0:
		clip("draw")
		mode="draw";duration=.65;remaining=duration
func reset():
	bash.cancel()
	sight_time=0.;sight_weight=0.
	clearance.reset()
	for ob in views:
		if ob!=g.hand_view:ob.hide()
	trigger_held=false
	equipped=-1;ads=false;r_time=-1.;remaining=0.;duration=0.;mode="";kick=0.;pulse=0.
	g.focus=false;flash.hide()
	response.clear();burst.clear()
	if panel:panel.hide();mark.text="";attachment.hide();line.optic.hide()
func clip(k):
	if equipped<0 or not players[equipped] or custom():return
	var p=players[equipped]
	var name=clips[equipped].get(k,clips[equipped].idle)
	# Idle omits static channels. Without a reset Main_j retains the
	# state of a cancelled draw, and Mag1_j can stay below the player.
	p.stop()
	rigs[equipped].reset_bone_poses()
	p.play(name,0.);p.seek(.006,true);p.advance(.001)
func stop():
	if mode=="bash":bash.cancel()
	trigger_held=false
	clearance.held=false
	ads=false;g.focus=false;mode="";remaining=0.;r_time=-1.
	if equipped>=0:clip("idle")

func prepare_view(dt):
	if equipped<0 or g.lock!="" or g.portrait:
		sight_time=0.;sight_weight=0.
		clearance.reset()
		return
	clearance.probe(g,equipped,-g.cam.global_basis.z,dt)
	if clearance.blocked and ads:
		ads=false;g.focus=false
		if not mode:clip("idle")
	elif clearance.held and not ads and not mode and clearance.ready():
		ads=true;g.focus=true
		clip("idle")
	sight_time=move_toward(sight_time,1. if ads else 0.,dt*(6.25 if ads else 7.25))
	sight_weight=smoothstep(0.,1.,sight_time)

func input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:trigger_held=false
	if equipped<0 or g.lock!="" or g.play.atlas or g.frozen or g.inspection or g.portrait:return false
	if (e is InputEventKey and e.keycode==KEY_J) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_XBUTTON1):
		if e.pressed and not e.is_echo():bash.start(self)
		return true
	if e is InputEventKey and e.keycode==KEY_U:
		if e.pressed and not e.echo:
			if not weapon_id in quiet.mounts:g.notify("这把枪没有降噪附件",1.)
			elif mode:g.notify("请先等手中动作结束",1.)
			else:quiet.detach(g)
		return true
	if e is InputEventKey and e.keycode==KEY_B and (equipped in [1,3] or weapon_id in Book.MIXED):
		if e.pressed and not e.echo and not mode:
			var a=supply.state(g,ammo,equipped)
			a.choice=SUPPLY.next_kind(a.choice)
			g.notify("下次装填  "+SUPPLY.TITLES[a.choice]+"   /   R 装填",1.25)
		return true
	if e is InputEventKey and e.keycode==KEY_R:
		if not e.pressed:
			var tapped=r_time>=0.
			r_time=-1.
			if tapped and not mode:reload(false)
		elif not e.echo and not mode:r_time=0.
		return true
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed and mode=="draw":stop()
			clearance.held=e.pressed and (not mode or mode=="fire")
			if clearance.held:clearance.probe(g,equipped,-g.cam.global_basis.z,0.)
			ads=clearance.held and clearance.ready()
			g.focus=ads
			if not mode:clip("sights" if ads else "idle")
		elif e.pressed:
			if mode=="draw":stop()
			trigger_held=(weapon_id=="sling1" or Book.automatic(weapon_id)) and mode in ["","fire"]
			fire()
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F and g.focused()=="" and g.life.nearby()<0 and not g.wild.near_camp():
			if not mode or mode=="draw":
				inspect_weapon()
			return true
		if e.keycode in [KEY_ESCAPE,KEY_TAB,KEY_M,KEY_Z,KEY_G,KEY_F,KEY_SPACE,KEY_O,KEY_F9,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			var cancel_only=e.keycode==KEY_ESCAPE and mode in ["reload","unload","inspect","bash"]
			stop()
			return cancel_only
	return false
func inspect_weapon():
	stop();mode="inspect";duration=1.4;remaining=duration;clip("idle")
func in_use(id):
	return supply.seated(ammo,id)!=null or id in ammo[2].packs
func replenish(id):
	# The loot system owns location and visibility. New boxes get their
	# default count as soon as that system moves them back into the world.
	if g.slots.get(id)!="used" or supply.seated(ammo,id):return false
	if supply.type_of(g,id) not in ["ammo9","buck12","slug12","bird12"]:return false
	ammo[2].packs.erase(id)
	return true
func stock(id):
	return supply.stock(g,ammo,id)
func reload(remove):
	if equipped<0 or mode or g.lock!="":return
	var shell=supply.state(g,ammo,equipped)
	var reason=supply.check(g,ammo,equipped,remove)
	if reason:g.notify(reason);return
	trigger_held=false
	clearance.held=false
	ads=false;g.focus=false;mode="unload" if remove else "reload"
	clip("empty" if not shell.rounds else "reload")
	duration=(1.67 if not equipped else 1.82) if remove else (2.92 if not equipped and not shell.rounds else 2.56 if not equipped else 2.85)
	if equipped==2:duration=1.2 if remove else 1.9
	line.step=0
	if equipped in [1,3]:
		kept=shell.rounds if not remove and shell.kind==shell.choice else 0
		incoming=0 if remove else mini((1 if equipped==1 else 2)-kept,supply.shells(g,ammo,equipped))
	if weapon_id in Book.GUNS:duration=Book.duration(weapon_id)*(.68 if remove else 1.)
	if weapon_id in Line.RIG:duration=Line.LOAD[weapon_id]*(.67 if remove else 1.)
	remaining=duration
func progress():
	return clampf(1.-remaining/duration,0.,1.) if duration>0. else 1.
func bolt_phase(t):
	if mode!="fire":return 0.
	if weapon_id=="barrett":return smoothstep(.0,.1,t)-smoothstep(.11,.24,t)
	return smoothstep(.33,.48,t)-smoothstep(.54,.71,t)
func bolt_lift(t):
	if (weapon_id!="awm" and not Book.bolt(weapon_id)) or mode!="fire":return 0.
	return smoothstep(.18,.32,t)-smoothstep(.72,.873,t)
func load_phase():
	var t=progress()
	if mode!="unload":return t
	# Empty hand comes back to the support grip and the action closes.
	# Only accelerate the portion that would fetch a replacement.
	if t<.51:return t*.32/.51
	if t<.70:return .32+(t-.51)*.315/.19
	return .635+(t-.70)*.365/.30
func shell_action(index:int):
	var a=supply.state(g,ammo,equipped)
	if mode not in ["reload","unload"]:
		return Shell.SEATED if index<a.rounds else Shell.ABSENT
	if index<kept:return Shell.SEATED
	var u=load_phase()
	if u<.30 and (index<a.rounds or spent.get(weapon_id,0)&(1<<index)):return Shell.OUT
	if u>=.345 and index<kept+incoming:return Shell.IN
	return Shell.ABSENT

# Draw, last shot, tactical change and reload from slide lock have
# different start and finish poses. A cancelled reload leaves the old
# chamber and magazine untouched, so this can be derived from the ammo.
func slide_phase(u):
	if equipped!=2:return 0.
	var a=supply.state(g,ammo,2)
	var cycle=.0
	if mode=="fire":
		var t=progress()
		cycle=smoothstep(0.,.068,t)-smoothstep(.097,.351,t)
	if a.rounds:return cycle
	var had=a.has("mag") and a.mag!=""
	if mode=="fire" and had:return smoothstep(.0,.068,progress())
	if mode=="reload":
		return 1.-smoothstep(.67,.726,u) if had else smoothstep(.587,.685,u)-smoothstep(.687,.765,u)
	if mode=="unload":return 1.-smoothstep(.625,.75,u) if had else .0
	return 1. if had else .0

func part_visible():
	if equipped in [1,3]:return shell_action(0)!=Shell.ABSENT
	var a=supply.state(g,ammo,equipped)
	var had=a.mag!="" if a.has("mag") else a.loaded if not equipped else a.rounds>0
	if mode not in ["reload","unload"]:return had
	var t=load_phase()
	if t<.33:return had
	return mode=="reload" and t>=.354
func sync_shells():
	for id in ["sling2","double12","sling2_hut","double12_angling"]:
		var i=1 if id.begins_with("sling2") else 3
		var n=supply.unit(ammo,i,id).rounds
		var mount=g.kit.BACK_ITEMS.find(id)
		var targets=[g.drops.get(id)]
		if mount>=0 and mount<g.kit.back.size():targets.append(g.kit.back[mount])
		for target in targets:
			if not is_instance_valid(target):continue
			for part in target.find_children("*Shells*","MeshInstance3D",true,false):
				part.visible=n>(1 if part.name=="##Shells_1" else 0)

func break_action():
	return custom() or equipped in [1,2,3] or mode=="bash"
func commit_reload():
	if not supply.commit(g,ammo,equipped,mode=="unload"):return
	spent.erase(weapon_id)
	if equipped in [1,3]:sync_shells()
	if custom():
		line.sync_magazines(g)
		rack.sync(g)
		g.body_shadow.invalidate()
		return
	sound.stream=reports[2];sound.volume_db=-11.;sound.pitch_scale=1.;sound.play()
func load_wav(name):
	return AudioStreamWAV.load_from_file("res://art/"+name+".wav")
func fire():
	if equipped<0 or mode or g.lock!="" or g.street.free_look or g.play.atlas or g.frozen or g.inspection or g.portrait:return
	var state=supply.state(g,ammo,equipped)
	if state.rounds<=0:
		trigger_held=false;g.notify("已空仓   /   R 装填",1.1);return
	# Input can arrive between physics ticks. Check both the current barrel
	# and the converged trajectory before committing ammo, recoil or sound.
	prepare_view(0.)
	var ray=-g.cam.global_basis.z
	var from=g.street.leaning_eye()
	var aim=g.cam.position+ray*(255. if scope() else 190.)
	var impact=g.cast(g.cam.position,aim)
	if impact:aim=impact.position
	var actor_hit=g.encounter.trace(g.cam.position,aim)
	if actor_hit:aim=actor_hit.point
	var item_hit=g.encounter.fragile.first(g,g.cam.position,aim)
	if item_hit:aim=item_hit.point
	var guard_hit=g.outfitter.first(g,g.cam.position,aim)
	if guard_hit:aim=guard_hit.point
	var forward=from.direction_to(aim)
	if not clearance.blocked and not g.first and not ads and forward.dot(ray)>0.:
		clearance.probe(g,equipped,forward,0.)
	if clearance.blocked or forward.dot(ray)<=0.:
		g.notify("枪口受阻   /   后退或转身",.85)
		return
	if not clearance.ready() and not ads:
		g.notify("正在抬枪",.32)
		return
	r_time=-1.
	state.rounds-=1
	var shotgun=equipped in [1,3]
	if shotgun:
		spent[weapon_id]=spent.get(weapon_id,0)|(1<<state.rounds)
		sync_shells()
	var catalog=weapon_id in Book.GUNS
	var bow=catalog and Book.action(weapon_id)=="bow"
	shotgun=shotgun or weapon_id in Book.MIXED
	var kind=weapon_id if weapon_id in Line.RIG else state.kind if shotgun else "pistol" if equipped==2 else "rifle"
	if equipped==1:state.builtin=false
	var accessory=quiet.fired(g,weapon_id)
	var factor=quiet.PARTS[accessory][3] if accessory else 1.
	var noise=Book.noise(weapon_id) if catalog else Line.NOISE.get(weapon_id,g.encounter.noise.SHOT[equipped])
	g.encounter.alert(noise*factor)
	clip("aimfire" if ads and shotgun else "fire")
	mode="fire"
	duration=Book.fire_rate(weapon_id) if catalog else Line.RATE.get(weapon_id,RECOVERY[equipped])
	remaining=duration
	if catalog and weapon_id in Book.QUIET:
		accessory="quiet_patrol" if equipped==2 else "quiet_armory"
	line.step=0
	var brace=BRACE[g.play.stance]
	var spread=(.00038 if ads and scope() else .0012 if ads else .008)*sqrt(brace)
	if g.run:spread+=.029
	var loadout=Book.params(weapon_id) if catalog and not shotgun else SUPPLY.SHOTS[kind]
	var profile=response.make(weapon_id,kind,loadout,not accessory.is_empty())
	acoustics.fire(self,profile,accessory)
	spread*=profile.scatter
	for n in loadout.count:
		var variance=spread+(loadout.cone if n>0 else 0.)
		var v=(forward+g.cam.global_basis.x*randf_range(-variance,variance)+g.cam.global_basis.y*randf_range(-variance,variance)).normalized()
		live.append(response.packet(profile,from,v*loadout.speed,loadout.power))
	if bow:rack.sync(g)
	burst.light(self,profile)
	if catalog:
		var load_kick=Book.recoil(weapon_id)*profile.kick*brace
		response.impulse(self,profile,load_kick*2.09,load_kick)
	else:
		response.impulse(self,profile,Line.PUNCH.get(weapon_id,.085 if shotgun else .048)*brace,Line.ANGLE.get(weapon_id,RECOIL[equipped])*brace)
func flight(dt):
	preload("res://shot_path.gd").volley(self,dt)
func tick(dt):
	bash.tick(dt)
	sync()
	if live:flight(dt)
	burst.advance(self,dt)
	impacts.spray.tick(dt)
	feedback_time-=dt
	response.advance(self,dt)
	if equipped<0:return
	if g.lock!="" or g.portrait or g.play.atlas or g.frozen or g.inspection:
		if mode or ads or trigger_held:stop()
		return
	# Release can be intercepted by a menu or outside the window.
	if trigger_held and (not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or g.street.free_look):trigger_held=false
	if r_time>=0.:
		r_time+=dt
		if r_time>=.56:r_time=-1.;reload(true)
	var p=null if custom() else players[equipped]
	if mode:
		remaining-=dt
		if mode=="bash":bash.strike(self)
		line.animate(self)
		if p and mode in ["reload","unload"]:
			p.seek(load_phase()*p.current_animation_length,true)
		elif p and mode not in ["inspect","bash"]:
			p.advance(dt*p.current_animation_length/duration if mode=="draw" else dt)
		if remaining<=0.:
			if mode in ["reload","unload"]:commit_reload()
			mode="";clip("sights" if ads and equipped else "idle")
	if trigger_held and not mode:
		var overshoot=clampf(-remaining,0.,RECOVERY[0]*.5)
		fire()
		if mode=="fire":remaining-=overshoot
		else:trigger_held=false
func view():
	if not panel:return
	var shown=equipped>=0 and g.lock=="" and not g.portrait and not g.placing.pending()
	var fps=shown and (g.first or ads)
	for i in views.size():
		if views[i]!=g.hand_view:views[i].visible=fps and i==equipped and not custom() and mode!="bash"
	var through=fps and ads and scope()
	if through:line.optic.show_glass(weapon_id,kick)
	else:line.optic.hide()
	panel.visible=shown;mark.visible=shown
	attachment.visible=shown and weapon_id in quiet.mounts
	if attachment.visible:
		var id=quiet.mounts[weapon_id]
		attachment.text="%s  %d/%d    U 卸下"%[quiet.PARTS[id][0],quiet.left[id],quiet.PARTS[id][2]]
		attachment.modulate=Color("ed9388") if quiet.left[id]<=2 else Color.WHITE
	if not shown:return
	var a=supply.state(g,ammo,equipped)
	var extra=supply.hud(g,ammo,equipped)
	var prefix={"bash":"近身反击","reload":"装填中","unload":"卸弹中","inspect":"检查中"}.get(mode,g.WORLD[weapon_id][0] if weapon_id in Book.GUNS else Line.TITLES.get(weapon_id,NAMES[equipped]))
	if weapon_id=="sling1":extra="备匣  "+extra
	panel.read(prefix,a.rounds,extra)
	mark.text=feedback if feedback_time>0 else "" if ads or mode in ["reload","unload"] else "·"
	if clearance.blocked:mark.text="枪口受阻"
	var t=progress()
	var loading=mode in ["reload","unload"]
	var u=load_phase() if loading else t
	var phase=smoothstep(.025,.24,u)-smoothstep(.69,1.,u) if loading else 0.
	var inspect=smoothstep(0.,.30,t)-smoothstep(.74,1.,t) if mode=="inspect" else 0.
	if fps:
		g.hand_view.hide();g.actor.hide()
		if through:return
		if break_action():
			g.hand_view.show()
			if is_instance_valid(g.pov_prop):g.pov_prop.show()
			var arms=g.hand_view.get_child(0)
			arms.position=Vector3(0,-1.54,-.30) if equipped==2 else Vector3(0,-1.517,-.164)
			if not g.first:
				var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
				if ap.assigned_animation!="present":
					ap.play("present",0.);ap.seek(.45,true);ap.pause()
			return
		var ob=views[equipped]
		# Inspect about the receiver. Present the side first, then roll the
		# top toward the eye before settling back on the fore-end.
		var turn=(smoothstep(.03,.32,t)*.43-smoothstep(.36,.70,t)*.77+smoothstep(.73,1.,t)*.34) if mode=="inspect" else 0.
		var spin=Basis(Vector3.UP,.93*inspect+.48*phase)*Basis(Vector3.RIGHT,-.07*inspect-.13*phase)*Basis(Vector3.FORWARD,turn+.11*phase)
		ob.basis=Basis(Vector3.RIGHT,kick)*Basis(Vector3.UP,PI)
		ob.position=Vector3(.024,-.135,-.2).lerp(Vector3(-.057,.007,-.17),sight_weight)-ob.basis*Vector3(0,1.539,0)
		var pivot=Vector3(.084,-.255,-.40)
		var move=Vector3(-.091,.151,-.248)*inspect+Vector3(-.106,.16,-.203)*phase
		ob.position=pivot+move+spin*(ob.position-pivot)
		ob.basis=spin*ob.basis
		if not ads and not mode:g.gait.carry_view(ob)
		if not ads:clearance.lower(ob)
		if g.toss.bearing():
			var shift=g.toss.gesture()
			ob.position+=Vector3(-shift.x,shift.y,-shift.z)*.57
		if g.left_hand:g.MirrorPose.imported(ob)
		if parts[equipped]:parts[equipped].visible=part_visible()
func valid(data):
	return supply.valid(g,data)
func restore(d):
	bash.clear()
	reset();live.clear();impacts.clear();spent.clear()
	acoustics.silence();sound.stop();line.action.stop()
	ammo=supply.restore(d)
	quiet.restore(d)
func photos():
	g.pawn.position=g.START;g.first=true;g.pitch=-.045;g.camera_tick(1.)
	for i in 2:
		g.slots[GUNS[i]]="back"+str(i+1)
		g.kit.select(GUNS[i])
		tick(1.)
		for pose in ["hip","aim","inspect","loading","l2","l3","l4","l5","l6","third","side","exchange"]:
			if pose=="aim":ads=true;g.focus=true;clip("sights" if i else "idle")
			if pose=="exchange":ammo[i].rounds=0;reload(false);tick(duration*.45)
			if pose=="inspect":inspect_weapon();tick(.51)
			if pose=="loading":
				stop()
				ammo[i].rounds=0;reload(false);tick(duration*.15)
			if pose.begins_with("l") and pose!="loading":tick(duration*.129)
			if pose=="third":g.first=false;stop();g.pitch=-.16
			g.camera_tick(.84);g.ui.status()
			if pose in ["side","exchange"]:g.cam.look_at_from_position(g.pawn.position+Vector3(1.38,1.5,-1.07),g.pawn.position+Vector3(0,1.2,-.22))
			for t in 5:await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/gun"+str(i)+pose+".jpg"),.93)
			print("GUN ",pose) # Save one file for each view.
		g.first=true;g.pitch=-.045
	g.slots.axe="p0";g.kit.select("axe")
	for pose in ["ready","guard","side","strike","check"]:
		g.first=pose!="side";g.play.guarding=pose in ["guard","side"]
		if pose=="strike":g.sequence("swing");g.timeline(.32)
		if pose=="check":g.cancel();g.preview("axe");g.timeline(.41)
		g.camera_tick(.84)
		if pose=="side":g.cam.look_at_from_position(g.pawn.position+Vector3(1.38,1.5,-1.07),g.pawn.position+Vector3(0,1.2,-.22))
		for t in 5:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/axe"+pose+".jpg"),.93)
	g.zone.stop_sounds();get_tree().quit()
