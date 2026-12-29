extends "res://verify_groom_cards.gd"
const Roots=preload("res://hair_styles.gd")
const Palette=preload("res://skin_fields.gd")
var first=[]

func check_anchors(id:String,sex:int,origin:int):
	for part in [g.looks.under]+g.looks.hair.get_children()+([g.looks.hem] if g.looks.hem.visible else []):
		var clean=true
		for k in 2:
			var mat=part.get_active_material(k)
			clean=clean and mat.get_shader_parameter("root_field")==Roots.atlas.roots[sex]
			clean=clean and mat.get_shader_parameter("head_fit")==float(sex)
			clean=clean and (mat.get_shader_parameter("second_face")==true)==(origin==1)
		t.check(clean,"head field "+id+" "+part.name)

func dots(im:Image,old:Image,id:String):
	# Compare the same live mesh with pigment enabled and disabled.
	# A useful mark is small, pigmented, opaque and attached to skin.
	var changed=0
	var lighter=0
	var peak=0.
	var drift=0.
	var left=0
	var right=0
	var area=Rect2i()
	for y in range(200,RES.y-82,2):
		for x in range(72,RES.x-72,2):
			var p=im.get_pixel(x,y)
			var o=old.get_pixel(x,y)
			drift=maxf(drift,absf(p.a-o.a))
			if p.a<.94:continue
			var d=o.get_luminance()-p.get_luminance()
			if d<-.066:lighter+=1
			if d<.054:continue
			if changed==0:area=Rect2i(x,y,1,1)
			area=area.expand(Vector2i(x,y))
			if x<RES.x/2:left+=1
			else:right+=1
			changed+=1
			peak=maxf(peak,d)
	print("PIGMENT ",id," dark ",changed," L ",left," R ",right," light ",lighter," max ",peak," alpha ",drift," bounds ",area)
	t.check(left>8 and right>8 and changed<9000,"individual cheek marks "+id)
	t.check(peak>.064 and lighter<changed*.12,"controlled pigment "+id)
	t.check(drift<.041,"no silhouette change "+id)
	first.append(Vector2i(left,right))

func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not args.has("--fitting"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	ui.room.size=RES
	prefix="epidermis_"
	var faces=[["ilya","chuan"],["mira","lan"]]
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			var id=faces[sex][origin]
			g.slots.cap="used"
			ui.select_person(sex)
			ui.select_person(ui.selected,origin)
			await process_frame
			var skin=g.looks.face_mat
			skin.set_shader_parameter("freckle_gain",0.)
			await shot(id+"_plain",.0,{"beard":0,"skin":0},.199,.017)
			var unmarked=ui.room.get_texture().get_image()
			skin.set_shader_parameter("freckle_gain",1.)
			await t.wait_frames(4)
			await RenderingServer.frame_post_draw
			var current=ui.room.get_texture().get_image()
			t.check(current.save_png(proof_path(id+"_marked"))==OK,"visible print "+id)
			dots(current,unmarked,id)
			t.check(skin.get_shader_parameter("sunmarks")==Palette.freckles(),"same skin material "+id)
			check_anchors(id,sex,origin)
			await shot(id+"_quarter",.58,{},.325,.023)
			await shot(id+"_brow",-1.13,{},.256,.053)
			await shot(id+"_closed_shut",.093,{"skin":2},.193,.015)
			g.slots.cap="head"
			await shot(id+"_brim",.91,{"hair":2},.35,.013)
			check_anchors(id+" cap",sex,origin)
	t.check(first[0]!=first[1] and first[2]!=first[3],"separate cheek prints")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
