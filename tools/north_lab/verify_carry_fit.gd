extends SceneTree
# Isolated --range. Sample deformed vertices after the final skeleton
# modifier. Testing the IK goal alone misses fingers going through the prop.
var g
var t=preload("res://checks.gd").new()
var carrier
var world
var sk
var arm
var basis=[]
var coords=[]
var dirty=false
var samples=[]
var sampled_mesh:Mesh
var rig_label=""
func _initialize():call_deferred("run")

func setup(full_body=false):
	var view=g.actor if full_body else g.hand_view.get_child(0)
	sk=view.find_children("*","Skeleton3D",true,false)[0]
	arm=view.find_children("*","MeshInstance3D",true,false)[0]
	for c in sk.get_children():
		if c.has_method("supports_grip"):carrier=c
	for c in g.rig.get_children():
		if c.has_method("supports_grip"):world=c
	if not sk.skeleton_updated.is_connected(commit):sk.skeleton_updated.connect(commit)
	capture_mesh()

func capture_mesh():
	sampled_mesh=arm.mesh
	basis.clear()
	coords.clear()
	for i in arm.skin.get_bind_count():
		var key=arm.skin.get_bind_name(i)
		basis.append([sk.find_bone(key) if key!="" else arm.skin.get_bind_bone(i),arm.skin.get_bind_pose(i)])
	var mesh=arm.mesh
	for i in mesh.get_surface_count():
		var part=mesh.surface_get_material(i).resource_name
		if part not in ["Forearm","Gloves"]:continue
		var a=mesh.surface_get_arrays(i)
		var bones=a[Mesh.ARRAY_BONES]
		var vertex=a[Mesh.ARRAY_VERTEX]
		var weights=a[Mesh.ARRAY_WEIGHTS]
		var count=bones.size()/vertex.size()
		var shapes=mesh.surface_get_blend_shape_arrays(i)
		for v in vertex.size():
			var p=vertex[v]
			for j in mesh.get_blend_shape_count():
				var ratio=arm.get_blend_shape_value(j)
				if absf(ratio)>.001:p+=(shapes[j][Mesh.ARRAY_VERTEX][v]-vertex[v])*ratio
			var seq=[]
			var strong=-1
			var max_weight=0.
			for k in count:
				var w=weights[v*count+k]
				if w<=.001:continue
				var bind=bones[v*count+k]
				seq.append([bind,w])
				if w>max_weight:max_weight=w;strong=basis[bind][0]
			if strong<0:continue
			var name_=sk.get_bone_name(strong)
			coords.append([part,name_,p,seq])
	skin_changed()

func skin_changed():
	pass

func commit():
	if not dirty:return
	dirty=false
	var inv=carrier.last_model.affine_inverse()
	var x=[]
	for pair in basis:x.append(inv*sk.get_bone_global_pose(pair[0])*pair[1])
	samples.clear()
	for row in coords:
		var v=Vector3.ZERO
		for term in row[3]:v+=x[term[0]]*row[2]*term[1]
		samples.append([row[0],row[1],v])

func sample():
	# Changing from a gun to a loose item replaces the deformed mesh,
	# while its skeleton remains the same. Sample the visible skin.
	if arm.mesh!=sampled_mesh:capture_mesh()
	g.camera_tick(.12)
	await process_frame
	dirty=true
	for frame in 5:
		await process_frame
		if not dirty:break

# Distances in mm to conservative envelopes, in fitted prop space. Separate
# sleeve penetration from soft fingertip contact. Not a mesh collision test.
func surface(id,p):
	var r=.0
	var y=.0
	match id:
		"can_a":r=61.;y=94.
		"glass","pet","flask":
			r={"glass":39.,"pet":42.,"flask":63.}[id]
			y=267.
			if id=="flask":p.z*=1.56
			r=maxf(15.,r-maxf(0.,p.y-148.)*.44)
		"soda_flat":r=32.;y=127.
		"torch":r=26.;y=132.
		"supper0":r=20.;y=1130.
		"kit":return maxf(maxf(absf(p.x)-225.,absf(p.z)-198.),absf(p.y-74.)-74.)
		"motor_block":return maxf(maxf(absf(p.x)-146.,absf(p.z)-108.),absf(p.y-77.)-77.)
		"paper":return maxf(maxf(absf(p.x)-179.,absf(p.z)-125.),absf(p.y-16.)-16.)
		_:return INF
	return maxf(Vector2(p.x,p.z).length()-r,maxf(p.y-y,-p.y))

