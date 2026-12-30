extends "res://verify_flexion.gd"
# --range, isolated profile. Exercise the real prop, the evaluated pads
# and the magazine counter together, including after a camera change.
const Route=preload("res://magazine_route.gd")
const Book=preload("res://arsenal_book.gd")
const SLICE=[.0,.124,.176,.224,.273,.306,.343,.383,.433,.488,.545,.551,.584,.632,.671,.689,.716,.764,.811,.85,.935,.994]
const EXTRA=["sling1","pistol","pistol_home","pistol_duty","pistol_works","pistol_angling","eagle","ns_gold","ns_mkii","ns_pb","ns_akdrum","ns_famas","ns_akm","ns_cr527","barrett","awm","ns_vaiga"]
var samples=0
var transfers=0
var presses=0
var clearance=INF
var elevation=INF
var reach_error=.0
var track_peak=.0
var drift=.0
var label=""
var in_hand={}
var latch={}

func members():
	var ids=["sling1","pistol","pistol_home","pistol_duty","pistol_works","pistol_angling","eagle","barrett","awm"]
	for id in Book.GUNS:
		if Book.mag(id):ids.append(id)
	return ids

func item(kind):
	for id in g.slots:
		if f.supply.type_of(g,id)==kind:return id
	return ""

func prepare(id,variant,stance):
	f.ammo=f.supply.restore({})
	equip(id,stance)
	var a=f.supply.state(g,f.ammo,f.equipped)
	var has_mag=variant!="bare"
	a.rounds=2 if variant in ["top","remove"] else 0
	if a.has("mag"):
		var kind=Book.mag(id) if id in Book.GUNS else f.Line.MAG.get(id,"mag9")
		var magazine=item(kind)
		if not magazine:return false
		a.mag=magazine if has_mag else ""
		g.slots[magazine]="used" if has_mag else g.bag_slot()
		if not has_mag:f.ammo[2].packs[magazine]=4
		if id in Book.MIXED:
			a.loose[a.choice]=4
		else:
			var ammo=Book.box(id) if id in Book.GUNS else f.Line.CASE.get(id,"ammo9")
			var box=item(ammo)
			if box:g.slots[box]=g.bag_slot()
	else:a.loaded=has_mag
	f.reload(variant=="remove")
	return f.mode==("unload" if variant=="remove" else "reload")

func test_rules():
	t.head(g.encounter.RANGE,PI*.5,-.065)
	g.first=true
	for id in ["sling1","pistol","ns_akm","ns_gold","awm"]:
		for mode in ["bare","dry","top","remove"]:
			var ready=prepare(id,mode,0)
			t.check(ready,"start "+id+" "+mode)
			if not ready:continue
			var original_count=f.ammo.duplicate(true)
			var locations=g.slots.duplicate()
			f.tick(.36*f.duration)
			t.check(f.line.step==1 and f.ammo==original_count and g.slots==locations,"withdrawal "+id+" "+mode)
			if mode!="remove":
				f.tick(.2*f.duration)
				t.check(f.line.step==2 and f.line.action.stream==f.line.sounds.boltA[2],"seat "+id+" "+mode)
			f.tick(.25*f.duration)
			var beat=1 if mode=="remove" else 2 if mode=="top" else 3
			t.check(f.line.step==beat,"rack only on empty chamber "+id+" "+mode)
			f.stop()
			t.check(f.ammo==original_count and g.slots==locations,"cancel untouched "+id+" "+mode)
			f.reload(mode=="remove")
			f.tick(6.)
			var chamber=f.supply.state(g,f.ammo,f.equipped)
			t.check(f.mode=="" and (chamber.rounds==0 if mode=="remove" else chamber.rounds>0) and Route.fitted(chamber)==(mode!="remove"),"committed "+id+" "+mode)
			var after=f.ammo.duplicate(true)
			f.tick(.1)
			t.check(f.ammo==after,"commit once "+id+" "+mode)
	f.ammo=f.supply.restore({})
	g.slots=original.duplicate()

func avoid(sk,sample):
	var left=sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin
	var right=sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
	var ex=(left-right).slide(Vector3.UP).normalized()
	var ez=ex.cross(Vector3.UP)
	var middle=(left+right)*.5+ez*.009
	var near=INF
	var height=INF
	for suffix in ["_l","_r"]:
		var elbow=sk.get_bone_global_pose(sk.find_bone("lowerarm"+suffix)).origin
		var end=sk.get_bone_global_pose(sk.find_bone("hand"+suffix)).origin
		if g.play.stance==2:
			height=minf(height,minf((sk.global_transform*elbow).y,(sk.global_transform*end).y)-g.pawn.global_position.y)
			continue
		for s in [.0,.24,.48,.67]:
			var pt=elbow.lerp(end,s)-middle
			near=minf(near,Vector2(pt.dot(ex)/.222,pt.dot(ez)/.188).length())
	sample.ribs=near
	sample.altitude=height
	clearance=minf(clearance,near)
	elevation=minf(elevation,height)

