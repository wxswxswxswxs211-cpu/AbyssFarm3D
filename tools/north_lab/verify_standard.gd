extends SceneTree
const Checks=preload("res://checks.gd")
const CASE="user://legacy_body.json"
var t=Checks.new()
var g
func _initialize():call_deferred("run")

func standard(data):
	return data.get("height")==179 and data.get("weight")==2 and data.get("chest")==2
func pose(node):
	for key in ["Chest","Build","Frame"]:
		var k=node.find_blend_shape_by_name(key)
		if k<0 or node.get_blend_shape_value(k)!=0.:return false
	return true
func check_shape(stage):
	t.check(standard(g.identity.style) and g.identity.factor()==1.,stage+" common profile")
	t.check(g.actor.scale==Vector3.ONE and pose(g.skin),stage+" neutral actor")
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	t.check(pose(hands),stage+" neutral hands")

func run():
	if not OS.get_cmdline_user_args().has("--lite"):
		quit(2)
		return
	for file in [CASE,"user://tishina_auto.json","user://tishina_auto.json.previous","user://street_01.json"]:
		if FileAccess.file_exists(file):
			quit(2)
			return
	if OS.get_environment("NORTH_QA_PROOF").is_empty():
		quit(2)
		return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(9)
	g.set_physics_process(false)
	var who=g.identity
	var first=who.style.duplicate()
	t.check(who.locked and who.fitted and g.ui.hud.visible and g.portrait_stage==null,"no editor on entry")
	t.check(first.life==0 and g.female==(first.id==1) and who.display_name(first.id)!="","random survivor is playable")
	t.check(FileAccess.file_exists(g.auto_path()) and who.normalized(JSON.parse_string(FileAccess.get_file_as_string(g.auto_path())).survivor)==first,"instant first save")
	check_shape("fresh")
	for k in [KEY_ENTER,KEY_J,KEY_H,KEY_H,KEY_T,KEY_6,KEY_7,KEY_8]:
		t.press_key(k)
	t.check(g.portrait_stage==null and first==who.style,"no appearance shortcuts in regular play")
	var historic=first.duplicate()
	for key in who.TONES:historic.erase(key)
	var restored=who.normalized(historic)
	var neutral=first.duplicate()
	neutral.iris=0;neutral.pigment=0
	t.check(restored==neutral,"preserve old hair and iris art direction with no reroll")
	for key in who.TONES:
		var partial=historic.duplicate()
		partial[key]=1
		t.check(who.normalized(partial).is_empty(),"reject partial tone pair "+key)
		for bad in [-1,who.LIMITS[key]+1,.25,"2",null]:
			var tmp=first.duplicate()
			tmp[key]=bad
			t.check(who.normalized(tmp).is_empty(),"reject invalid "+key+" "+str(bad))
	var variants={}
	var seen={}
	var mixes=[0,0,0,0]
	var valid=true
	var seed_before=who.casting.state
	who.casting.seed=41209
	for i in 512:
		var d=who.roll()
		variants[JSON.stringify(d)]=true
		mixes[d.id*2+d.origin]+=1
		valid=valid and d.pigment>0 and d.iris>0 and standard(d) and who.normalized(d)==d and (d.id==0 or d.beard==0)
		for key in who.LIMITS:
			if key not in seen:seen[key]={}
			seen[key][d[key]]=true
	who.casting.state=seed_before
	t.check(valid and variants.size()>505 and mixes.min()>80 and mixes.max()<180,"512 independent profiles across four face families "+str(mixes))
	for key in who.LIMITS:
		var total=1 if key in who.BUILD or key=="life" else who.LIMITS[key]+1
		if key in who.TONES:total-=1
		t.check(seen[key].size()==total,"coverage "+key+" "+str(seen[key].size()))
	t.check(who.locked and first==who.style and g.portrait_stage==null,"sampling does not alter the player or allocate a portrait camera")
	g.play.posture(0,true)
	var capsule=g.pawn.get_child(0).shape.height
	var eye=g.eye()
	t.check(capsule>1.775 and capsule<1.806,"common standing capsule "+str(capsule))
	t.check(g.store_game(CASE),"make current save")
	var data=JSON.parse_string(FileAccess.get_file_as_string(CASE))
	for v in [0,4]:
		var row=data.duplicate(true)
		row.survivor.merge({"height":155 if v==0 else 194,"weight":v,"chest":v},true)
		var file=FileAccess.open(CASE,FileAccess.WRITE)
		file.store_string(JSON.stringify(row))
		file.close()
		g.hp=36
		g.restore(CASE)
		t.check(g.hp==data.hp and who.locked and who.style.origin==data.survivor.origin,"loaded authentic legacy size "+str(v))
		check_shape("restored "+str(v))
		t.check(g.pawn.get_child(0).shape.height==capsule and absf((g.eye()-eye).y)<.01,"legacy saves keep camera and collision dimensions")
		t.check(g.store_game(CASE) and standard(JSON.parse_string(FileAccess.get_file_as_string(CASE)).survivor),"resave canonical dimensions")
	# A manual-only save, interrupted primary and rejected foreign life are separate cases.
	var auto=g.auto_path()
	var last=auto+".previous"
	var disk=DirAccess.open("user://")
	var manual=g.path_save()
	var saved=FileAccess.get_file_as_bytes(CASE)
	t.check(disk.copy(CASE,manual)==OK and disk.rename(last,last+".qa")==OK and disk.rename(auto,auto+".qa")==OK,"isolated manual save only")
	who.locked=false
	who.fitted=false
	g.hp=21
	var before=who.casting.state
	g.start_life()
	t.check(who.locked and who.fitted and who.style==first and g.hp==data.hp and who.casting.state==before and g.portrait_stage==null,"manual-only continuation does not reroll")
	t.check(FileAccess.get_file_as_bytes(manual)==saved and not FileAccess.file_exists(auto),"manual continuation preserves bytes")
	t.check(disk.rename(last+".qa",last)==OK and disk.rename(auto+".qa",auto)==OK,"restore isolated fixture")
	var foreign=data.duplicate(true)
	foreign.survivor.origin=1-first.origin
	t.check(not who.checked(foreign) and who.style==first,"cannot change face family by replacing save")
	var previous=who.casting.state
	var expected=who.roll()
	expected.life=1
	who.casting.state=previous
	g.hp=0
	who.tick(.2)
	check_shape("respawn")
	t.check(who.style.life==1 and who.locked and g.portrait_stage==null,"next survivor from same template")
	t.check(who.style==expected and g.female==(expected.id==1) and g.looks.profile().age==0. and g.looks.profile().trim==0.,"death rerolls exactly once")
	t.check(who.normalized(JSON.parse_string(FileAccess.get_file_as_string(g.auto_path())).survivor)==expected,"replacement life saved")
	t.check(not g.restore(CASE) and who.style==expected,"old life cannot replace new survivor")
	# Load from the preceding save format as on a fresh launch. The actual
	# string on disk must not be rewritten until the next intentional save.
	var old=data.duplicate(true)
	for field in who.TONES:old.survivor.erase(field)
	var bytes=JSON.stringify(old)
	var file_=FileAccess.open(CASE,FileAccess.WRITE)
	file_.store_string(bytes)
	file_.close()
	who.locked=false
	who.fitted=false
	var stream=who.casting.state
	g.restore(CASE)
	t.check(who.style==neutral and FileAccess.get_file_as_string(CASE)==bytes and stream==who.casting.state,"read old life without changing its bytes or consuming a draw")
	t.check(g.looks.face_mat.get_shader_parameter("iris_tone")==Color.BLACK and g.looks.face_mat.get_shader_parameter("sideburn")==Color(g.looks.HairStyles.SHADES[first.hair]),"legacy eyes and hair")
	# A single deterministic life isolates the long style, cap and trim path.
	var colors=who.choose(0,1)
	colors.merge({"hair":8,"pigment":7,"iris":5,"beard":3},true)
	who.fitted=true
	who.locked=true
	who.use_style(colors)
	g.actor_change()
	var shade=Color(g.looks.HairStyles.PIGMENTS[colors.pigment])
	var iris=Color(g.looks.IRIS[colors.iris])
	g.slots.cap="head"
	g.refresh()
	t.check(g.looks.hem.visible and not g.looks.hair.visible,"long braids sit under cap")
	for pass_id in 2:
		t.check(g.looks.hem.get_active_material(pass_id).get_shader_parameter("fibre")==shade,"tucked colour "+str(pass_id))
	g.slots.cap="world"
	g.slots.knife="p3"
	g.active="knife"
	g.refresh()
	t.check(g.looks.groom("crop") and who.style.hair==1,"trim to first short cut")
	for part in [g.looks.under,g.looks.hair.get_child(1)]:
		for pass_id in 2:
			t.check(part.get_active_material(pass_id).get_shader_parameter("fibre")==shade,"no recolour "+str(part.name)+"/"+str(pass_id))
	t.check(g.looks.face_mat.get_shader_parameter("sideburn")==shade and g.looks.face_mat.get_shader_parameter("iris_tone")==iris,"temples and eyes after cut")
	t.check(g.looks.beard.visible and g.looks.beard.material_override.get_shader_parameter("pigment")==shade,"beard colour after crop")
	t.check(g.looks.groom("shave") and not g.looks.beard.visible,"removes visible beard")
	g.looks.grow(14500.)
	t.check(g.looks.beard.visible and g.looks.beard.mesh==null and g.looks.beard.material_override.get_shader_parameter("pigment")==shade,"first stubble below silhouette")
	g.looks.grow(175000.)
	t.check(g.looks.beard.mesh!=null and g.looks.beard.material_override.get_shader_parameter("pigment")==shade,"longer growth retains pigment")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
