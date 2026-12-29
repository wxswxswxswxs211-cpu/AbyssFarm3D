extends Control

const Route=preload("res://demo_routes.gd")
const Pixel=preload("res://pixel.gd")
const Steel=preload("res://north_steel.gd")
const Pref=preload("res://north_options.gd")
var settings=preload("res://settings_panel.gd").new()
const OPTIONS=Rect2(33.,669.,157.,55.)
const GALLERY=Rect2(1033.,568.,273.,54.)
const ACTION=Rect2(1033.,648.,273.,66.)
const EXIT=Rect2(201.,669.,160.,55.)
const SCREEN=Rect2(0,0,1366,768)
var choice=0
var hover=-1
var photos={}
var loading=false
var message=""
var has_save=false
var side:GradientTexture2D
var base:GradientTexture2D
var transitioning=false

func fade(to:Vector2,stops:PackedFloat32Array,tones:PackedColorArray):
	var ramp=GradientTexture2D.new()
	ramp.gradient=Gradient.new()
	ramp.gradient.offsets=stops
	ramp.gradient.colors=tones
	ramp.width=512 if to.x else 1
	ramp.height=512 if to.y else 1
	ramp.fill_from=Vector2.ZERO
	ramp.fill_to=to
	return ramp

func _ready():
	# Preserve direct launch flags, including the exported game's --check.
	var open_gallery=OS.get_cmdline_user_args().has("--open-gallery") and not Engine.has_meta(Route.KEY)
	if open_gallery:Engine.set_meta(Route.KEY,7)
	if OS.get_cmdline_user_args().size() and not Engine.has_meta(Route.KEY):
		transitioning=true
		get_tree().change_scene_to_file.call_deferred(Route.GAME)
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_title(Route.TITLE)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	Pref.start()
	add_child(settings)
	choice=maxi(0,Route.index())
	has_save=Route.has_progress()
	side=fade(Vector2.RIGHT,[0.,.195,.38,.74,1.],[Color("0b0f13f5"),Color("0b1015d1"),Color("0a0d133e"),Color("0c0f1300"),Color("0e121649")])
	base=fade(Vector2.DOWN,[0.,.20,.45,.70,.97,1.],[Color("080c1164"),Color("080d1200"),Color("0e151900"),Color("090d12ab"),Color("080b0ff9"),Color("080b0ffb")])
	get_photo()
	queue_redraw()
	if open_gallery:enter.call_deferred(true)

func get_photo():
	if photos.has(choice):return
	var file="res://demo_views/plate_"+Route.PLATES[choice]+".jpg"
	if FileAccess.file_exists(file):
		var img=Image.new()
		if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(file))==OK:
			photos[choice]=ImageTexture.create_from_image(img)