func inspect(rig,view):
	if not request_pose or not rig.posed or not rig.change.active:return
	super.inspect(rig,view)
	var sample=sampled.pov if view else sampled.body
	var prop=g.pov_prop if view else g.hand_prop
	var core=prop.get_child(0)
	var mag=core.get_node_or_null("Mag1")
	if not mag:return
	var tr=core.transform*mag.transform
	var rest=core.transform*mag.get_meta("seated")
	var motion=tr*rest.affine_inverse()
	var route=rig.change
	if not view:avoid(rig.get_skeleton(),sample)
	sample.showing=mag.visible
	sample.mag=ref_local(motion)
	sample.part=route.part
	sample.phase=route.stage
	var key=route.key
	# Capture the fitted movement of the slide or bolt relative to its
	# actual mount. A mirrored moving handle swaps sides with its hand.
	var moving="Slide" if route.handgun else "BoltCatch" if key=="sling1" else "Bolt"
	var op=core.get_node_or_null(moving)
	if not op:return
	var op_rest=core.transform*op.get_meta("seated")
	var current=core.transform*op.transform
	if not route.handgun and g.left_hand:current=Transform3D(Route.FLIP,Vector3.ZERO)*current
	sample.control=current*op_rest.affine_inverse()
	sample.closed=route.handling>.9999 or route.claw>.9999
	sample.drive=route.control
	if key=="sling1":
		var bolt=core.get_node("Bolt")
		var bolt_pose=core.transform*bolt.transform
		if g.left_hand:bolt_pose=Transform3D(Route.FLIP,Vector3.ZERO)*bolt_pose
		var bolt_ref=core.transform*bolt.get_meta("seated")
		bolt_ref.origin.y-=.062*f.carbine_bolt(route.stage)
		sample.gap=maxf(sample.gap,error_mm(bolt_pose,bolt_ref))
	sample.receiver=route.handling>.9999

func ref_local(tr):
	return Route.reflected(tr) if g.left_hand else tr

func error_mm(tr,input):
	var out=.0
	for point in [Vector3.ZERO,Vector3.RIGHT*.146,Vector3.BACK*.112,Vector3.UP*.332]:
		out=maxf(out,(tr*point).distance_to(input*point)*1000.)
	return out

func drift_mm(track,cam,motion,role,sample):
	var coords=[]
	var expected=track.get(cam,[])
	var result=.0
	var i=0
	for p in sample[role+"_tips"]+[sample[role+"_wrist"],sample[role+"_target"]]:
		var pos=motion.affine_inverse()*((Route.FLIP*p if g.left_hand else p)*.001)
		coords.append(pos)
		if expected:result=maxf(result,pos.distance_to(expected[i])*1000.)
		i+=1
	if not expected:track[cam]=coords
	return result

func check_slice(id,variant,u):
	if not sampled.has("body") or not sampled.has("pov"):
		t.check(false,"missing camera "+label)
		return
	var ok=true
	var mirrors=.0
	var degree=.0
	var expected=variant!="bare" if u<.33 else (variant!="remove" and u>=.354)
	var dry=variant in ["dry","bare"]
	for cam in ["pov","body"]:
		var sample=sampled[cam]
		if not sample.has("showing") or not sample.has("control"):
			t.check(false,"missing mesh "+cam+" "+label)
			return
		var gap=maxf(error_mm(sample.mag,sample.part),error_mm(sample.control,sample.drive))
		ok=ok and absf(sample.phase-u)<.00001
		ok=ok and sample.showing==expected and gap<.06 and sample.gap<1.
		track_peak=maxf(gap,track_peak)
		reach_error=maxf(reach_error,sample.gap)
		var joint=maxf(sample.main_angle,sample.rest_angle)
		degree=maxf(degree,joint)
		if cam=="pov":highest=maxf(highest,joint)
		else:angle=maxf(angle,joint)
		var slip=.0
		if expected and u>=.27 and u<=.45 and (u<.31 or u>.38):
			slip=drift_mm(in_hand,cam,sample.mag,"rest",sample)
			transfers+=1
		if sample.closed:
			slip=maxf(slip,drift_mm(latch,cam,sample.control,"rest" if sample.receiver else "main",sample))
			presses+=1
		ok=ok and slip<.12
		drift=maxf(drift,slip)
		if not dry:ok=ok and not sample.closed and error_mm(sample.control,Transform3D.IDENTITY)<.06
		mirrors=maxf(mirrors,maxf(slip,gap))
	samples+=1
	if sampled.body.ribs<.98 or sampled.body.altitude<.048:
		t.check(false,"sleeve %.3f floor %.3f "%[sampled.body.ribs,sampled.body.altitude]+label)
	t.check(ok and degree<75.,"rig %.3f mm %.1f deg "%[mirrors,degree]+label)

