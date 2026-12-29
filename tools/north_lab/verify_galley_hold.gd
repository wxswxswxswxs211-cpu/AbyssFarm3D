extends "res://verify_load_contact.gd"
# Actual skinned vertices and long edges against the tin, seal and opener
# separately. Do not fill the void between the two handles with a box.
var proof=OS.get_environment("NORTH_QA_PROOF")
var view_photos=false
var mode=""
var seen_surfaces={}
var lowest=INF
var closest=INF
var farthest=-INF
var opened_frames=0

func photograph(label):
	if not view_photos:return
	await RenderingServer.frame_post_draw
	var cap=root.get_texture().get_image()
	t.check(cap.save_jpg(proof.path_join(label+".jpg"),.955)==OK,"record "+label)

func distance_at(part,inv):
	if not seen_surfaces.has(part):
		build_shape(part)
		seen_surfaces[part]=[hull,tris,bounds]
	else:
		var old=seen_surfaces[part]
		hull=old[0];tris=old[1];bounds=old[2]
	var distances=[INF,INF,INF,INF]
	var seen={}
	var close=bounds.grow(20.)
	for edge in screen:
		var tag=hand_lookup[edge.x]
		var b=hand_lookup[edge.y]
		var v=(samples[edge.x][2]+samples[edge.y][2])*.5
		var p=(inv*v)*1000.
		if not close.has_point(p):continue
		var key=Vector3i((8.*p).round())
		if seen.has(key):continue
		seen[key]=true
		var slot=int(tag[0])+2*int(tag[1] and b[1])
		distances[slot]=minf(distances[slot],signed_gap(p))
	return distances

func assess(label):
	var prop=g.view_item if g.first else g.held
	var tool=g.view_tool if g.first else g.tool
	var primary=int(g.left_hand)
	var supporting=1-primary if tool else primary
	var inv=prop.global_transform.affine_inverse()
	var distance=[INF,INF,INF,INF]
	var main_gap=INF
	var kept_gap=INF
	for m in prop.find_children("*","MeshInstance3D",true,false):
		if not m.visible or m.name in ["Contents","Label"]:continue
		if tool and not tool.visible and tool.is_ancestor_of(m):continue
		var in_space=(inv*m.global_transform).affine_inverse()
		var d=distance_at(m,in_space)
		for j in 4:distance[j]=minf(distance[j],d[j])
		if tool and tool.is_ancestor_of(m):main_gap=minf(main_gap,d[primary])
		if m.name=="Body" and not (tool and tool.is_ancestor_of(m)):kept_gap=minf(kept_gap,d[supporting])
	var skin=minf(distance[0],distance[1])
	var arm_gap=minf(distance[2],distance[3])
	var hold_gap=maxf(kept_gap,main_gap) if tool and tool.visible else kept_gap
	lowest=minf(skin,lowest)
	closest=minf(arm_gap,closest)
	farthest=maxf(hold_gap,farthest)
	if tool and tool.visible:opened_frames+=1
	t.check(not dirty and arm_gap>=-.6 and carrier.cargo.reach_error<.002,"sleeve "+label+" %.2f mm"%arm_gap)
	t.check(skin>=-6. and hold_gap<=8.,"pads "+label+" %.2f .. %.2f grip %.2f support %.2f mm"%[skin,hold_gap,main_gap,kept_gap])

func show(id,action,steps,title):
	await hold(id)
	g.opened[id]=action=="eat"
	g.sequence(action,id)
	g.show_prop(id)
	seen_surfaces.clear()
	var length_=g.anim.get_animation(action).length
	for n in steps.size():
		var step=steps[n]
		g.elapsed=step*length_
		await sample()
		var label="%s_%s_%s_%02d"%[title,id,action,n]
		assess(label)
		if view_photos and g.first and ((id=="can_a" and n%2==0) or (n==int(steps.size()/2) and action!="open_can")):await photograph(label)
	g.cancel()
	seen_surfaces.clear()

func run():
	var flags=OS.get_cmdline_user_args()
	if not flags.has("--range") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	directions()
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g
	g.set_physics_process(false)
	g.first=not flags.has("--body-carry")
	g.left_hand=flags.has("--left-carry")
	view_photos=proof!="" and DisplayServer.get_name()!="headless"
	g.pawn.position=Vector3(0,.03,2.54)
	g.yaw=0.;g.pawn.rotation.y=.0;g.pitch=-.17;g.ui.hide()
	mode=("view" if g.first else "body")+("l" if g.left_hand else "r")
	var ids=["can_a","can_b","can_c","lighter","flip","opener"]
	for gender in 2:
		var style=g.identity.choose(gender)
		style.height=195 if not gender else 155
		style.skin=gender*4
		style.weight=4 if gender else 0
		g.identity.fitted=true
		g.identity.use_style(style)
		g.slots.glove="world" if not gender else "hands"
		if gender:g.slots.shirt="p4";g.slots.cloth1="top"
		g.actor_change()
		var label=mode+"_"+str(style.height)
		setup(not g.first)
		skin_edges()
		for id in ids:
			await hold(id)
			if not g.first:
				g.play.posture(2,true)
				g.anim.play(g.play.clip(false),.0)
				g.anim.advance(.0)
				await sample()
			inspect_surface(id,label)
			if g.first and id in ["lighter","flip","opener"]:await photograph(label+"_"+id)
			g.play.posture(0,true)
			if not id.begins_with("can_"):continue
			await show(id,"open_can",[.07,.17,.26,.36,.46,.55,.62,.67,.72,.77,.84,.89,.96],label)
			await show(id,"eat",[.03,.16,.25,.31,.42,.52,.58,.68,.74,.81,.9],label)
	t.check(opened_frames>=24,"tool and can sampled together "+str(opened_frames))
	print("Galley worst contact ",lowest," wrist ",closest," air ",farthest)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
