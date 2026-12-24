extends Node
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
var g
var ammo=DEFAULT.duplicate(true)
var views=[]
var clips=[]
var players=[]
var equipped=-1
var ads=false
var r_time=-1.
var remaining=0.
var duration=0.
var mode=""
var pulse=0.
var kick=0.
var flash:OmniLight3D
var sound=AudioStreamPlayer.new()
var live=[]
var feedback=""
var feedback_time=0.
var panel:Label
var mark:Label
var body:Node3D
var trace_id=0
var arms_palette=preload("res://view_skin.gd").new()
var impacts=preload("res://impacts.gd").new()
var clearance=preload("res://muzzle_clearance.gd").new()
var parts=[]
var rigs=[]
var breech={}
var closed={}
func setup(game):
	g=game
	add_child(sound)
	flash=OmniLight3D.new();g.cam.add_child(flash);flash.omni_range=3.45;flash.light_color=Color("ffb354");flash.position=Vector3(.15,.02,-.91);flash.hide()
	var forms=FORMS.new()
	forms.build(g.zone)
	reports=[load_wav("m4_report"),load_wav("romero_report"),load_wav("catch")]
	sound.max_polyphony=5
	for i in GUNS.size():
		if i==2:
			# The compact sidearm is driven by the avatar's own two-hand rig.
			views.append(g.hand_view);players.append(null);clips.append({})
			rigs.append(null);parts.append(null)
			continue
		var ob=g.zone.make_asset(SRC[i])
		g.cam.add_child(ob);ob.hide()
		var ap=ob.find_children("*","AnimationPlayer",true,false)[0]
		ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var names={}
		var keys=({"idle":"|Idle|","fire":"|Fire|","reload":"|Reload|","empty":"|Reload_Empty|","draw":"|Draw|"} if i==0 else {"idle":"2hrAim","fire":"2hrAttackLeft","reload":"2hrReloadJ","empty":"2hrReloadJ","draw":"2hrEquip","sights":"2hrAimIS","aimfire":"2hrAttackLeftIS"})
		for name in ap.get_animation_list():
			for k in keys:
				var pattern=keys[k]
				if (not i and name.begins_with("Armature") and pattern in name) or (i and name.ends_with(pattern)):names[k]=name
		views.append(ob);players.append(ap);clips.append(names)
		ap.play(names.idle);ap.advance(.006)
		rigs.append(ob.find_children("*","Skeleton3D",true,false)[0])
		if i:
			breech[i]=ob.find_child("Receiver",true,false)
			closed[i]=(ob.global_basis.inverse()*breech[i].global_basis).orthonormalized()
		if i==1:
			fit_view_sleeves(ob)
			arms_palette.setup(g)
		if i==3:
			var source=views[1].find_child("FPS_Arms",true,false)
			var arms=ob.find_child("FPS_Arms",true,false)
			arms.mesh=source.mesh;arms.material_override=source.material_override
			arms.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			forms.twin_barrels(ob)
		static_gun(i,ob)
		if i<2:
			g.WORLD[GUNS[i]][0]=NAMES[i]
			g.WORLD[GUNS[i]][3]=.88 if i==0 else .6
		parts.append(ob.find_child("Mag1" if not i else "##Shells_0",true,false))
	impacts.setup(g)