func trace(id,variant,stance):
	var ready=prepare(id,variant,stance)
	var stamp=id+" "+variant+" "+str(stance)+(" L" if g.left_hand else " R")
	t.check(ready,"started "+stamp)
	if not ready:return
	var before=f.ammo.duplicate(true)
	var locations=g.slots.duplicate()
	in_hand={}
	latch={}
	var detected=false
	for moment in SLICE:
		f.remaining=f.duration*(1.-moment)
		label=stamp+" "+str(moment)
		g.camera_tick(.04)
		await take()
		check_slice(id,variant,f.load_phase())
		if sampled.has("pov") and sampled.pov.get("closed",false):detected=true
	var dry=variant in ["dry","bare"]
	t.check(dry==detected,"action "+stamp)
	# Cancel with one camera concealed. Reused meshes must be back at
	# their seated transform on the first tick, including the hidden one.
	if f.mode=="reload":
		f.remaining=f.duration*.57;g.camera_tick(.06)
		await take()
	g.first=false;g.camera_tick(.0)
	f.stop()
	var home=true
	for prop in [g.hand_prop,g.pov_prop]:
		var core=prop.get_child(0)
		var part=core.get_node_or_null("Mag1")
		home=home and part!=null and part.visible==(variant!="bare") and part.transform.is_equal_approx(part.get_meta("seated"))
		for name_ in ["Slide","Bolt","BoltCatch"]:
			var piece=core.get_node_or_null(name_)
			if piece==null:continue
			var start=core.transform*piece.get_meta("seated")
			if variant=="dry":
				if name_=="Slide":start.origin.y-=.031
				if name_=="Bolt" and id=="sling1":start.origin.y-=.062
			home=home and error_mm(piece.transform,f.mount_part(core,name_,start))<.06
	t.check(home and before==f.ammo and locations==g.slots,"reset "+stamp)
	g.first=true

func poses():
	t.head(g.encounter.RANGE,PI*.5,-.065)
	g.jumped=false;g.ui.hide()
	var ids=members()
	var ledger={}
	for id in ids:
		ledger[Route.gun(id)]=true
		t.check(Route.gun(id) in Route.Fit.LAYOUT and Route.gun(id) in Route.Fit.ACTION,"two fits "+id)
	var layouts=Route.Fit.LAYOUT.keys().filter(func(k):return not k.ends_with("_free"))
	t.check(ledger.size()==layouts.size() and ids.size()==ledger.size()+4,"all replaceable magazines mapped including the four sidearm aliases")
	for side in [false,true]:
		g.first=true
		g.left_hand=side
		female=side
		var style=g.identity.choose(int(female))
		style.height=155 if female else 195
		style.weight=0 if female else 4
		g.identity.fitted=true
		g.identity.use_style(style)
		original.glove="hands" if side else "world"
		g.slots.glove=original.glove
		g.actor_change()
		fp=grip(g.hand_view);field=grip(g.actor)
		var first_cb=inspect.bind(fp,true)
		var body_cb=inspect.bind(field,false)
		fp.get_skeleton().skeleton_updated.connect(first_cb)
		field.get_skeleton().skeleton_updated.connect(body_cb)
		for id in ids:
			await trace(id,"dry",0)
			if id in EXTRA:
				await trace(id,"top",1)
				await trace(id,"bare",2)
				await trace(id,"remove",0)
		fp.get_skeleton().skeleton_updated.disconnect(first_cb)
		field.get_skeleton().skeleton_updated.disconnect(body_cb)
	print("EXCHANGE %d gun profiles, %d paired frames, %d mag contacts, %d control contacts, gap %.3f mm, pad slip %.3f mm, wrist %.1f / %.1f"%[ledger.size(),samples,transfers,presses,track_peak,drift,highest,angle])
	print("SLEEVES radius %.3f, lowest wrist or elbow %.3f m, maximum reach error %.3f mm"%[clearance,elevation,reach_error])
	t.check(samples==(ids.size()+EXTRA.size()*3)*2*SLICE.size() and transfers>0 and presses>0,"coverage")
