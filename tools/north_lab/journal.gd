extends CanvasLayer
const Pixel = preload("res://pixel.gd")
const BONE="eeeae1"
const DIM="c0beb9"
const AMBER="e7c290"
const SEA="a3ceae"
const INK="17181ad7"
const WIDTH=1366
var game
var bag:Control
var hud:Control
var prompt:Label
var msg:Label
var tips:Label
var title:Label
var ghost:Label
var pause:Control
var pause_msg:Label
var nearby:Control
var objectives:Control
var near_button:Control
var task_button:Control
var task_on=false
var blank:Label
var flags=[]
var cells={}
var labels={}
var thumbs={}
var images={}
var overlays={}
var captions=[]
var quick=[]
var radar
var footing
var summary_panel
var plates=[]
var hovering=""
var dragging=""
var start_at:Vector2
var rotating=false
var mannequin:Node3D
var room:SubViewport
var spin=-.15
var turn:TextureRect
var sections=[]
var pause_keys=[]
var outfit=""
var clothes=[]
var help:Label
var badge:Label
var atlas=preload("res://atlas.gd").new()
var cut_target=""
var buttons={}
var source=""
var health:Label
var almanac:Label
var pack_readout:Label
var pack_timing:Label
var pack_ticks=[]
func rect(parent,x,y,w,h,c):
	var r=ColorRect.new()
	parent.add_child(r);r.position=Vector2(x,y);r.size=Vector2(w,h);r.color=Color(c)
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r
func txt(parent,s,x,y,w,h,size:=Pixel.BODY,c:=BONE,center:=false):
	var t=Label.new()
	parent.add_child(t);t.position=Vector2(x,y);t.size=Vector2(w,h);t.text=s
	t.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	t.add_theme_font_override("font",Pixel.face())
	t.add_theme_font_size_override("font_size",size)
	t.add_theme_color_override("font_color",Color(c))
	t.add_theme_color_override("font_shadow_color",Color("090b0f88"))
	t.add_theme_constant_override("line_spacing",6)
	t.add_theme_constant_override("shadow_offset_y",1)
	t.add_theme_constant_override("shadow_offset_x",0)
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return t
func surface(parent):
	var ctrl=Control.new();parent.add_child(ctrl);ctrl.size=Vector2(1366,768);ctrl.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return ctrl
func picture(parent,img,x,y,w,h,stretch=false):
	var r=TextureRect.new();r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(r);r.texture=img
	r.position=Vector2(x,y);r.size=Vector2(w,h)
	r.stretch_mode=TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r
func tex(name):
	if not images.has(name):
		var file="res://portraits/"+name+".png"
		if not FileAccess.file_exists(file):file="res://art/"+name+".png"
		if not FileAccess.file_exists(file):return null
		images[name]=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(file)))
	return images[name]
func section(name,region):
	var a=AtlasTexture.new();a.atlas=tex("Skin05-"+name);a.region=region
	return a
func bar(parent,s,x,y,w,bright=true):
	var r=rect(parent,x,y,w,33,"b1afacc1" if bright else "111114d5")
	var art=picture(r,section("Cropped_Inventory",Rect2(128,13,143,15)),0,0,w,33,true)
	art.modulate.a=.21 if bright else .51
	txt(r,s,0,0,w,33,Pixel.TITLE,"111317" if bright else BONE,true)
	return r
func popup(parent,x,y,w,h):
	var r=rect(parent,x,y,w,h,"12161bd6")
	var im=picture(r,tex("Skin05-Cropped_Text-Block"),0,0,w,h,true);im.modulate.a=.68
	return r
func outline(l):
	l.add_theme_constant_override("outline_size",2);l.add_theme_color_override("font_outline_color",Color("111518b0"))