func fit_view_sleeves(ob):
	# The source arms end at the shoulder. Continue the upper sleeve past the
	# eye even when the gun is turned sideways. Preserve all finger weights.
	var arms
	for mesh in ob.find_children("*","MeshInstance3D",true,false):
		if mesh.skin:arms=mesh;break
	if not arms:return
	var rig=arms.get_node(arms.skeleton)
	var arrays=arms.mesh.surface_get_arrays(0)
	var bones=arrays[Mesh.ARRAY_BONES]
	var weights=arrays[Mesh.ARRAY_WEIGHTS]
	var colors=PackedColorArray()
	var shoulder=[]
	for i in arms.skin.get_bind_count():
		var label=String(arms.skin.get_bind_name(i))
		if label=="" and arms.skin.get_bind_bone(i)>=0:label=rig.get_bone_name(arms.skin.get_bind_bone(i))
		if label.ends_with("UpperArm"):shoulder.append(i)
	if shoulder.size()!=2 or bones.size()!=arrays[Mesh.ARRAY_VERTEX].size()*4:return
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var influence=0.
		for j in 4:
			if bones[i*4+j] in shoulder:influence+=weights[i*4+j]
		colors.append(Color(influence,0.,0.,1.))
	arrays[Mesh.ARRAY_COLOR]=colors
	var old=arms.mesh.surface_get_material(0)
	var copy=ArrayMesh.new()
	copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	arms.mesh=copy
	arms.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth=ShaderMaterial.new()
	cloth.shader=Shader.new()
	cloth.shader.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform sampler2D tex : source_color, filter_nearest_mipmap;
	void vertex() {
		vec3 extend = vec3(0., -.34, .52) * smoothstep(.14, 1., COLOR.r);
		VERTEX += (inverse(MODELVIEW_MATRIX) * vec4(extend, 0.)).xyz;
	}
	void fragment() {
		ALBEDO = texture(tex, UV).rgb;
		ROUGHNESS = .97;
	}"""
	cloth.set_shader_parameter("tex",old.albedo_texture)
	arms.material_override=cloth
func ui_setup():
	panel=g.ui.txt(g.ui.hud,"",998,669,328,55,24,"ebddbd")
	panel.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	g.ui.outline(panel)
	mark=g.ui.txt(g.ui.hud,"",624,370,118,28,12,"ffe2ad",true);g.ui.outline(mark)
func static_gun(i,ob):
	# Reuse the actual animated prop without first-person sleeves for loot and shoulder sockets.
	var node=Node3D.new()
	for item in ob.find_children("*","MeshInstance3D",true,false):
		if item.skin or item.name=="Mag2" or item.name.begins_with("Bullet"):continue
		var n=MeshInstance3D.new();n.mesh=item.mesh;n.name=item.name
		node.add_child(n);n.owner=node
		var rot=Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,PI*.5) if i else Basis(Vector3.RIGHT,-PI*.5)
		n.transform=Transform3D(rot,Vector3.ZERO)*ob.global_transform.affine_inverse()*item.global_transform
	var b=g.zone.bounds(node)
	for m in node.get_children():m.position-=b.get_center()
	var scene=PackedScene.new()
	scene.pack(node);node.free()
	g.zone.cache[GUNS[i]]=scene
func _exit_tree():
	sound.stop();sound.stream=null
func sync():
	var index=GUNS.find(g.active)
	if equipped==index:return
	reset()
	equipped=index
	if equipped>=0:
		clip("draw")
		mode="draw";duration=.65;remaining=duration
func reset():
	clearance.reset()
	for ob in views:
		if ob!=g.hand_view:ob.hide()
	trigger_held=false
	equipped=-1;ads=false;r_time=-1.;remaining=0.;duration=0.;mode="";kick=0.;pulse=0.
	g.focus=false;flash.hide()
	if panel:panel.text="";mark.text=""
func clip(k):
	if equipped<0 or equipped==2:return
	var p=players[equipped]
	var name=clips[equipped].get(k,clips[equipped].idle)
	# Idle omits static channels. Without a reset Main_j retains the
	# state of a cancelled draw, and Mag1_j can stay below the player.
	p.stop()
	rigs[equipped].reset_bone_poses()
	p.play(name,0.);p.seek(.006,true);p.advance(.001)
func stop():
	trigger_held=false
	clearance.held=false
	ads=false;g.focus=false;mode="";remaining=0.;r_time=-1.
	if equipped>=0:clip("idle")

func prepare_view(dt):
	if equipped<0 or g.lock!="" or g.portrait:
		clearance.reset()
		return
	clearance.probe(g,equipped,-g.cam.global_basis.z,dt)
	if clearance.blocked and ads:
		ads=false;g.focus=false
		if not mode:clip("idle")
	elif clearance.held and not ads and not mode and clearance.ready():
		ads=true;g.focus=true
		clip("sights" if equipped else "idle")

func input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:trigger_held=false
	if equipped<0 or g.lock!="" or g.play.atlas or g.frozen or g.inspection or g.portrait:return false
	if e is InputEventKey and e.keycode==KEY_B and equipped in [1,3]:
		if e.pressed and not e.echo and not mode:
			var a=ammo[equipped]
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
			trigger_held=equipped==0 and mode in ["","fire"]
			fire()
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F and g.focused()=="" and g.life.nearby()<0 and not g.wild.near_camp():
			if not mode or mode=="draw":
				inspect_weapon()
			return true
		if e.keycode in [KEY_ESCAPE,KEY_TAB,KEY_M,KEY_Z,KEY_G,KEY_F,KEY_SPACE,KEY_O,KEY_F9,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			var cancel_only=e.keycode==KEY_ESCAPE and mode in ["reload","unload","inspect"]
			stop()
			return cancel_only
	return false
func inspect_weapon():
	stop();mode="inspect";duration=1.4;remaining=duration;clip("idle")
func in_use(id):
	return id==ammo[2].mag or id in ammo[2].packs
func replenish(id):
	# The loot system owns location and visibility. New boxes get their
	# default count as soon as that system moves them back into the world.
	if g.slots.get(id)!="used" or id==ammo[2].mag:return false
	if supply.type_of(g,id) not in ["ammo9","buck12","slug12","bird12"]:return false
	ammo[2].packs.erase(id)
	return true
func stock(id):
	return supply.stock(g,ammo,id)
func reload(remove):
	if equipped<0 or mode or g.lock!="":return
	var shell=ammo[equipped]
	var reason=supply.check(g,ammo,equipped,remove)
	if reason:g.notify(reason);return
	trigger_held=false
	clearance.held=false
	ads=false;g.focus=false;mode="unload" if remove else "reload"
	clip("empty" if not shell.rounds else "reload")
	duration=(1.67 if not equipped else 1.82) if remove else (2.92 if not equipped and not shell.rounds else 2.56 if not equipped else 2.85)
	if equipped==2:duration=1.2 if remove else 1.9
	remaining=duration
func progress():
	return clampf(1.-remaining/duration,0.,1.) if duration>0. else 1.
func load_phase():
	var t=progress()
	if mode!="unload":return t
	# Empty hand comes back to the support grip and the action closes.
	# Only accelerate the portion that would fetch a replacement.
	if t<.51:return t*.32/.51
	if t<.70:return .32+(t-.51)*.315/.19
	return .635+(t-.70)*.365/.30
func part_visible():
	var a=ammo[equipped]
	var had=a.loaded if not equipped else a.mag!="" if equipped==2 else a.rounds>0
	if mode not in ["reload","unload"]:return had
	var t=load_phase()
	if t<(.33 if equipped in [0,2] else .30):return had or (equipped in [1,3] and mode=="reload")
	return mode=="reload" and t>=(.354 if equipped in [0,2] else .345)
func break_action():
	return equipped==2 or (equipped in [1,3] and mode in ["reload","unload"])
func commit_reload():
	if not supply.commit(g,ammo,equipped,mode=="unload"):return
	sound.stream=reports[2];sound.volume_db=-11.;sound.pitch_scale=1.;sound.play()
func load_wav(name):
	return AudioStreamWAV.load_from_file("res://art/"+name+".wav")
func fire():
	if equipped<0 or mode or g.lock!="" or g.street.free_look or g.play.atlas or g.frozen or g.inspection or g.portrait:return
	var state=ammo[equipped]
	if state.rounds<=0:
		trigger_held=false;g.notify("已空仓   /   R 装填",1.1);return
	# Input can arrive between physics ticks. Check both the current barrel
	# and the converged trajectory before committing ammo, recoil or sound.
	prepare_view(0.)
	var ray=-g.cam.global_basis.z
	var from=g.street.leaning_eye()
	var aim=g.cam.position+ray*190.
	var impact=g.cast(g.cam.position,aim)
	if impact:aim=impact.position
	var actor_hit=g.encounter.trace(g.cam.position,aim)
	if actor_hit:aim=actor_hit.point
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
	var kind=state.kind if shotgun else "pistol" if equipped==2 else "rifle"
	if equipped==1:state.builtin=false
	g.encounter.alert()
	clip("aimfire" if ads and shotgun else "fire")
	mode="fire";duration=RECOVERY[equipped];remaining=duration
	var report=reports[1 if shotgun else 0]
	if sound.stream!=report:sound.stream=report
	sound.volume_db=-14. if equipped==2 else -11.
	sound.pitch_scale=randf_range(.96,1.04)*[1.,1.,1.23,.91][equipped];sound.play()
	var brace=BRACE[g.play.stance]
	var spread=(.0012 if ads else .008)*sqrt(brace)
	if g.run:spread+=.029
	var loadout=SUPPLY.SHOTS[kind]
	for n in loadout.count:
		var variance=spread+(loadout.cone if n>0 else 0.)
		var v=(forward+g.cam.global_basis.x*randf_range(-variance,variance)+g.cam.global_basis.y*randf_range(-variance,variance)).normalized()
		live.append({"p":from,"v":v*loadout.speed,"life":1.42,"power":loadout.power,"damage":loadout.damage})
	flash.show();flash.light_energy=2.3;pulse=.053
	kick=(.085 if shotgun else .048)*brace
	g.pitch=minf(g.pitch+RECOIL[equipped]*brace,1.025)
func flight(dt):
	for i in range(live.size()-1,-1,-1):
		var shot=live[i]
		var end=shot.p+shot.v*dt+Vector3.DOWN*4.9*dt*dt
		shot.v.y-=9.8*dt;shot.life-=dt
		var hit=g.cast(shot.p,end)
		if hit:end=hit.position
		var enemy=g.encounter.trace(shot.p,end)
		if enemy:end=enemy.point
		var used=false
		for j in g.life.hounds.size():
			if g.life.dead[j]:continue
			var prey=g.life.hounds[j]
			var center=prey[0].position+Vector3.UP*.25
			var closest=Geometry3D.get_closest_point_to_segment(center,shot.p,end)
			if closest.distance_to(center)>.283 or not g.cast(closest,center).is_empty():continue
			prey[2]-=shot.power;used=true;feedback="×";feedback_time=.18
			if prey[2]<=0:
				g.life.dead[j]=true;prey[0].hide();g.life.drop("meat"+str(j),prey[0].position+Vector3.UP*.036)
			break
		if enemy and not used:
			g.encounter.apply_hit(enemy.target,end,shot.v.normalized(),enemy.zone,shot.get("damage",15 if shot.power==1 else 39),true)
			used=true
		if hit and not used:impacts.stamp(hit,shot.power==1)
		if hit or shot.life<=0. or used:live.remove_at(i)
		else:shot.p=end
func tick(dt):
	sync()
	if live:flight(dt)
	pulse-=dt;flash.visible=pulse>0.;feedback_time-=dt
	kick=move_toward(kick,0.,dt*.35)
	if equipped<0:return
	if g.lock!="" or g.portrait or g.play.atlas or g.frozen or g.inspection:
		if mode or ads or trigger_held:stop()
		return
	# Release can be intercepted by a menu or outside the window.
	if trigger_held and (not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or g.street.free_look):trigger_held=false
	if r_time>=0.:
		r_time+=dt
		if r_time>=.56:r_time=-1.;reload(true)
	var p=players[equipped]
	if mode:
		remaining-=dt
		if p and mode in ["reload","unload"]:
			p.seek(load_phase()*p.current_animation_length,true)
		elif p and mode!="inspect":
			p.advance(dt*p.current_animation_length/duration if mode=="draw" else dt)
		if remaining<=0.:
			if mode in ["reload","unload"]:commit_reload()
			mode="";clip("sights" if ads and equipped else "idle")
	elif p and equipped:
		if not p.is_playing():clip("sights" if ads else "idle")
		p.advance(dt)
	if trigger_held and not mode:
		var overshoot=clampf(-remaining,0.,RECOVERY[0]*.5)
		fire()
		if mode=="fire":remaining-=overshoot
		else:trigger_held=false
func view():
	if not panel:return
	var shown=equipped>=0 and g.lock=="" and not g.portrait
	var fps=shown and (g.first or ads)
	for i in views.size():
		if i!=2:views[i].visible=fps and i==equipped
	panel.visible=shown;mark.visible=shown
	if not shown:return
	var a=ammo[equipped]
	var extra=supply.hud(g,ammo,equipped)
	var prefix={"reload":"装填中","unload":"卸弹中","inspect":"检查中"}.get(mode,NAMES[equipped])
	panel.text=prefix+"    "+str(a.rounds)+"  /  "+extra
	mark.text=feedback if feedback_time>0 else "" if ads or mode in ["reload","unload"] else "·"
	if clearance.blocked:mark.text="枪口受阻"
	var t=progress()
	var loading=mode in ["reload","unload"]
	var u=load_phase() if loading else t
	var phase=smoothstep(.025,.24,u)-smoothstep(.69,1.,u) if loading else 0.
	var inspect=smoothstep(0.,.30,t)-smoothstep(.74,1.,t) if mode=="inspect" else 0.
	if fps:
		g.hand_view.hide();g.actor.hide()
		if break_action():
			views[equipped].hide()
			g.hand_view.show()
			if is_instance_valid(g.pov_prop):g.pov_prop.show()
			var arms=g.hand_view.get_child(0)
			arms.position=Vector3(0,-1.54,-.30) if equipped==2 else Vector3(0,-1.517,-.164)
			if equipped==2 and not g.first:
				var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
				if ap.assigned_animation!="present":
					ap.play("present",0.);ap.seek(.45,true);ap.pause()
			return
		var ob=views[equipped]
		if equipped==3:
			ob.find_child("##Shells_1",true,false).visible=a.rounds>1
		# Inspect about the receiver. Present the side first, then roll the
		# top toward the eye before settling back on the fore-end.
		var turn=(smoothstep(.03,.32,t)*.43-smoothstep(.36,.70,t)*.77+smoothstep(.73,1.,t)*.34) if mode=="inspect" else 0.
		var spin=Basis(Vector3.UP,.93*inspect+.48*phase)*Basis(Vector3.RIGHT,-.07*inspect-.13*phase)*Basis(Vector3.FORWARD,turn+.11*phase)
		if not equipped:
			ob.basis=Basis(Vector3.RIGHT,kick)*Basis(Vector3.UP,PI)
			ob.position=(Vector3(-.057,.007,-.17) if ads else Vector3(.024,-.135,-.2))-ob.basis*Vector3(0,1.539,0)
		else:
			ob.basis=spin*Basis(Vector3.RIGHT,kick)
			ob.position=Vector3(.019,-.035,-.123)
			if ads:
				ob.basis=Basis(Vector3.RIGHT,.147)*ob.basis
				ob.position=Vector3(-.078,-.026,-.207)
		var pivot=Vector3(.095,-.131,-.321) if equipped else Vector3(.084,-.255,-.40)
		var move=Vector3(-.091,.151,-.248)*inspect+Vector3(-.106,.16,-.203)*phase
		ob.position=pivot+move+spin*(ob.position-pivot)
		ob.basis=spin*ob.basis
		if equipped and inspect>0.:
			var tr=ob.global_transform.affine_inverse()*breech[equipped].global_transform
			var steady=closed[equipped]*tr.basis.orthonormalized().inverse()
			var control=Basis(Vector3.UP,.78*inspect)*Basis(Vector3.RIGHT,.047*inspect)*Basis(Vector3.FORWARD,turn)
			var corrected=control*steady
			var center=Vector3(.041,-.056,-.514)
			var k=inspect
			ob.basis=Basis.IDENTITY.slerp(corrected,k)
			ob.position=Vector3(.019,-.035,-.123).lerp(center-ob.basis*(tr*breech[equipped].get_aabb().get_center()),k)
		if not ads and not mode:g.gait.carry_view(ob)
		if not ads:clearance.lower(ob)
		if parts[equipped]:parts[equipped].visible=part_visible()
func valid(data):
	return supply.valid(g,data)
func restore(d):
	reset();live.clear();impacts.clear()
	ammo=supply.restore(d)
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
