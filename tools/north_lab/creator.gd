extends Control
# Non-interactive photo bench for mesh regression tests and the offline catalog.
# No input handlers, on-screen controls or save/load access.
const Pixel=preload("res://pixel.gd")
const LISTS=[[],["cast_06_00","cast_14_00"],["tool_fire_axe","tool_baseball_bat","tool_katana","tool_machete","tool_police_baton"],["ref_m4","ref_romero"]]
const STUDIO=Rect2(444,88,478,560)
const FULL_SIZE=2.16
const FULL_CENTER=1.0
var g
var idc
var room:SubViewport
var camera:Camera3D
var display:Node3D
var anim:AnimationPlayer
var stage:Node3D
var category=0
var selected=0
var draft={}
var zoom=false
var yaw=-.23
var action=0
var current_action=""
var baking=false
var built=false
func setup(game):
	g=game;idc=g.identity;size=Vector2(1366,768)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	hide()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_process(false)
func init_stage():
	if built:return
	built=true
	# The rig and stage are allocated only on an explicit capture request.
	room=SubViewport.new()
	camera=Camera3D.new()
	stage=Node3D.new()
	room.own_world_3d=true
	room.transparent_bg=true;room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	room.msaa_3d=Viewport.MSAA_4X
	add_child(room);room.add_child(camera);room.add_child(stage)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preload("res://north_light.gd").studio(room,camera)
	get_window().size_changed.connect(resize_studio)
func resize_studio():
	if room!=null and visible:
		room.size=Pixel.preview_resolution(get_window(),STUDIO.size)
func open():
	if idc.locked or visible:return
	init_stage()
	g.ui.hud.hide();g.ui.pause.hide()
	show();resize_studio();set_process(true)
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	select_person(0)
func select_person(index,origin=-1):
	category=0;selected=clampi(index,0,1);zoom=false
	draft=idc.choose(selected,origin)
	refresh_person()
func refresh_person():
	draft=idc.standard(draft)
	# Keep the same idle pose through edits so small changes can be compared.
	var phase=anim.current_animation_position if anim and anim.current_animation=="idle" else 0.
	var reuse=idc.fitted and idc.style.id==draft.id and idc.portrait_key()==draft.origin and g.rig.has_node("Stature")
	idc.fitted=true;idc.use_style(draft)
	if reuse:
		# Shape and skeleton stay fixed through cosmetic edits.
		g.looks.dress()
		g.refresh()
	else:g.actor_change()
	g.actor.hide()
	clear_stage()
	display=g.actor.duplicate(7);stage.add_child(display);display.show()
	display.rotation.y=0.
	anim=display.find_children("*","AnimationPlayer",true,false)[0]
	anim.play("idle",0.);anim.seek(phase,true);anim.speed_scale=.68
	frame();queue_redraw()
func clear_stage():
	if is_instance_valid(display):display.free()
	anim=null;current_action=""
	stage.rotation=Vector3.ZERO
func frame():
	# Orthographic framing stays constant. Only track the head's elevation.
	var y=FULL_CENTER
	camera.size=FULL_SIZE
	if zoom:
		y=1.643
		camera.size=.443
	if category==1:y=.63;camera.size=2.64
	if category==2:y=.84;camera.size=2.26
	if category!=3:camera.position=Vector3(0,y,4.)
	stage.rotation.y=yaw
	queue_redraw()
func set_category(index):
	zoom=false;category=index;yaw=-.23
	if not index:
		selected=draft.id;refresh_person()
	else:preview(0)
func preview(index):
	clear_stage();selected=index;action=0
	display=g.zone.make_asset(LISTS[category][selected]);stage.add_child(display)
	if category==1:yaw=-.88
	if category==3:
		anim=display.find_children("*","AnimationPlayer",true,false)[0]
		yaw=-.83
		play_reference(0)
	frame();queue_redraw()
func play_reference(n):
	action=n
	var search=[["|Idle|","|Reload|","|Reload_Empty|"],["2hrAim","2hrReloadJ","2hrAimIS"]][selected][n]
	for clip in anim.get_animation_list():
		if (not selected and clip.begins_with("Armature") and search in clip) or (selected and clip.ends_with(search)):
			current_action=clip
			anim.play(clip,0.);anim.seek(.001,true);anim.speed_scale=.78
			camera.position=Vector3(0,1.32,3) if selected==0 else Vector3(0,-.19,3)
			camera.size=1.32 if selected==0 else 1.34
			break
	queue_redraw()
func toggle_focus(close_up):
	zoom=close_up
	frame()

func confirm():
	if not visible or category!=0:return
	idc.use_style(draft);idc.locked=true;idc.fitted=true
	clear_stage()
	room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide();set_process(false)
	g.actor_change();g.play.posture(0,true)
	g.camera_tick(.2)
	g.ui.status()
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("23282c"))
	if room:draw_texture_rect(room.get_texture(),STUDIO,false)
func bake():
	baking=true;open()
	for index in 2:
		select_person(index);zoom=true;frame()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var frame_=room.get_texture().get_image()
		var side=mini(frame_.get_width(),frame_.get_height())
		var top=clampi(roundi(side*38./STUDIO.size.x),0,frame_.get_height()-side)
		var img=frame_.get_region(Rect2i(0,top,side,side))
		img.resize(132,132,Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path("res://art/portrait_%02d.png"%index))
	baking=false
func photos():
	if OS.get_cmdline_user_args().has("--bake"):await bake()
	else:open()
	for idx in [0,1,2,3,4,5,-1,-2,-3,-4]:
		if idx>=0:
			select_person(idx%2)
			yaw=-.23
			if idx in [2,3]:
				zoom=true
				draft.merge({"eyes":4,"ears":3,"hair":4 if idx==2 else 7,"nose":3,"jaw":1},true)
			elif idx in [4,5]:
				draft.merge({"hair":8,"outfit":idx,"tattoo":idx,"coat":2},true)
				yaw=-.65
			refresh_person()
		else:
			set_category(mini(3,-idx))
			if idx==-4:preview(1)
			if category==3:
				print("REF ",anim.get_animation_list()," / ",current_action)
				play_reference(1);anim.seek(.72,true);anim.pause()
		for i in 4:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/create"+str(idx)+".jpg"),.93)
		print("PORTRAIT ",idx)
	g.zone.stop_sounds()
	get_tree().quit()