func setup(g):
	game=g
	add_child(atlas);atlas.game=g;atlas.size=Vector2(1366,768);atlas.hide();atlas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud=surface(self)
	rect(hud,681,382,4,4,BONE)
	radar=preload("res://radar.gd").new()
	hud.add_child(radar)
	radar.setup(game)
	footing=txt(hud,"",39,560,264,28,Pixel.BODY,"cee8ef")
	outline(footing)
	prompt=txt(hud,"",183,490,1000,44,Pixel.TITLE,BONE,true);outline(prompt)
	msg=txt(hud,"",179,594,1008,40,Pixel.TITLE,AMBER,true);outline(msg)
	help=txt(hud,"Tab   物品与任务      H   视角      Esc   菜单",358,648,650,31,Pixel.BODY,BONE,true);outline(help)
	bag=surface(self);bag.hide()
	var shade=rect(bag,0,0,1366,768,"ffffff")
	var blur=ShaderMaterial.new();blur.shader=Shader.new()
	blur.shader.code="""shader_type canvas_item;
	uniform sampler2D back : hint_screen_texture,filter_linear_mipmap,repeat_disable;
	void fragment(){
		vec2 uv=SCREEN_UV;
		vec3 rgb=textureLod(back,uv,3.2).rgb;
		float v = 1.0-0.45*dot(uv-0.5,uv-0.5);
		COLOR=vec4((rgb*vec3(.71,.67,.69)+vec3(.044,.039,.046))*v,1.0);
	}"""
	shade.material=blur
	rect(bag,489,0,388,565,"2220262c")
	preview_stage()
	rect(bag,50,97,5,550,"141419a5")
	var load_panel=rect(bag,59,45,360,44,"151619cb")
	almanac=txt(rect(bag,59,12,360,30,"151619cb"),"",8,0,344,30,Pixel.BODY,BONE,true)
	pack_readout=txt(load_panel,"",13,0,186,30,Pixel.BODY)
	pack_timing=txt(load_panel,"",175,0,170,30,Pixel.BODY,DIM)
	pack_timing.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in 28:pack_ticks.append(rect(load_panel,13+i*12,31,10,4,"5d5c59"))
	near_button=bar(bag,"附 近",59,97,240)
	task_button=bar(bag,"任 务",300,97,119)
	nearby=surface(bag);objectives=surface(bag);objectives.hide()
	blank=txt(rect(nearby,59,131,360,44,"17171985"),"附近没有可拿取的物品",0,0,360,44,Pixel.BODY,DIM,true)
	for i in 7:add_cell(nearby,"near"+str(i),59,131+i*48,360,47,"")
	rect(objectives,59,131,360,357,"1c1c1fc9")
	for i in 7:flags.append(txt(objectives,"",80,146+i*36,323,36,Pixel.TITLE))
	txt(objectives,"木柜在店内后墙。找空容器，到店外\n右侧的压水井取水。",80,405,320,66,Pixel.BODY,DIM)
	title=txt(bag,"",490,469,386,36,Pixel.BODY,BONE,true);outline(title)
	bar(bag,"手 持",499,519,368)
	add_cell(bag,"grip",499,553,368,118,"拖入手中")
	bar(bag,"装 备",925,24,378)
	for j in 10:
		var key=["head","face","hands","belt","feet","top","legs","pack","back1","back2"][j]
		add_cell(bag,key,925+j%5*76,58+floori(j/5.)*73,74,72,["头部","面部","手套","照明","鞋子","上衣","裤子","背包","背枪 1","背枪 2"][j])
		var stencil=picture(cells[key],tex("thumb_"+["watchcap","GasMask","mitts","Flashlight","sneakers","fold_red","fold_pants","ruck","sling1","sling2"][j]),16,4,42,42)
		stencil.modulate=Color(.59,.59,.59,.37);overlays[key]=stencil
	for i in 3:
		var top=209+136*i
		var section_bar=bar(bag,"",925,top,378,false)
		captions.append(txt(section_bar,"",0,0,378,33,Pixel.TITLE,BONE,true))
		var fold=txt(section_bar,"-",339,0,38,33,Pixel.TITLE,BONE,true)
		var group=surface(bag);sections.append([section_bar,group,fold])
		for j in (18 if i==2 else 12):add_cell(group,"p"+str(i*12+j),925+(j%6)*63,top+34+floori(j/6.)*49,62,48,"")
	badge=txt(rect(bag,925,665,378,32,"18191aa9"),"",0,0,378,32,Pixel.BODY,DIM,true)
	health=txt(rect(bag,925,698,378,34,"18191aa9"),"",0,0,378,34,Pixel.BODY,BONE,true)
	for data in [["gauze","白色绷带",0],["mitt","布手套",1],["wrap","裹脚布",2],["wring","拧干衣物",0],["crop","剪短发",0],["beard","修短胡须",1],["shave","刮净胡须",2],["tinder","放入短枝",3],["log","加木材",4],["bark","加树皮",5],["light","点燃 / 熄灭",6]]:
		var col=data[2]
		var b=rect(bag,59+((col-3)*91 if col>=3 else col*121),560 if col>=3 else 508,89 if col>=3 else 117,38,"534c3df2")
		txt(b,data[1],0,0,b.size.x,38,Pixel.BODY,BONE,true)
		buttons[data[0]]=b
	tips=txt(bag,"",62,617,402,63,Pixel.BODY,BONE)
	outline(tips)
	# The lower strip remains in exactly the same place in and out of inventory.
	for i in 5:
		var x=538+i*59
		add_cell(bag,"q"+str(i),x,689,57,57,str(i+1))
		var plate=rect(hud,x,689,57,57,"1b1d2088")
		picture(plate,section("Cropped_Inventory",Rect2(130,81,136,23)),0,0,57,57,true).modulate.a=.37
		var icon=picture(plate,null,5,5,47,47)
		txt(plate,str(i+1),4,2,20,15,Pixel.BODY)
		quick.append(icon);plates.append(plate)
	summary_panel=preload("res://radar.gd").new()
	bag.add_child(summary_panel)
	summary_panel.setup(game,true)
	ghost=txt(bag,"",0,0,164,36,Pixel.BODY,AMBER,true);outline(ghost);ghost.hide()
	pause=surface(self);pause.hide()
	rect(pause,0,0,1366,768,"0d1015a5")
	var sheet=popup(pause,333,145,700,478)
	txt(sheet,"TISHINA     /    暂 停",46,30,550,48,Pixel.TITLE)
	var keymap = [
		["移动","WASD"],["冲刺","Shift"],["慢走","Ctrl"],["跳 / 爬","空格"],["装 / 卸","R"],
		["蹲 / 趴","C / X"],["探头","Q / E"],["环顾","Alt"],["视角","H / V"],["全屏","F11"],
		["交互","F"],["背包","Tab"],["快捷栏","1-5"],["换手持","滚轮"],["收武器","Z"],
		["丢弃","G"],["手电","L"],["地图","M"],["近看","O"],["昼夜","N"]
	]
	for i in keymap.size():
		var x=294 if i<10 else 497
		var y=65+30*(i if i<10 else i-10)
		txt(sheet,keymap[i][0],x,y,90,30,Pixel.TITLE,DIM)
		txt(sheet,keymap[i][1],x+96,y,86,30,Pixel.TITLE)
	for i in 4:
		var b=bar(sheet,"",44,102+54*i,210,false)
		picture(b,section("Pause-Menu",Rect2(31,71,23,18)),9,6,27,21)
		txt(b,["继续    Esc","保存    F5","读取    F9","退出    Q"][i],48,0,159,33,Pixel.TITLE)
		pause_keys.append(b)
	pause_msg=txt(sheet,"",44,397,613,46,Pixel.BODY,AMBER)
	status()