func glyph(s:String,x:int,y:int,px:int,tint:Color,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	Pixel.print_line(self,s,Vector2(x,y),px,tint,width,align)

func row(i):
	return Rect2(47.,174.+i*46.,300.,42.)

func wordmark():
	Steel.mark(self,Vector2(48,44))
	Steel.line(self,48,130,115,Steel.LINE)
	glyph("北  岸",169,135,12,Steel.PAPER,57,HORIZONTAL_ALIGNMENT_CENTER)
	Steel.line(self,232,130,115,Steel.LINE)

func option(bounds,label,code,hot):
	Steel.rail(self,bounds,hot)
	glyph(label,int(bounds.position.x)+18,704,24,Steel.INK if hot else Steel.PAPER)
	Steel.shortcut(self,code,Rect2(bounds.end.x-53,685,39,23),hot)

func _draw():
	draw_rect(SCREEN,Steel.INK)
	if transitioning:return
	if photos.has(choice):draw_texture_rect(photos[choice],SCREEN,false)
	draw_texture_rect(side,SCREEN,false)
	draw_texture_rect(base,SCREEN,false)
	wordmark()
	for i in Route.PLACES.size():
		var r=row(i)
		var sel=i==choice
		var tint=Steel.INK if sel else Steel.PAPER
		var top=int(r.position.y)
		Steel.rail(self,r,sel)
		if sel:
			Steel.notch(self,311,top+27,Steel.INK)
		glyph("%02d"%(i+1),62,top+25,12,Steel.INK if sel else Steel.FAINT)
		var place="继续生存" if i==Route.SURVIVAL and has_save else Route.PLACES[i]
		glyph(place,99,top+29,24,tint)
		if not sel and i==Route.SURVIVAL:
			glyph("存档",308,top+25,12,Steel.LIGHT)
	option(OPTIONS,"设置","F8",hover==-4)
	option(EXIT,"退出","Esc",hover==-2)
	Steel.shortcut(self,"F11",Rect2(1225,41,38,22))
	glyph("全屏",1278,56,12,Steel.PAPER)
	var is_story=choice==Route.SURVIVAL
	var saved=has_save and is_story
	var heading="回到北岸" if saved else Route.HEADINGS[choice]
	var notes=["继续上次的生存进度。","按 F5 保存，按 F9 读取手动存档。"] if saved else Route.NOTES[choice]
	Steel.line(self,459,509,26,Steel.PAPER,2)
	Steel.line(self,702,509,604,Steel.LINE)
	glyph(("%02d   /   10     "%(choice+1))+("独立存档" if is_story else "自由体验  ·  不存档"),502,515,12,Steel.LIGHT)
	glyph(heading,457,590,48,Steel.SHADOW)
	glyph(heading,455,588,48,Steel.PAPER)
	glyph(notes[0],457,637,24,Steel.PAPER)
	glyph(notes[1],457,674,24,Steel.PAPER)
	glyph("↑ ↓   选择          Enter   进入          Esc   退出",458,716,12,Steel.LIGHT)
	Steel.rail(self,GALLERY,hover==-5,true)
	glyph("靶场与镜子",1063,603,24,Steel.INK if hover==-5 else Steel.PAPER)
	Steel.shortcut(self,"F6",Rect2(1242,583,38,24),hover==-5)
	var hot=hover==-3
	Steel.panel(self,ACTION,Steel.SILVER,not loading,Color.WHITE if hot else Color("e7e7e7"))
	var label=("继续生存" if saved else "开始生存") if is_story else "进入场景"
	glyph(label,1063,689,24,Steel.INK)
	Steel.line(self,1222,661,1,Color("151821a9"),39)
	var n=4 if hot else 0
	draw_line(Vector2(1245+n,681),Vector2(1274+n,681),Steel.INK,3)
	draw_line(Vector2(1262+n,670),Vector2(1274+n,681),Steel.INK,3)
	draw_line(Vector2(1262+n,692),Vector2(1274+n,681),Steel.INK,3)
	if message:glyph(message,457,472,24,Steel.PAPER)

func hit(pt):
	if GALLERY.has_point(pt):return -5
	if OPTIONS.has_point(pt):return -4
	if ACTION.has_point(pt):return -3
	if EXIT.has_point(pt):return -2
	for i in Route.PLACES.size():
		if row(i).has_point(pt):return i
	return -1

func select_row(i):
	choice=posmod(i,Route.PLACES.size())
	message=""
	get_photo()
	queue_redraw()

func enter(room=false):
	if loading:return
	loading=true
	var tree=get_tree()
	var root=tree.root
	var cover=preload("res://demo_loading.gd").new()
	cover.gallery=room
	var plate=photos.get(choice)
	if room:
		var photo=Image.new()
		if photo.load_png_from_buffer(FileAccess.get_file_as_bytes("res://finishes/field_room.png"))==OK:plate=ImageTexture.create_from_image(photo)
	cover.begin(root,choice,plate,not room and has_save and choice==Route.SURVIVAL)
	Engine.set_meta(Route.KEY,7 if room else choice)
	await cover.stage(0)
	if not root.has_meta(Route.PACKED):
		# Load the larger script dependencies between frames. Loading the
		# entire script tree on a worker leaves a RefCounted at shutdown
		# with the 4.8 Windows build. Retain them until the scene loads.
		var units=[]
		for module in ["district","journal","street_actions","motor_pool","encounter","coast_region","field_review"]:
			units.append(load("res://"+module+".gd"))
			await tree.process_frame
		var scene=load(Route.GAME)
		if scene is PackedScene:root.set_meta(Route.PACKED,scene)
	var scene_to_load=load("res://range_room.tscn") if room else root.get_meta(Route.PACKED,null)
	if not scene_to_load or tree.change_scene_to_packed(scene_to_load)!=OK:
		cover.finish()
		loading=false
		message="未能载入场景，请确认游戏包已完整解压"
		queue_redraw()

func _input(e):
	if transitioning or loading:return
	if settings.consume(e):
		get_viewport().set_input_as_handled();return
	if e is InputEventMouseMotion:
		var key=hit(e.position)
		if key!=hover:
			hover=key
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if key!=-1 else Control.CURSOR_ARROW
			if key>=0:select_row(key)
			else:queue_redraw()
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP:select_row(choice-1)
			MOUSE_BUTTON_WHEEL_DOWN:select_row(choice+1)
			MOUSE_BUTTON_LEFT:
				var key=hit(e.position)
				if key==-5:enter(true)
				elif key==-4:settings.open()
				elif key==-2:get_tree().quit()
				elif key>=0 or key==-3:
					if key>=0:select_row(key)
					enter()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_UP,KEY_W:select_row(choice-1)
			KEY_DOWN,KEY_S:select_row(choice+1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:enter()
			KEY_ESCAPE:get_tree().quit()
			KEY_F6:enter(true)
			KEY_F8:settings.open()
			KEY_F11:Pref.fullscreen()
			_:
				if e.keycode>=KEY_0 and e.keycode<=KEY_9:select_row(e.keycode-KEY_1)
		get_viewport().set_input_as_handled()