func check_fit(id,label):
	var main="_l" if g.left_hand else "_r"
	for side in (["_r","_l"] if carrier.cargo.pair else [main]):
		if g.lock=="open_can" and side==main:continue
		var fingers=INF
		var sleeve=INF
		for row in samples:
			if not row[1].ends_with(side):continue
			var d=surface(id,row[2]*1000.)
			if row[0]=="Forearm" or row[1].begins_with("lowerarm"):sleeve=minf(sleeve,d)
			else:fingers=minf(fingers,d)
		var who=label+" "+side
		t.check(not dirty and sleeve>=-.6,"sleeve outside "+who+" %.1f mm"%sleeve)
		t.check(fingers>=-5. and fingers<=8.,"hand contact "+who+" %.1f mm"%fingers)

func stable(label):
	var prop=g.pov_prop if not g.held else g.view_item
	var bounds=(g.cam.global_transform.affine_inverse()*prop.global_transform)*prop.get_meta("hand_box")
	t.check(not dirty and samples.size()>100 and carrier.last_model.is_finite() and world.last_model.is_finite() and absf(carrier.last_model.basis.determinant()-1.)<.001,"skin updated "+label)
	t.check(carrier.cargo.reach_error<.002 and world.cargo.reach_error<.002,"wrist reach "+label)
	t.check(bounds.end.z<-.064,"clear of lens "+label+" %.3f"%bounds.end.z)

func turn(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	g.route_input(e)
	g.camera_tick(.15)
	await t.wait_frames(2)

func hold(id,stance=0):
	if g.lock:g.cancel()
	g.slots[id]="p1"
	g.active=id
	g.refresh()
	g.play.posture(stance,true)
	g.anim.play(g.play.clip(false),0.)
	g.anim.advance(0.)
	await sample()

func clip(id,kind):
	var label=rig_label+" "+kind+" "+id
	await hold(id)
	g.opened.can_a=kind=="eat"
	g.sequence(kind,id)
	g.show_prop(id)
	var body=g.held
	var camera=g.view_item
	var slots=g.slots.duplicate()
	var inv=g.loads.duplicate()
	var timer=g.anim.get_animation(kind).length
	for part in [.02,.27,.46,.67,.91]:
		g.elapsed=timer*part
		var stage=label+" %.2f"%part
		await sample()
		stable(stage)
		if kind in ["eat","drink","fill","snack","open_can"]:check_fit(id,stage)
		if kind=="open_can":
			t.check(carrier.cargo.side==1 and g.tool.transform==g.view_tool.transform and g.tool.visible==g.view_tool.visible and is_equal_approx(g.lid.rotation.x,g.view_lid.rotation.x),"opener and lid "+stage)
			if part==.46:
				t.check(g.tool.visible and absf(g.tool.position.length()-.116)<.006 and g.tool.position.y>.093,"wheel on rim "+stage)
		if part==.46:
			await turn(KEY_V)
			t.check(not g.first and not g.hand_view.visible and body.get_parent()==g.actor and g.actor.visible and g.lock==kind,"world view "+stage)
			await turn(KEY_H)
			t.check(g.first and g.hand_view.visible and g.held==body and g.view_item==camera and camera.get_parent()==g.hand_view.get_child(0) and g.lock==kind,"hand view "+stage)
	g.cancel()
	g.camera_tick(.18)
	t.check(not is_instance_valid(body) and not is_instance_valid(camera) and not g.held and not g.view_item and not g.view_tool and not g.view_lid and g.hand_prop.visible and g.pov_prop.visible,"interrupt cleans both rigs "+label)
	t.check(slots==g.slots and inv==g.loads,"no inventory mutation on abort "+label)

func run():
	if not OS.get_cmdline_user_args().has("--range"):
		quit(2)
		return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene
	t.g=g
	g.set_physics_process(false)
	g.first=true
	g.pawn.position=Vector3(0,.03,2.54)
	g.yaw=0.
	g.pawn.rotation.y=.0
	g.pitch=-.1
	g.ui.hide()
	g.left_hand=OS.get_cmdline_user_args().has("--left-carry")
	for gender in 2:
		var style=g.identity.BASE.duplicate()
		style.id=gender
		style.height=195 if gender==0 else 155
		style.skin=gender*4
		style.weight=4 if gender else 0
		g.identity.fitted=true
		g.identity.use_style(style)
		g.slots.glove="world" if not gender else "hands"
		g.actor_change()
		rig_label=str(style.height)+"cm"
		setup()
		for id in ["glass","can_a","pet","soda_flat","flask","kit","motor_block","torch","paper","supper0"]:
			await hold(id)
			stable(rig_label+" "+id)
			check_fit(id,rig_label+" "+id)
		for stance in [1,2]:
			for id in ["can_a","glass","kit","ruck","mitt0","mask","motor_wheel","log0","lighter","scissors","cloth1","opener"]:
				await hold(id,stance)
				stable(rig_label+" low "+str(stance)+" "+id)
		for row in [["glass","drink"],["pet","fill"],["can_a","eat"],["can_a","open_can"],["torch","present"],["supper0","snack"]]:
			await clip(row[0],row[1])
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