func preview_stage():
	room=SubViewport.new();room.size=Vector2i(502,700);room.own_world_3d=true
	room.transparent_bg=true;room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(room)
	var camera=Camera3D.new();room.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.023
	camera.look_at_from_position(Vector3(0,1.187,4.),Vector3(0,.913,0))
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("d7dce6");camera.environment.ambient_light_energy=.77
	var lamp=DirectionalLight3D.new();room.add_child(lamp)
	lamp.rotation_degrees=Vector3(-34,-39,0);lamp.light_energy=1.19
	var rim=DirectionalLight3D.new();room.add_child(rim)
	rim.rotation_degrees=Vector3(-27,140,0);rim.light_energy=1.69;rim.light_color=Color("c5d7df")
	turn=picture(bag,room.get_texture(),510,11,346,482)
func avatar():
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var key=str([game.identity.style,game.female,game.slots,game.active,game.looks.profile(),game.guns.ammo])
	if mannequin and outfit==key:return
	outfit=key
	var camera=room.get_camera_3d()
	var factor=maxf(1.,game.identity.factor())
	camera.size=2.05*factor
	camera.position.y=1.187+.91*(factor-1.)
	if mannequin:mannequin.free()
	mannequin=game.actor.duplicate(7)
	room.add_child(mannequin);mannequin.show()
	mannequin.rotation.y=spin
	if game.active in game.guns.GUNS or game.play.long_item() or game.active=="knife":
		var socket=mannequin.get_node(game.actor.get_path_to(game.sock))
		var held_prop=socket.get_child(0)
		var skeleton=mannequin.get_node(game.actor.get_path_to(game.rig))
		for modifier in skeleton.get_children():
			if modifier is SkeletonModifier3D and modifier.name!="Stature":modifier.free()
		var solve=preload("res://grip.gd").new()
		solve.bind(game,skeleton,false)
		solve.preview(game,held_prop)
	var anim=mannequin.find_children("*","AnimationPlayer",true,false)[0]
	anim.speed_scale=.62;anim.play("carry_long" if game.play.long_item() else "present" if game.active else "idle",0.);anim.advance(0.)
