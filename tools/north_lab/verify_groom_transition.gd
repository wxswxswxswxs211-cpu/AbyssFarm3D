extends "res://verify_groom_cards.gd"
# Test the rendered coverage as well as the geometry. Freeze the fitting
# room, project each index tier on the same head and compare its silhouette.
const Shape=preload("res://visage.gd")
const PLATE=Vector2i(384,450)
var levels={}
var max_area=[0.,0.,0.]
var max_colour=[0.,0.,0.]
var max_change=[0.,0.,0.]

func fixed(id:String,level:int)->ArrayMesh:
	var key=id+str(level)
	if levels.has(key):return levels[key]
	var src=Shape.read_shape(id)
	var mesh=ArrayMesh.new()
	mesh.blend_shape_mode=src.blend_shape_mode
	mesh.add_blend_shape("Mira")
	for k in 2:
		var data=src.surface_get_arrays(k)
		if level>0:
			var block=src.get_meta("extras")["strand%d%d"%[k,level]]
			var stream=Marshalls.base64_to_raw(block[1])
			data[Mesh.ARRAY_INDEX]=stream.decompress(int(block[0]),FileAccess.COMPRESSION_DEFLATE).to_int32_array()
		var poses=src.surface_get_blend_shape_arrays(k)
		if level==2 and k==0 and id!="visage_under":
			preload("res://hair_styles.gd").reserve_tips(data,poses,data[Mesh.ARRAY_INDEX])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,poses)
	levels[key]=mesh
	return mesh

func difference(near_:Image,low:Image,id:String,j:int):
	var a=0.
	var b=0.
	var deficit=0.
	var shade=0.
	for y in near_.get_height():
		for x in near_.get_width():
			var p=near_.get_pixel(x,y)
			var q=low.get_pixel(x,y)
			a+=p.a
			b+=q.a
			deficit+=absf(p.a-q.a)
			shade+=absf(p.get_luminance()*p.a-q.get_luminance()*q.a)
	var loss=absf(a-b)/maxf(1.,a)
	var change=deficit/maxf(1.,a)
	var colour=shade/maxf(1.,a)
	print("SWAP ",id," tier ",j," delta ",loss," contour ",change," luma ",colour)
	max_area[j]=maxf(max_area[j],loss)
	max_change[j]=maxf(max_change[j],change)
	max_colour[j]=maxf(max_colour[j],colour)
	t.check(a>3600. and a<27400. and b>3600.,"valid coverage "+id+" "+str(j))
	t.check(loss<(.012 if j==1 else .021) and change<(.024 if j==1 else .048),"coverage stable "+id+" "+str(j))
	t.check(colour>.00001 and colour<(.016 if j==1 else .037),"tone stable "+id+" "+str(j))

func sample(which:int,cut:int,heading:float,cap:bool):
	var id="%d_%d_%s"%[which,cut,"hat" if cap else "loose"]
	g.slots.cap="head" if cap else "used"
	ui.yaw=heading
	ui.draft.merge({"hair":cut,"skin":1,"beard":0},true)
	ui.refresh_person()
	ui.toggle_focus(true)
	ui.anim.seek(.04,true)
	ui.anim.pause()
	g.looks.fix_lids(.0)
	ui.camera.size=.542
	ui.camera.position.y+=.041
	var first:Image
	var strip=Image.create_empty(PLATE.x*3,PLATE.y,false,Image.FORMAT_RGBA8)
	var main=g.looks.hem if cap else g.looks.hair.get_child(cut)
	# The visible preview is a duplicate of the hidden player on the map.
	var nodes=[visible_copy(g.looks.under),visible_copy(main)]
	if nodes.has(null):t.check(false,"no visible replica "+id);return
	var restore=[nodes[0].mesh,nodes[1].mesh]
	t.check(nodes[1].is_visible_in_tree() and nodes[0].is_visible_in_tree(),"mesh worn "+id)
	for level in 3:
		for k in 2:
			var name_="visage_under" if k==0 else "visage_cut"+str(cut)
			var node=nodes[k]
			node.mesh=fixed(name_,level)
			var triangles=restore[k].get_meta("triangles")
			t.check(node.mesh.surface_get_array_index_len(0)==triangles[0][level]*3 and node.mesh.surface_get_array_index_len(1)==triangles[1][level]*3,"active indices "+id+" "+str(k)+" "+str(level))
			node.set_blend_shape_value(0,float(which))
			t.check(node.get_active_material(0)!=null and node.get_active_material(1)!=null,"shader retained "+id+" "+str(k)+" "+str(level))
		await t.wait_frames(3)
		await RenderingServer.frame_post_draw
		var pic=ui.room.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(pic,Rect2i(Vector2i.ZERO,PLATE),Vector2i(level*PLATE.x,0))
		pic.resize(PLATE.x/2,PLATE.y/2,Image.INTERPOLATE_BILINEAR)
		if level==0:first=pic
		else:difference(first,pic,id,level)
	for k in 2:
		nodes[k].mesh=restore[k]
		nodes[k].set_blend_shape_value(0,float(which))
	var path=OS.get_environment("NORTH_QA_PROOF")+"/tier_"+id+".png"
	t.check(strip.save_png(path)==OK,"three views "+id)

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	ui.room.size=PLATE
	for sex in 2:
		ui.select_person(sex)
		for j in 10:await sample(sex,j,[-1.12,.48,-.22,2.32,.74,-.62,-1.21,2.68,1.96,-.78][j],false)
		for j in [2,3,6,8,9]:await sample(sex,j,2.56 if j in [2,3,8] else .947,true)
	t.check(t.count==600,"all 30 transitions measured")
	print("MAXIMUM area ",max_area," contour ",max_change," luminance ",max_colour)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