func add_cell(parent,slot,x,y,w,h,caption):
	var c=rect(parent,x,y,w,h,"20232696")
	var bg=picture(c,section("Cropped_Inventory",Rect2(128,34,145,16)),0,0,w,h,true);bg.modulate.a=.27
	cells[slot]=c
	c.clip_contents=true
	var near_slot=slot.begins_with("near")
	var equip=slot in game.kit.WORN
	var size_=minf(w,h)-4
	if equip:size_=42
	var icon=picture(c,null,12 if near_slot else w*.5-size_*.5,4,size_,size_)
	thumbs[slot]=icon
	var prefix=txt(c,caption,0,h-29,w,25,Pixel.BODY,DIM,true)
	if slot.begins_with("q"):
		prefix.position=Vector2(3,0);prefix.size=Vector2(12,17)
	if slot=="grip":
		prefix.position.y=41
		icon.position=Vector2(17,8);icon.size=Vector2(101,101)
	var body=txt(c,"",73,0,w-79 if near_slot else w,h,Pixel.TITLE)
	if slot=="grip":body.position=Vector2(125,0);body.size=Vector2(239,h)
	labels[slot]=[prefix,body]
func uid(slot):
	if slot=="grip":return game.active
	if slot.begins_with("near"):
		var around=[]
		for id in game.WORLD:
			if game.near(id):around.append(id)
		return around[int(slot.substr(4))] if around.size()>int(slot.substr(4)) else ""
	if slot.begins_with("q"):return game.quick[int(slot.substr(1))]
	var r=game.slots.find_key(slot)
	return r if r else ""
func icon_for(id):
	return tex("thumb_"+game.WORLD[id][1]) if id else null
func show_tasks(on):
	task_on=on;objectives.visible=on;nearby.visible=not on
	near_button.color=Color("48484abb" if on else "bcbabada")
	task_button.color=Color("bcbabada" if on else "48484abb")
	near_button.get_child(1).add_theme_color_override("font_color",Color(BONE if on else "131518"))
	task_button.get_child(1).add_theme_color_override("font_color",Color("131518" if on else BONE))
func redraw_bag():
	var gear=game.burden
	gear.update(game)
	pack_readout.text="%s   /   %.1f kg"%[gear.caption(),gear.mass]
	pack_timing.text="满体力冲刺  %.1f 秒"%gear.budget()
	for i in pack_ticks.size():
		var tint=SEA if i<12 else AMBER if i<24 else "e1856e"
		pack_ticks[i].color=Color(tint if gear.mass>i else "494847")
	show_tasks(task_on)
	var counts=[0,0,0]
	var visible_items=0
	for key in cells:
		var id=uid(key)
		var label=game.label(id) if id else ""
		var nearby_cell=key.begins_with("near")
		var filled=id!=""
		if key.begins_with("p") and key!="pack" and filled:counts[mini(2,int(key.substr(1))/12)]+=1
		if nearby_cell:
			cells[key].visible=filled
			if filled:visible_items+=1
		if key=="grip":labels[key][0].visible=not filled
		if key in overlays:overlays[key].visible=not filled
		thumbs[key].texture=icon_for(id)
		labels[key][1].text=label if nearby_cell or key=="grip" else ""
		cells[key].color=Color("555354c1" if filled or key=="grip" or key in overlays else "1a191cc2")
	blank.get_parent().visible=visible_items==0
	for i in 7:
		flags[i].text=("●   " if game.goals[i] else "○   ")+["进入商店","取一份补给","戴上防寒手套","打开一罐食物","吃一份食物","到井边取水","喝水"][i]
		flags[i].add_theme_color_override("font_color",Color(SEA if game.goals[i] else BONE))
	title.text=(game.identity.display_name(game.identity.style.id) if game.identity.fitted else "米拉" if game.female else "伊利亚")+"   /   拖动人物旋转"
	badge.text="长树枝   "+str(game.wild.long_wood)+"      短枝   "+str(game.wild.twigs)+"      树皮   "+str(game.wild.bark)
	for i in 3:
		var id=game.kit.equipped(game.kit.GROUPS[i])
		sections[i][0].visible=id!=""
		sections[i][1].visible=id!="" and sections[i][2].text=="-"
		if id:captions[i].text=game.label(id)+"  [ "+str(counts[i])+" / "+str(game.kit.bins(i).size())+" ]"
	badge.text+="      木材   "+str(game.kit.count("log"))
	var shoe=game.kit.equipped("feet")
	health.text="体温 %.1f ℃     %s     鞋子 %s"%[game.kit.temperature,game.kit.STATES[game.kit.wettest()],str(int(game.kit.soles[shoe]))+"%" if shoe else "无"]
	var protection="火边" if game.life.warm() else "屋内" if game.inside() or game.life.enclosed() else "遮蔽" if game.kit.shelter else "雪中" if game.kit.snowing() else "雨中" if game.kit.raining else "室外"
	var clock=game.zone.shift
	var inside=game.inside() or game.life.enclosed()
	var road="结冰" if clock.ice>=.15 else "路湿" if clock.wetness>.42 else "路干"
	if clock.snow_depth>.01:road+="  雪深 %d cm"%roundi(clock.snow_depth*100.)
	almanac.text="%s %d 日   %s   %s  %d ℃   %s"%[clock.season_name(),clock.day%7+1,clock.clock_text(),clock.weather_name(game.kit.raining),roundi(clock.air),road]
	health.text=protection+(" %d ℃"%roundi(game.kit.ambient(true)) if inside else "")+"    "+health.text
	health.add_theme_color_override("font_color",Color("e8ad76" if game.kit.temperature<35. or game.kit.temperature>37.7 else BONE))
	if cut_target!=game.active:cut_target=""
	for k in buttons:
		if k in ["gauze","mitt","wrap"]:buttons[k].visible=cut_target!=""
		elif k in ["crop","beard","shave"]:buttons[k].visible=cut_target=="" and game.active in game.looks.GROOM_TOOLS and game.owns(game.active)
		elif k=="wring":buttons[k].visible=cut_target=="" and game.active in game.kit.wet and game.kit.stage(game.active)>0
		else:buttons[k].visible=game.life.nearby()>=0 or game.wild.near_camp() or game.wild.twigs>=2
	tips.text="拖放物品  ·  双击使用  ·  双击长木棍折枝\n1–5 或滚轮切换手持    G 丢弃    F 交互"
	var stove=game.life.nearby()
	if stove>=0:
		var s=game.life.stoves[stove]
		tips.text=("炉火燃烧中    剩余 %d 秒"%ceili(s.f) if s.on else "点燃炉子    放入短枝 → 加木材或树皮 → 点燃")
		tips.text+="\n引火枝  %s    燃料  %s    火源  %s"%["已放入" if s.kind else "未放入","已放入" if s.loaded else "未放入","就绪" if game.life.has_lighter() or (game.wild.twigs>0 and game.wild.bark>0) else "缺少"]
	if cut_target:tips.text="选择一件制品，制作将消耗手持衣物"
	if game.inspection:avatar()
func status():
	hud.visible=not game.play.atlas and not game.inspection and not game.frozen
	pause.visible=game.frozen
	pause_msg.text=game.note if game.note_time>0 else "12 号商店    /    站前街"
	help.visible=game.frames<440 and not game.portrait
	radar.visible=not game.portrait
	footing.text=game.terrain.trail.prompt if radar.visible else ""
	if hud.visible:radar.refresh()
	if radar.visible and not footing.text and game.encounter.is_inside_tree() and game.pawn.is_on_floor() and game.pawn.velocity.slide(Vector3.UP).length()>.17:
		footing.text="脚步   %.1f m"%game.encounter.foot_radius()
	if game.inspection:summary_panel.refresh()
	var show_quick=game.quick.count("")<5 and not game.portrait
	for i in 5:
		plates[i].visible=show_quick
		quick[i].texture=icon_for(game.quick[i])
		plates[i].color=Color("a28a57ad" if game.active and game.quick[i]==game.active else "1b1d2088")
	msg.text=game.note if game.note_time>0 else ""
	prompt.text=game.prompts
func at(point):
	for key in cells:
		if cells[key].is_visible_in_tree() and cells[key].get_global_rect().has_point(point):return key
	return ""
func clear_drag():
	dragging="";rotating=false
	ghost.hide()
func _input(e):
	if not game or game.creator.visible:return
	var left=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	if game.frozen:
		if e is InputEventMouseMotion or left:
			for i in pause_keys.size():
				var hot=pause_keys[i].get_global_rect().has_point(e.position)
				pause_keys[i].color=Color("706557" if hot else "101318aa")
				if hot and left and e.pressed:game.pause_action([KEY_ESCAPE,KEY_F5,KEY_F9,KEY_Q][i])
		return
	if not game.inspection:return
	if e is InputEventMouseMotion:
		if rotating and not dragging:
			spin+=e.relative.x*.012;mannequin.rotation.y=spin;return
		var hover=at(e.position)
		if dragging:
			ghost.position=e.position+Vector2(8,-40);ghost.show()
			for key in cells:
				var valid=game.fits(dragging,key) or (key.begins_with("q") and game.slots[dragging]!="world")
				cells[key].color=Color(("769e7e" if valid else "995443") if key==hover else ("516d5f99" if valid else "202025aa"))
		elif hover!=hovering:
			hovering=hover;redraw_bag()
			if hover!="":
				cells[hover].color=Color("818a8ac0")
				var id=uid(hover)
				if id:tips.text=game.label(id)+("   "+game.kit.STATES[game.kit.stage(id)] if id in game.kit.wet else "")+"    %.2f kg"%game.burden.weigh(game,id)+"\n拖动分配  ·  双击使用  ·  右键查看"
	if e is InputEventKey and e.keycode==KEY_ESCAPE and dragging:
		clear_drag();redraw_bag();get_viewport().set_input_as_handled()
	if not e is InputEventMouseButton:return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		var key=at(e.position)
		if e.pressed and not dragging and key!="" and uid(key)!="":game.preview(uid(key))
		clear_drag();redraw_bag();return
	if not left:return
	var to=at(e.position)
	if e.pressed:
		for k in buttons:
			if buttons[k].visible and buttons[k].get_global_rect().has_point(e.position):
				if k=="wring":game.kit.wring()
				elif k in ["gauze","mitt","wrap"]:game.kit.cut(cut_target,k)
				elif k in ["crop","beard","shave"]:
					game.looks.groom(k);redraw_bag();tips.text=game.note
				else:
					game.life.fire_action(k);redraw_bag();tips.text=game.note
				return
		if near_button.get_global_rect().has_point(e.position):show_tasks(false);return
		if task_button.get_global_rect().has_point(e.position):show_tasks(true);return
		for group in sections:
			if group[0].get_global_rect().has_point(e.position):
				group[1].visible=not group[1].visible;group[2].text="-" if group[1].visible else "+";return
		if turn.get_global_rect().has_point(e.position):rotating=true;return
		if to=="" or uid(to)=="":return
		if e.double_click:
			clear_drag();game.use(uid(to));return
		source=to;dragging=uid(to);ghost.text=game.label(dragging);start_at=e.position
	else:
		rotating=false
		if dragging:
			var id=dragging;clear_drag();redraw_bag()
			if e.position.distance_to(start_at)<=5:return
			if to!="" and game.kit.combine(id,uid(to)):return
			if not game.move_item(id,to):tips.text="容量不足或位置不合适，物品保留在原处。"
			elif source=="grip" and to!="grip" and not to.begins_with("q"):game.active="";game.refresh()
