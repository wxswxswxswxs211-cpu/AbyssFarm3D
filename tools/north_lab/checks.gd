extends RefCounted
var count=0
var errors=0
var g
func check(ok,label):
	count+=1
	if not ok:errors+=1
	print("PASS  " if ok else "FAIL  ",label)
func wait_frames(n):
	for i in n:await g.get_tree().physics_frame
# A loaded machine can run several physics ticks before one Skeleton3D
# modifier pass. Only use this for assertions on the displayed pose.
func wait_pose():
	await g.get_tree().process_frame
	await g.get_tree().process_frame
func snap(name):
	for j in 6:await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img=g.get_viewport().get_texture().get_image()
	var album=OS.get_environment("NORTH_QA_PROOF")
	if album.is_empty():album=ProjectSettings.globalize_path("res://proof")
	if DirAccess.make_dir_recursive_absolute(album)!=OK or img.save_jpg(album.path_join(name+".jpg"),.94)!=OK:
		check(false,"cannot save "+name)
		return
	print("PHOTO ",name)
func aim(from,to):
	g.cam.position=from;g.cam.look_at(to,Vector3.UP)
func head(pos,heading,tilt):
	g.pawn.position=pos;g.yaw=heading;g.pitch=tilt
	g.pawn.rotation.y=heading;g.camera_tick(1.)
func drag(source,dest):
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
	mouse.position=g.ui.cells[source].get_global_rect().get_center()
	g.ui._input(mouse)
	var motion=InputEventMouseMotion.new()
	motion.position=g.ui.cells[dest].get_global_rect().get_center()
	g.ui._input(motion)
	mouse.position=motion.position;mouse.pressed=false
	g.ui._input(mouse)
func finish():
	g.silence_for_exit()
	await g.get_tree().create_timer(.21).timeout
	g.get_tree().quit(1 if errors else 0)
func run(owner):
	check(owner.portrait_stage==null,"no character preview in game")
	g=owner
	await wait_frames(4)
	print("LOAD ",g.zone.cache.size()," bounds ",g.zone.bounds(g.actor)," animation ",g.anim.get_animation_list())
	head(g.START,0,-.108);g.ui.status()
	var face=g.ui.title.get_theme_font("font")
	var family=preload("res://pixel.gd")
	check(face==family.face() and face is FontVariation and face.fallbacks.size()==1,"common overlay type with an embedded Han face")
	for item in [face,face.fallbacks[0]]:
		var source=item.base_font
		check(source is FontFile and source.data.size()>0 and source.antialiasing==TextServer.FONT_ANTIALIASING_GRAY and not source.allow_system_fallback,"antialiased local font "+source.get_font_name())
	var missing=""
	var supported=face.get_supported_chars()
	for c in "急救包药瓶剪刀塑料打火机翻盖开罐器饮玻璃水壶毛线帽肉头蔬菜旅行防毒面罩寒手套旧电筒沿着门牌进店，找桌上的两食物收起了·满空密封。后墙木柜里可能有还没去已经腐烂按住双击丢弃这份果实当前生命选到商外右侧压井需要一个容子或站在杆地取品超出范围背再次使用即装喝完以吃掉饱腹爬废车移动下来被挡退步关集树皮长枝拿添柴点熄灭秒换人发型五官返回中查看断拾存档失败审核度保尚无不整恢复短齐肩束切雾蓝袖陶红苔绿裤颌眉眼鼻形先修和胡苹梨西梅李鲜干×折成段靠近灌堆放旁建立根请户平坦燃身走ПРОДУКТЫ与任务视角单附内持拖入备部照明北岸暂停奔跑跳跃格交互聚焦键快捷栏昼夜滤镜继续读●○补给戴边米拉伊利亚旋转衣握游戏号街体力分配位置法留原处ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-+/[]":
		if supported.find(c)==-1:missing+=c
	check(missing.is_empty(),"embedded glyphs: CJK, Latin, digits, Cyrillic and marks "+missing)
	var grid_ok=true
	for t in g.ui.find_children("*","Label",true,false):
		var sz=t.get_theme_font_size("font_size")
		if t.get_theme_font("font")!=family.face(sz) or sz not in [family.BODY,family.TITLE]:
			print("TYPE SCALE ",t.get_path()," size ",sz," expected ",family.BODY,"/",family.TITLE)
			grid_ok=false
	check(grid_ok,"UI shares body and heading type scales")
	var panel=g.ui.condition
	var base=g.ui.atlas.plan
	check(base.blocks.size()==12 and base.trees.size()>100 and base is RefCounted,"only the paper keeps street geometry")
	var clear_corner=true
	for text in g.ui.hud.find_children("*","Label",true,false):
		if text.is_visible_in_tree() and text.position.y<150:clear_corner=false
	check(clear_corner and not g.ui.plates[0].is_visible_in_tree(),"clear upper HUD and hidden empty quick slots")
	check(not g.ui.atlas.visible and not g.pref.has("radar") and panel.size.y<=72,"no automatic street map or preference")
	g.yaw=PI*.5;g.ui.status()
	check(not g.ui.atlas.visible and panel.values[0]==g.hp,"turn without opening the paper")
	head(Vector3(1.7,0,1.35),0,-.44);g.ui.status()
	check(not g.ui.atlas.visible and g.ui.atlas.here().is_equal_approx(Vector2(1.7,1.35)),"paper can locate a room only when requested")
	head(g.START,0,-.108);g.ui.status()
	check(not g.ui.atlas.visible and panel.values==[g.hp,int(g.energy),g.hydration,g.food],"outdoor live meters, no map")
	if OS.get_cmdline_user_args().has("--winter"):
		await winter_photos()
		await finish()
		return
	if OS.get_cmdline_user_args().has("--shots"):
		await preload("res://icons.gd").new().bake(g)
		g.frames=500;g.ui.status()
		await snap("street")
		head(Vector3(-3.4,0,12.05),-.84,-.124);g.ui.status()
		await snap("turn")
		head(g.START,0,-.108);g.ui.status()
		g.frozen=true;g.ui.status();await snap("pause");g.frozen=false;g.ui.status()
		g.ui.hud.hide()
		g.pawn.position=Vector3(1.,0,6.64);g.pawn.rotation.y=PI-.49
		aim(Vector3(1.69,1.33,9.54),Vector3(1.,.973,6.64))
		await snap("ilya")
		g.female=true;g.actor_change()
		g.anim.play("run");g.anim.seek(.187,true);g.anim.pause()
		await snap("mira")
		g.zone.daylight(true)
		g.zone.door_goal=true;g.zone.slide(1.,g.pawn.position)
		aim(Vector3(4.7,1.43,10),Vector3(1.67,1.65,3.6))
		await snap("night")
		g.zone.daylight(false)
		g.first=true
		head(Vector3(1.7,0,2.76),.51,-.264)
		await snap("inside")
		head(Vector3(1.7,0,1.351),0,-.44)
		g.ui.hud.show()
		g.prompts="F    拿取    肉罐头";g.ui.status()
		await snap("loot")
		await g.bag_preview()
		await snap("bag")
		g.ui.spin=PI;g.ui.mannequin.rotation.y=PI
		await snap("spin")
		g.ui.spin=PI*.5;g.ui.mannequin.rotation.y=g.ui.spin;await snap("hat")
		g.ui.show_tasks(true);await snap("tasks");g.ui.show_tasks(false)
		g.toggle_bag();g.ui.hud.hide()
		g.active="";g.slots.glass="world";g.slots.cap="world";g.refresh()
		g.opened.can_a=true;g.eat("can_a");g.elapsed=.96;g.camera_tick(.1)
		await snap("hand")
		g.cancel();g.first=false;g.slots.can_b="p2";g.slots.opener="p1";g.eat("can_b")
		g.elapsed=1.47;g.pose(0);g.actor.show();g.hand_view.hide()
		aim(Vector3(2.45,1.483,.51),Vector3(1.7,1.348,1.32))
		await snap("opener")
		g.first=true;g.camera_tick(1.)
		await snap("hands")
		g.cancel();g.first=false
		head(g.zone.STAND,0,-.13);g.slots.pet="p13";g.chosen="pet";g.refill();g.timeline(1.56);g.pose(0)
		aim(Vector3(6.871,1.12,5.488),Vector3(5.285,.881,6.397));g.actor.show();g.hand_view.hide()
		await snap("well")
		g.first=true;g.camera_tick(1.)
		await snap("water")
		g.timeline(1.852);g.use("pet");g.timeline(1.053);g.camera_tick(1.)
		await snap("drink")
		g.cancel();g.hand_view.hide();g.actor.hide()
		aim(Vector3(-1.,1.524,7.84),Vector3(-6.,1.121,13.51))
		await snap("stop")
		g.zone.daylight(true);g.pawn.position=Vector3(3.3,0.,7.946)
		g.yaw=0.;g.wild.twigs=6
		for i in 3:g.wild.stack()
		g.slots.flip="p6";g.wild.spark();g.wild.update(.43)
		aim(Vector3(4.65,1.06,8.73),Vector3(3.24,.725,6.411))
		await snap("fire")
		g.zone.daylight(false);g.zone.cabinet_open=true;g.zone.life(.54,g.pawn.position)
		g.refresh();aim(Vector3(.695,1.35,-1.767),Vector3(.341,1.056,-3.114))
		await snap("cupboard")
		g.first=false;g.portrait=true;head(Vector3(1.7,0.,8.227),0,-.041)
		await snap("face")
		g.looks.profile().trim=132000.;g.looks.profile().age=132000.
		g.female=false;g.looks.profiles[0].trim=112000.;g.actor_change()
		head(Vector3(1.7,0.,8.227),0,-.077)
		await snap("beard")
		g.portrait=false;g.first=false;g.active="";g.slots.cap="head";g.refresh()
		head(Vector3(2.,0.,9.6),0.,-.145)
		g.play.map_toggle();g.ui.status();await snap("atlas");g.play.map_toggle()
		g.ui.hud.hide()
		for clip in ["low","prone","run","guard","climb","brace"]:
			if clip=="brace":g.kit.select("axe")
			g.anim.play(clip,0.);g.anim.seek(.29 if clip=="run" else .493,true);g.anim.pause()
			aim(Vector3(4.51,1.19,8.17),Vector3(2.,.85,9.6))
			await snap(clip)
		g.active="";g.refresh();g.first=true;g.play.guarding=true;g.camera_tick(.1);await snap("block")
		g.kit.select("axe");g.camera_tick(.1);await snap("handle")
		g.play.clear();g.active="";g.refresh();head(Vector3(1.71,0,.92),-PI*.5,-.46)
		g.wild.twigs=2
		g.life.fire_action("tinder");g.wild.bark=1;g.life.fire_action("bark");g.life.fire_action("light")
		await snap("stove")
		g.first=true;head(Vector3(-4.04,.01,10.4),0,-.34);g.zone.life(.8,g.pawn.position);await snap("dog")
		g.first=true
		g.ui.hud.show()
		head(g.life.homes[0]+Vector3(.05,0,5.34),0,-.16)
		g.prompts=g.action_hint(g.focused());g.ui.status()
		await snap("cabin_closed")
		press_key(KEY_F);g.timeline(.91);g.street.tick_doors(.98)
		g.prompts=g.action_hint(g.focused());g.ui.status()
		await snap("cabin_open")
		await finish()
		return
	check(g.zone.cache.size()>20,"model bank")
	check(g.zone.audio.size()==40 and g.zone.wind!=null and g.zone.score!=null,"audio")
	check(g.skin.mesh.get_aabb().size.y>1.7 and g.skin.mesh.get_aabb().size.y<1.85,"metre scale")
	for f in [false,true]:
		g.female=f;g.actor_change()
		for a in ["idle","walk","run","jump","reach","take","eat","drink","open_can","fill","present","snack","low","duck","crawl","prone","guard","punch","brace","swing","carry_long","climb"]:
			check(g.anim.has_animation(a) and g.anim.get_animation(a).length>.42,str(f)+" "+a)
	head(Vector3(2,0,5.46),0,-.22)
	await wait_frames(2)
	check(g.focused()=="door","select door exterior")
	check(not g.cast(Vector3(2,1,5.5),Vector3(2,1,3.2)).is_empty(),"closed door collision")
	g.interact();g.timeline(.23);g.timeline(.63)
	check(g.zone.door_goal,"open action")
	g.zone.slide(1.,g.pawn.position)
	await wait_frames(3)
	check(g.cast(Vector3(2,1,5.5),Vector3(2,1,3.2)).is_empty(),"open passage")
	for j in 60:
		await g.get_tree().physics_frame
		g.pawn.velocity=Vector3(0,-1,-2.8);g.pawn.move_and_slide()
	check(g.inside(),"walk through entrance")
	head(Vector3(2.25,0,3.04),PI,-.22)
	await wait_frames(2)
	check(g.focused()=="door","operate interior side")
	g.zone.door_goal=false
	check(not g.zone.slide(1.,Vector3(2,0,4.01)),"door obstruction")
	g.zone.slide(1.,g.pawn.position)
	await wait_frames(2)
	check(g.zone.angle==0.,"close from inside")
	head(Vector3(1.7,0,1.35),0,-.44)
	check(g.near("can_a") and g.near("can_b"),"both visible within reach")
	check(not g.move_item("can_a","hands"),"wrong equipment rejected")
	check(g.take("can_a") and not g.take("can_a"),"single pickup")
	check(g.drops.can_b.visible and not g.drops.can_a.visible,"leave other can")
	check(g.take("glove") and g.move_item("glove","hands"),"gloves slot")
	check(g.move_item("can_a","q2") and g.quick[2]=="can_a","bind hotbar")
	g.eat("can_a");check(g.lock=="" and g.food==54,"sealed food needs opener")
	head(Vector3(.397,0,-2.32),0,-.339);g.first=true;g.camera_tick(1.)
	await wait_frames(2)
	check(g.focused()=="cabinet" and not g.near("opener") and not g.drops.flask.visible,"closed cupboard hides supplies")
	g.interact();g.timeline(.6);g.zone.life(.511,g.pawn.position);g.refresh()
	check(g.near("opener") and g.drops.opener.visible,"expose shelf")
	g.inspection=true;g.ui.bag.show();g.ui.redraw_bag()
	drag("near1","p3");check(g.slots.opener=="p3","drag opener")
	drag("near1","p5");check(g.slots.flask=="p5","drag flask")
	drag("near1","head");check(g.cap.visible and g.slots.cap=="head","wear cap")
	drag("p5","grip");check(g.active=="flask" and g.slots.flask=="p5" and is_instance_valid(g.hand_prop),"hold in hand")
	drag("grip","p5");check(g.slots.flask=="p5" and not is_instance_valid(g.hand_prop),"stow from hand")
	g.ui.show_tasks(true);check(g.ui.objectives.visible and not g.ui.nearby.visible,"tasks page");g.ui.show_tasks(false)
	drag("p5","q3");check(g.quick[3]=="flask","drag to quick slot")
	g.inspection=false;g.ui.bag.hide()
	g.eat("can_a");g.timeline(.9);g.camera_tick(.1);g.cancel()
	check(not g.opened.can_a and g.held==null,"cancel opening")
	g.eat("can_a");g.timeline(1.85);g.camera_tick(.1);g.cancel()
	check(g.opened.can_a and g.slots.can_a=="p0" and g.food==54,"open only once")
	g.eat("can_a");g.timeline(.7);g.cancel()
	check(g.food==54 and g.slots.can_a=="p0","interrupt")
	g.eat("can_a");g.timeline(.84);g.first=true;g.camera_tick(.1);g.timeline(.44)
	g.first=false;g.camera_tick(.1);g.timeline(.32);g.timeline(.41)
	check(g.food==80 and g.slots.can_a=="used" and not "can_a" in g.quick,"consume once through view change")
	head(g.zone.STAND,0,-.28)
	await wait_frames(3)
	check(g.focused()=="well","pump prompt")
	check(g.refill(),"begin fill");g.timeline(1.32);g.camera_tick(.01)
	check(g.zone.water.visible and g.held!=null,"pumping stream")
	g.cancel()
	check(not g.loads.flask and not g.zone.water.visible,"cancel before filled")
	g.refill();g.timeline(2.9);g.cancel()
	check(g.loads.flask and not g.refill(),"one fill and cannot overfill")
	g.use("flask");g.timeline(1.27);g.cancel()
	check(g.loads.flask and g.hydration==41,"abort drink")
	g.use("flask");g.timeline(1.45);g.camera_tick(.1);g.timeline(.76)
	check(not g.loads.flask and g.hydration==73 and g.owns("flask"),"drink and retain flask")
	for v in ["pet","glass"]:
		g.slots[v]=g.bag_slot();g.use(v);g.refill();g.timeline(3.49)
		check(g.loads[v],"refill "+v)
	for id in g.WORLD:
		if g.owns(id):
			g.preview(id);g.camera_tick(.1);check(is_instance_valid(g.held) and g.carry==id,"inspect "+id);g.cancel()
	check(g.zone.sets.Grass.size()==6 and g.zone.sets.Stone.size()==4,"footstep set counts")
	check(g.zone.animals.size()==3 and g.zone.animals.all(func(a):return a.assigned_animation!=""),"animal clips")
	check(g.skin.mesh.get_blend_shape_count()>=4,"body morphs")
	var person=g.looks.profile()
	person.hair=2;person.shirt=2;person.face[1]=1.
	g.looks.dress();g.kit.garments();g.identity.update()
	check(person.shirt==2 and person.hair==2 and person.face[1]==1.,"wardrobe and profile")
	var appearance=g.looks.save_data()
	appearance.at-=86000.;g.looks.restore(appearance);g.looks.grow(.2)
	check(g.looks.profile().age>85999. and not g.looks.beard.visible,"offline hair growth")
	g.slots.scissors=g.bag_slot()
	var tool_before=g.active
	g.active="scissors"
	check(g.slots.cap=="head" and not g.looks.groom("crop") and g.looks.profile().hair==2,"headgear must come off before trimming")
	g.slots.cap=g.bag_slot();g.refresh()
	check(g.looks.groom("crop") and g.looks.profile().age==0 and g.looks.profile().hair==0,"haircut")
	g.slots.cap="head";g.active=tool_before;g.refresh()
	g.slots.kit=g.bag_slot();g.preview("kit");g.timeline(1.4)
	check(g.hp==80 and g.owns("kit"),"preview never consumes")
	g.use("kit");g.timeline(1.45);check(g.hp==100 and not g.owns("kit"),"medical supply")
	head(Vector3(7.62,0.,7.339),0,-.29);await wait_frames(2)
	check(g.near("fruit00") and g.near("fruit01"),"tree and ground fruit")
	check(g.wild.state("fruit11")==2 and g.wild.state("fruit21")==1,"rotten and dried")
	if g.take("fruit00"):
		g.use("fruit00");g.timeline(1.49)
	check(g.slots.fruit00=="used" and g.food==91,"fruit consumed")
	g.wild.update(156./g.wild.harvest_rate())
	check(g.slots.fruit00=="world" and g.drops.fruit00.visible,"fruit regrows")
	g.wild.gather("bush1");g.wild.split()
	check(g.wild.twigs==2 and g.wild.long_wood==0,"split long branch")
	head(Vector3(2.,0.,11.),0,-.39);await wait_frames(2)
	g.wild.stack()
	check(g.wild.twigs==0 and g.wild.fuel==90. and not g.wild.burning,"stack sticks")
	g.wild.spark();check(not g.wild.burning,"no ignition without supply")
	g.wild.gather("bark");g.wild.gather("bush0");g.wild.split();g.wild.spark()
	check(g.wild.burning and g.wild.twigs==1 and g.wild.bark==0,"kindling")
	g.wild.update(19.);g.wild.stack()
	check(is_equal_approx(g.wild.fuel,116.) and g.wild.fire.visible,"stoke and burn")
	g.wild.spark();g.slots.lighter=g.bag_slot();g.use("lighter")
	check(g.wild.burning,"lighter")
	g.store_game();g.slots.can_a="world";g.food=2;g.zone.angle=1.
	g.restore()
	check(g.food==91 and g.zone.angle==0. and g.slots.can_a=="used" and g.drops.can_b.visible and g.slots.glove=="hands","save round trip")
	check(g.loads.pet and g.loads.glass and g.hydration==73 and g.opened.can_a and g.zone.cabinet_open and g.cap.visible,"state restored")
	check(g.wild.burning and g.wild.fuel==116. and g.wild.camp.visible and g.hp==100 and g.looks.profile().hair==0,"outdoor save round trip")
	g.wild.update(122.)
	check(not g.wild.camp.visible and not g.wild.burning,"burnout")
	check(g.path_save()=="user://automated.json","isolation")
	g.running_tests=false
	var cmd=InputEventKey.new();cmd.keycode=KEY_TAB;cmd.pressed=true
	g._unhandled_input(cmd)
	await wait_frames(3);check(g.ui.bag.visible and g.inspection and g.ui.mannequin!=null,"live bag")
	check(not panel.is_visible_in_tree() and g.ui.summary_panel.is_visible_in_tree() and g.ui.summary_panel.values[0]==g.hp,"bag numeric vitals replace the short indicators")
	var button=InputEventMouseButton.new();button.pressed=true;button.button_index=MOUSE_BUTTON_LEFT;button.position=Vector2(700,274)
	g.ui._input(button)
	var turn=InputEventMouseMotion.new();turn.relative=Vector2(60,0)
	var prev=g.ui.spin;g.ui._input(turn);button.pressed=false;g.ui._input(button)
	check(g.ui.spin>prev,"rotate mannequin")
	g._unhandled_input(cmd);await wait_frames(4)
	check(not g.inspection and not g.ui.bag.visible,"close inventory")
	cmd.keycode=KEY_ESCAPE;g._unhandled_input(cmd)
	await wait_frames(2)
	check(g.ui.pause.visible,"pause menu")
	g.pause_action(KEY_ESCAPE);g.running_tests=true
	await survival_checks()
	await street_checks()
	await portrait_checks()
	await firearm_checks()
	await preload("res://range_ammo_checks.gd").new().run(self)
	await winter_checks()
	await range_checks()
	await movement_checks()
	await impact_checks()
	await stride_checks()
	await preload("res://wall_checks.gd").new().run(self)
	await preload("res://step_checks.gd").run(self)
	await preload("res://field_checks.gd").new().run(self)
	await preload("res://south_checks.gd").new().run(self)
	await preload("res://depot_checks.gd").new().run(self)
	await preload("res://outbreak_checks.gd").new().run(self)
	await preload("res://fever_checks.gd").new().run(self)
	await preload("res://yard_fight_checks.gd").new().run(self)
	await preload("res://housing_checks.gd").new().run(self)
	await preload("res://floor_map_checks.gd").new().run(self)
	await preload("res://upper_checks.gd").new().run(self)
	await preload("res://estate_checks.gd").new().run(self)
	preload("res://sky_checks.gd").new().run(self)
	await preload("res://season_checks.gd").new().run(self)
	await preload("res://trail_checks.gd").new().run(self)
	preload("res://winter_look_checks.gd").new().run(self)
	await preload("res://beacon_checks.gd").new().run(self)
	await preload("res://fog_checks.gd").new().run(self)
	await preload("res://station_checks.gd").new().run(self)
	await preload("res://service_checks.gd").new().run(self)
	print("RESULT ",count," checks, ",errors," failures")
	await finish()

func survival_checks():
	var kit=g.kit
	var play=g.play
	var life=g.life
	var room=g.ui
	var saved=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	var corrupt=saved.duplicate(true);corrupt.items.shirt="p12";corrupt.items.glove="p12"
	check(not play.load_state(corrupt),"reject duplicate slots")
	var legacy=saved.duplicate(true);legacy.version=3;legacy.items.flask="grip"
	for id in kit.storage:legacy.items.erase(id)
	check(play.load_state(legacy) and legacy.active=="flask" and legacy.items.flask.begins_with("p"),"v3 hand link migration")
	check(life.stoves.size()==12 and life.homes.size()==9,"nine original hearths, upstairs apartment, road hut and boiler station")
	check(kit.bins(2).is_empty(),"no phantom capacity")
	play.map_toggle();check(not play.atlas,"map denied before pickup")
	press_key(KEY_PAGEDOWN)
	check(not play.atlas and not room.atlas.visible and not room.atlas.region_page,"page down cannot bypass paper pickup")
	head(Vector3(1.48,0.,.91),0,-.49);await wait_frames(2)
	check(g.take("paper"),"map reachable")
	press_key(KEY_M)
	check(play.atlas and room.atlas.visible and not room.atlas.region_page,"paper opens on the street")
	check(not room.hud.visible,"paper suppresses field status and weapons on the opening frame")
	var chart=room.atlas
	var fixed_location=g.pawn.position
	var origin_site=chart.nearest()
	press_key(KEY_LEFT)
	check(chart.browse==posmod(origin_site-1,5) and not chart.region_page,"local map previous landmark")
	for n in 5:press_key(KEY_RIGHT)
	check(chart.browse==posmod(origin_site-1,5) and g.pawn.position==fixed_location,"five landmark pages never teleport the player")
	press_key(KEY_HOME)
	check(chart.browse==-1 and chart.here()==Vector2(fixed_location.x,fixed_location.z),"map returns to player with Home")
	press_key(KEY_PAGEDOWN)
	check(play.atlas and room.atlas.region_page,"regional insert is available after pickup")
	var regional_index=room.atlas.regional
	var old_site=regional_index.destination
	press_key(KEY_RIGHT)
	check(regional_index.destination==posmod(old_site+1,regional_index.SITES.size()),"select next regional destination")
	press_key(KEY_LEFT)
	check(regional_index.destination==old_site,"return to original regional destination")
	press_key(KEY_PAGEUP)
	check(play.atlas and not room.atlas.region_page,"return to local street page")
	press_key(KEY_PAGEDOWN)
	press_key(KEY_ESCAPE)
	check(not play.atlas and not room.atlas.visible and not room.atlas.region_page,"escape closes the regional page")
	check(room.hud.visible,"escape restores HUD on the closing frame")
	press_key(KEY_M)
	check(play.atlas and not room.atlas.region_page,"reopen at the street")
	press_key(KEY_M)
	check(not play.atlas and not room.atlas.visible,"M closes the street page")
	head(Vector3(-1.67,0.,1.32),0,-.91);await wait_frames(2)
	check(g.take("ruck") and g.move_item("ruck","pack") and kit.bins(2).size()==18 and kit.back[0].visible,"backpack changes capacity")
	check(g.take("cloth0") and g.take("cloth1") and g.take("cloth2"),"clothing on floor")
	var prior=g.slots.duplicate()
	for i in 24:g.slots["test"+str(i)]="p"+str(i)
	g.slots["testFull"]="p24"
	var full=g.slots.duplicate()
	check(not g.move_item("ruck","p25") and g.slots==full,"full bag refusal is atomic")
	g.slots=prior;g.move_item("cloth0","p24")
	check(g.move_item("ruck","p21") and g.slots.cloth0!="p24" and kit.bins(2).size()==0,"rehoming on unequip")
	g.move_item("ruck","pack")
	head(Vector3(-.46,0.,.069),0,-.46);await wait_frames(2)
	check(g.take("knife"),"knife reachable")
	var reached=true
	for gun in ["sling1","sling2"]:
		var pt=g.drops[gun].position
		head(Vector3(pt.x,pt.y-.979 if gun=="sling1" else 0.,pt.z-.852),PI,-.71)
		await wait_frames(2)
		reached=g.take(gun) and reached
	check(reached,"police and hunter long guns reachable")
	head(Vector3(-3.,0.,1.79),0,-.91)
	check(g.move_item("sling1","back1") and g.move_item("sling2","back2") and kit.back[1].visible and kit.back[2].visible,"both back attachments")
	kit.select("sling1");check(not kit.back[1].visible and g.slots.sling1=="back1","no visible duplicate of held gear")
	g.move_item("cloth0","q0");var cell=g.slots.cloth0
	g.toggle_bag();drag(cell,"grip");drag(g.slots.knife,"grip")
	check(g.active=="cloth0" and g.slots.cloth0==cell and room.cut_target=="cloth0","drag recipe bound to actual item")
	check(kit.cut("cloth0","gauze") and g.active=="gauze0" and g.quick[0]=="gauze0" and g.owns("knife") and not kit.cut("cloth0","gauze"),"single craft replaces link")
	for pair in [["cloth1","mitt","hands"],["cloth2","wrap","feet"]]:
		kit.select(pair[0]);check(kit.cut(pair[0],pair[1]) and g.move_item(pair[1]+"0",pair[2]),pair[1]+" wearable")
	g.toggle_bag()
	kit.wear(250.);check(is_equal_approx(kit.soles.wrap0,90.),"wrap distance wear")
	g.move_item("shoes","feet");kit.wear(250.);check(is_equal_approx(kit.soles.shoes,99.),"shoe durability")
	head(Vector3(2.,0.,10.),0,-.28);await wait_frames(2)
	kit.weather(true);kit.tick(4.);check(kit.stage("shirt")==1,"damp")
	kit.tick(12.);check(kit.stage("shirt")==2,"wet")
	kit.tick(14.);check(kit.stage("shirt")==3 and kit.temperature<36.5,"soaked cooling")
	kit.select("shoes");check(not kit.wring(),"shoes not wringable");g.move_item("shoes","feet")
	head(Vector3(1.76,0.,1.23),-PI*.5,-.49);await wait_frames(2)
	kit.tick(1.);check(kit.shelter and not kit.outdoors,"shop roof")
	kit.select("shirt");check(kit.wring() and kit.stage("shirt")==1,"wring off body");g.move_item("shirt","top")
	check(life.nearby()==0,"shop stove reachable")
	g.ui.redraw_bag()
	check(g.ui.buttons.light.visible and g.ui.buttons.tinder.visible and not g.ui.can_stack,"fuel controls appear at shop hearth")
	g.wild.twigs=2;life.fire_action("tinder");life.fire_action("light")
	check(not life.warm(),"kindling alone insufficient")
	g.wild.bark=1;life.fire_action("bark");life.fire_action("light")
	check(life.warm() and life.stoves[0].light.visible,"stove lit")
	kit.tick(18.);check(kit.stage("shoes")==0 and kit.temperature>36.5,"heat dries shoes")
	kit.weather(false)
	g.wild.gather("bush3")
	kit.select(kit.first("pole"))
	check(kit.combine("knife",g.active) and g.active=="spear0" and g.wild.long_wood==0,"long stick crafting")
	var p=life.hounds[0][0].position
	g.first=true;head(p+Vector3(0,0,1.2),0,-.76)
	g.active="";g.refresh();play.click(false,true)
	check(play.guarding and play.clip(false)=="guard","unarmed block")
	play.click(false,false);play.click(true,true)
	check(g.lock=="punch","right hand strike")
	g.timeline(.31);g.timeline(.36)
	check(not life.dead[0] and life.hounds[0][2]==1,"single hit event")
	kit.select("spear0");play.click(false,true)
	check(play.clip(false)=="brace","long prop guard")
	play.click(false,false);play.click(true,true);g.timeline(.39);g.timeline(.49)
	check(life.dead[0] and g.slots.meat0=="world","one meat drop")
	head(p+Vector3(0,0,.51),0,-.9)
	check(g.take("meat0") and kit.combine("meat0","spear0") and not g.owns("meat0"),"skewer consumes meat once")
	head(Vector3(1.76,0.,1.23),-PI*.5,-.49);g.use(g.active);life.tick(2.)
	head(g.START,0,-.12);life.tick(.1)
	check(life.roast_id=="" and g.active=="spit0","leaving heat cancels roast")
	head(Vector3(1.76,0.,1.23),-PI*.5,-.49);g.use(g.active);life.tick(6.2)
	check(g.active=="supper0","cooked")
	play.click(true,true);play.advance(.2);play.click(true,false)
	check(g.lock=="" and g.active=="supper0","short click does not eat")
	play.click(true,true);play.advance(.57);check(g.lock=="snack","hold to eat");g.timeline(1.55)
	check(g.active=="spear0" and g.food==100,"meal returns utensil")
	g.store_game();g.active="";life.dead[0]=false;g.restore()
	check(g.active=="spear0" and life.dead[0] and life.stoves[0].on and g.owns("ruck"),"survival state persisted")
	life.tick(80.);check(not life.stoves[0].on and not life.stoves[0].flame.visible,"hearth burnout")
	head(g.START,0,-.12);play.posture(1);check(play.clip(true)=="stride/crouch" and g.eye().y<1.3,"crouch")
	play.posture(2);check(play.clip(true)=="stride/crawl" and g.eye().y<.59,"prone")
	play.posture(2);g.energy=100.;play.pace(true,true,8.)
	check(play.stance==0 and g.run and g.energy>42.,"sprint still available after 8 seconds")
	head(Vector3(-6.3,.003,11.41),0,-.11);await wait_frames(2)
	g.pawn.velocity=Vector3.DOWN;g.pawn.move_and_slide()
	var anchor=g.pawn.position
	press_key(KEY_V);check(g.lock=="","old climb key inactive")
	check(play.landing()!=null and "空格" not in g.action_hint(""),"mount still detected without a separate Space prompt")
	press_key(KEY_SPACE);g.timeline(.53);check(g.lock=="climb" and g.pawn.position.y>anchor.y,"animated climb")
	g.cancel();check(g.pawn.position.is_equal_approx(anchor),"cancel returns safely")
	press_key(KEY_SPACE);g.timeline(1.55);check(g.pawn.position.y>1.45 and g.lock=="","mount completes")
	await traversal_checks()
	var bird=g.zone.crow.position
	g.zone.life(.11,bird);g.zone.life(3.,bird);check(g.zone.crow.position.y>3.,"crow altitude")
	g.zone.life(6.,bird);check(g.zone.crow.position.distance_to(bird)<.025,"crow lands")

func press_key(code):
	var key=InputEventKey.new()
	key.pressed=true;key.keycode=code
	g.route_input(key)
	if code==KEY_G:
		key.pressed=false;g.route_input(key)

func mouse_press(code):
	var mouse=InputEventMouseButton.new()
	mouse.pressed=true;mouse.button_index=code
	g.route_input(mouse)

func write_fixture(data):
	assert(g.running_tests and g.path_save()=="user://automated.json")
	var file=FileAccess.open(g.path_save(),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func street_checks():
	g.restore()
	g.first=true
	var street=g.street
	var play=g.play
	var start=Vector3(2.,.01,10.)
	head(start,0,-.25)
	await wait_frames(2)
	var save_path=g.path_save()
	var fixture=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	fixture.erase("street")
	for id in street.cabin_loot:
		fixture.items.erase(id);fixture.opened.erase(id);fixture.scene.drops.erase(id)
	for row in fixture.scene.fires:row.resize(3)
	fixture.scene.fires[0]=[6.25,true,true]
	fixture.scene.fires[1]=[20.,true,false]
	write_fixture(fixture)
	var before=FileAccess.get_file_as_bytes(save_path)
	g.restore()
	check(play.restored_legacy_stoves and g.life.stoves[0].on and g.life.stoves[0].loaded and g.life.stoves[0].f==6.25,"108 file restored through real load path")
	check(not g.life.stoves[1].loaded and g.life.stoves[1].kind,"108 kindling at threshold preserved")
	check(g.slots.get("can_house0")=="world" and not g.opened.get("can_house0",true),"108 save includes new loot after load")
	check(before==FileAccess.get_file_as_bytes(save_path),"load leaves original save byte-identical")
	check(street.doors[0].open and street.doors[0].body.rotation.y>1.53,"older files retain unobstructed cabin entrances")
	press_key(KEY_F5)
	var migrated=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(migrated.scene.fires[0]==[6.25,true,true,true] and migrated.street.doors.size()==9,"explicit F5 converts legacy rows and saves doors")
	var bad=migrated.duplicate(true)
	bad.scene.fires[1].resize(3);bad.hp=1
	write_fixture(bad);press_key(KEY_F9)
	check(g.note=="审核存档不完整" and g.hp!=1 and g.life.stoves[0].on,"mixed hearths rejected before changing live game")
	bad=migrated.duplicate(true);bad.street.doors[1][1]=6.4;bad.hp=1
	write_fixture(bad);press_key(KEY_F9)
	check(g.note=="审核存档不完整" and g.hp!=1,"impossible door angle refused")
	bad=migrated.duplicate(true);bad.street.dropped={"opener":[1,1,1]}
	check(not street.valid(bad),"no simultaneous ground and held cupboard item")
	bad=migrated.duplicate(true);bad.scene.drops.paper=["bad",0,0]
	check(not play.load_state(bad),"malformed coordinates cannot teleport a prop")
	write_fixture(migrated);press_key(KEY_F9)
	check(not play.restored_legacy_stoves and g.life.stoves[0].on,"four-field roundtrip")
	head(start,0,-.3)
	# The previous phase has both guns, firewood and supplies equipped.
	# Keep the original baseline assertions for a fresh character.
	var saved_slots=g.slots
	var supplies=[g.wild.twigs,g.wild.bark]
	g.slots=play.defaults.items.duplicate()
	g.wild.twigs=0;g.wild.bark=0
	g.energy=100.
	check(play.pace(true,false,.1)==2.85 and play.pace(true,true,.1,true)==1.45 and not g.run,"jog and quiet walk")
	check(play.pace(true,true,1.)==5.35 and g.run,"sprint at 5.35 m/s")
	for i in 14:play.pace(true,true,1.)
	check(g.energy>37. and g.run,"sprint continues after previous 15 second cutoff")
	for i in 9:play.pace(true,true,1.)
	check(g.energy<.001 and play.pace(true,true,.1)==2.85 and not g.run,"24 second sprint budget")
	play.pace(false,false,3.)
	check(play.pace(true,true,.1)==5.35 and g.run,"sprint recovery")
	press_key(KEY_C);check(play.stance==1 and play.pace(true,true,.1)==1.2,"C crouch")
	press_key(KEY_X);check(play.stance==2,"X prone")
	press_key(KEY_X);check(play.stance==0,"X stand")
	g.slots=saved_slots
	g.wild.twigs=supplies[0];g.wild.bark=supplies[1]
	g.burden.update(g)
	mouse_press(MOUSE_BUTTON_MIDDLE);check(not g.first,"middle mouse view change")
	mouse_press(MOUSE_BUTTON_MIDDLE)
	g.quick=["sling1","","opener","","knife"]
	press_key(KEY_1);check(g.active=="sling1" and g.slots.sling1=="back1","1 selects slung weapon")
	press_key(KEY_Z);check(g.active=="" and g.kit.back[1].visible,"Z returns weapon to sling")
	press_key(KEY_Z);check(g.active=="sling1" and not g.kit.back[1].visible,"Z draws last weapon")
	mouse_press(MOUSE_BUTTON_WHEEL_UP);check(g.active=="knife","wheel wraps to last link")
	mouse_press(MOUSE_BUTTON_WHEEL_DOWN);mouse_press(MOUSE_BUTTON_WHEEL_DOWN)
	check(g.active=="opener","wheel skips gaps")
	press_key(KEY_TAB);press_key(KEY_G);mouse_press(MOUSE_BUTTON_WHEEL_DOWN)
	check(g.inspection and g.active=="opener" and g.owns("opener"),"bag blocks world input")
	press_key(KEY_TAB)
	g.zone.cabinet_open=false;g.zone.shutter=0.
	head(start,0,-1.09)
	press_key(KEY_G)
	check(g.active=="" and g.slots.opener=="world" and "opener" not in g.quick,"G removes held link exactly once")
	check(g.drops.opener.visible and g.near("opener") and g.focused()=="opener","closed cabinet cannot hide dropped opener outside")
	var ground=g.drops.opener.position
	press_key(KEY_F5)
	g.drops.opener.position=Vector3.ZERO
	press_key(KEY_F9)
	check(g.drops.opener.position.is_equal_approx(ground) and g.drops.opener.visible and g.near("opener"),"drop survives real save and reload")
	press_key(KEY_F);g.timeline(1.)
	check(g.owns("opener") and not street.dropped.has("opener") and not g.drops.opener.visible,"F recovers dropped prop and clears override")
	press_key(KEY_1)
	for i in street.doors.size():
		var panel=street.doors[i]
		panel.open=false;panel.body.rotation.y=0.
	await wait_frames(2)
	for i in street.doors.size():
		var center=g.life.homes[i]
		var side=1. if i<4 else -1.
		var outside=center+Vector3(0,.01,4.82*side)
		var heading=0. if side>0 else PI
		head(outside,heading,-.28)
		var source=outside+Vector3.UP*1.07
		var dest=source-Vector3.BACK*side*2.6
		var hit=g.cast(source,dest)
		check(g.focused()=="home:"+str(i) and hit.get("collider")==street.doors[i].body,"closed cabin blocks passage "+str(i))
		press_key(KEY_E)
		check(g.lock=="" and not street.doors[i].open,"E no longer opens cabin "+str(i))
		press_key(KEY_F);g.timeline(.9);street.tick_doors(1.)
		await wait_frames(2)
		check(street.doors[i].open and g.cast(source,dest).is_empty() and g.active=="sling1","F opens before inspection "+str(i))
		if i==0:
			press_key(KEY_F);g.timeline(.9)
			head(center+Vector3(.1,.01,3.49),0,-.3);street.tick_doors(1.)
			check(not street.doors[i].open and street.doors[i].body.rotation.y>.25,"closing pauses against player")
			head(outside,heading,-.28);street.tick_doors(1.)
			check(is_zero_approx(street.doors[i].body.rotation.y),"door closes after clearance")
		elif i==4:
			head(center+Vector3(.02,.01,1.92*side),0,-.36)
			press_key(KEY_F);g.timeline(.91);street.tick_doors(1.)
			check(not street.doors[i].open and street.doors[i].body.rotation.y>1.2,"far-bank door pauses for inside player in swing arc")
			head(center+Vector3(.02,.01,1.62*side),0,-.36)
			street.tick_doors(1.)
			check(is_zero_approx(street.doors[i].body.rotation.y),"close far-bank cabin after stepping back")
	press_key(KEY_F5);street.doors[0].open=true;street.doors[8].open=false
	press_key(KEY_F9)
	check(not street.doors[0].open and street.doors[8].open,"independent cabin states retained")
	for i in street.cabin_loot.size():
		var id=street.cabin_loot[i]
		var pt=g.drops[id].position
		var offset=Vector3(0,0,.88 if i<4 else -.88)
		var pos=pt+offset;pos.y=.01
		head(pos,0. if i<4 else PI,-1. if id.begins_with("log") else -.74)
		await wait_frames(1)
		check(g.near(id) and g.focused()==id,"local supplies reachable in cabin "+str(i))
		if i==0:
			press_key(KEY_F);g.timeline(1.)
			check(g.owns(id) and not g.drops[id].visible,"take actual tin from desk")
			press_key(KEY_F5);press_key(KEY_F9)
			check(g.owns(id) and not g.near(id) and not g.drops[id].visible,"saved home does not replenish collected tin")

func portrait_checks():
	var ui=g.studio()
	var life=g.identity
	g.cancel();g.first=false
	ui.open()
	check(ui.visible and not life.locked,"offline photo bench opens on explicit request")
	for i in 2:
		ui.select_person(i)
		preload("res://skin_checks.gd").run(self)
		check(ui.display!=null and g.skin.visible and g.anim.has_animation("run"),"two playable bases "+str(i))
		var before=g.slots.cap
		g.slots.cap="head";g.refresh()
		var rest=g.rig.get_bone_global_rest(g.rig.find_bone("head"))*g.cap.transform
		var box=rest*g.zone.bounds(g.cap)
		var fitted=g.cap.visible and not g.looks.hair.visible and box.position.is_equal_approx(life.watchcap.origin-Vector3(box.size.x*.5,0,box.size.z*.5)) and box.size.is_equal_approx(life.watchcap.size)
		g.slots.cap=before;g.refresh()
		check(fitted,"hat fit and removal "+str(i))
	for tab in [1,2,3]:
		ui.set_category(tab)
		for i in ui.LISTS[tab].size():
			ui.preview(i)
			check(is_instance_valid(ui.display),"gallery "+ui.LISTS[tab][i])
			if tab==3:
				for action in 3:
					ui.play_reference(action)
					check(ui.current_action and ui.anim.is_playing(),"source motion "+ui.current_action)
	ui.set_category(0);ui.select_person(1)
	ui.draft.merge({"hair":3,"beard":0,"skin":1,"ears":3,"eyes":3,"tattoo":1,"outfit":1,"height":190,"chest":4},true)
	ui.refresh_person()
	check(ui.draft.hair==3 and ui.draft.beard==0 and ui.draft.height==179 and ui.draft.chest==2 and ui.draft.skin==1,"fixed body in offline studio")
	check(g.skin.get_blend_shape_value(g.skin.find_blend_shape_by_name("Chest"))==0. and ui.draft.ears==3 and ui.draft.eyes==3 and ui.draft.tattoo==1 and ui.draft.weight==2 and ui.draft.outfit==1,"fixed build and new outfit")
	ui.confirm()
	var data=life.style.duplicate()
	check(life.locked and not ui.visible and g.actor.visible and absf(g.pawn.get_child(0).shape.height-1.79)<.015,"confirm and retain common collider")
	ui.open()
	for key in [KEY_H,KEY_T,KEY_J,KEY_6,KEY_7,KEY_8]:press_key(key)
	check(not ui.visible and data==life.style,"no editing after deployment")
	g.store_game()
	g.hp=1;g.restore()
	check(g.hp>1 and data==life.style and g.skin.visible and g.actor.scale.is_equal_approx(Vector3.ONE),"selected preset persists")
	var original=g.pawn.position
	var before=g.slots.knife
	g.hp=0;life.tick(.2)
	check(life.style.life==1 and g.hp==100 and g.pawn.position==g.START and life.style.id in [0,1] and life.locked and not ui.visible,"death starts new life without creator")
	check(before!="world" and g.slots.knife=="world" and g.drops.knife.position.distance_to(original)<1.1 and g.quick.count("")==5,"previous inventory remains at death site")
	var after=life.style.duplicate()
	g.restore()
	check(g.note=="审核存档不完整" and life.style==after,"manual save cannot undo death")
	g.restore(g.auto_path())
	check(life.style==after and g.hp==100,"automatic save restores current life")
	await wait_frames(2)

func reload_key(down):
	var key=InputEventKey.new();key.keycode=KEY_R;key.pressed=down
	g.route_input(key)
func firearm_checks():
	var fx=g.guns
	var sleeves=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	check(fx.views[1]==g.hand_view and fx.views[3]==g.hand_view and sleeves.skin and not g.cam.find_child("FPS_Arms",true,false),"both break actions use survivor sleeves throughout")
	var m=fx.ammo[0]
	g.slots.sling1="back1";g.slots.sling2="back2";g.quick=["sling1","sling2","","",""]
	g.active="";g.refresh()
	g.first=true;head(Vector3(2.,.02,9.),0,-.05)
	press_key(KEY_1);fx.tick(1.);g.camera_tick(.2)
	check(fx.equipped==0 and fx.views[0]==g.hand_view and g.hand_view.visible and g.pov_prop.is_visible_in_tree(),"M4 uses the same survivor hands")
	mouse_press(MOUSE_BUTTON_RIGHT);g.camera_tick(.3)
	check(fx.ads and g.focus,"right mouse sights")
	mouse_press(MOUSE_BUTTON_LEFT)
	check(m.rounds==29 and fx.live.size()==1 and fx.mode=="fire","M4 shot consumes one round")
	mouse_press(MOUSE_BUTTON_LEFT);check(m.rounds==29,"no double shot during recoil")
	fx.tick(.37)
	check(fx.live.is_empty(),"shop wall stops projectile")
	reload_key(true);fx.tick(.15);reload_key(false)
	check(fx.mode=="reload" and m.rounds==29,"reload animation before transfer")
	press_key(KEY_TAB);fx.tick(4.2)
	check(g.inspection and m.rounds==29 and m.mags==[30,30],"opening bag cancels reload without ammo gain")
	press_key(KEY_TAB)
	reload_key(true);reload_key(false);fx.tick(4.)
	check(m.rounds==30 and m.mags==[30,29],"retain partial magazine")
	reload_key(true);fx.tick(.6);reload_key(false);fx.tick(2.)
	check(not m.loaded and m.rounds==0 and m.mags==[30,29,30],"hold R removes magazine")
	mouse_press(MOUSE_BUTTON_LEFT);check(m.rounds==0 and not fx.live,"no shot without magazine")
	reload_key(true);reload_key(false);fx.tick(4.)
	check(m.rounds==30 and m.mags==[29,30] and m.loaded,"empty reload seats full magazine")
	press_key(KEY_2);fx.tick(1.);g.camera_tick(.3)
	check(fx.equipped==1 and fx.views[1].visible and fx.views[0]==g.hand_view and g.pov_prop.is_visible_in_tree() and g.pov_prop.find_child("Receiver",true,false),"Romero mounted to survivor hands")
	mouse_press(MOUSE_BUTTON_LEFT)
	check(fx.ammo[1].rounds==0 and fx.live.size()==6,"single charge fires pellet group")
	fx.tick(1.2);reload_key(true);reload_key(false);fx.tick(4.)
	check(fx.ammo[1].rounds==1 and fx.ammo[1].reserve==11,"Romero uses one reserve cartridge")
	g.store_game();fx.ammo[1].rounds=0;g.restore()
	check(fx.ammo[1].rounds==1 and fx.ammo[1].reserve==11 and fx.ammo[0].mags==[29,30],"two magazine types roundtrip")
	var invalid={"guns":fx.ammo.duplicate(true)}
	invalid.guns[1].reserve=13
	check(not fx.valid(invalid),"reject duplicated shell save")
	fx.tick(1.)
	press_key(KEY_F);check(fx.mode=="inspect","F firearm inspection away from targets")
	fx.tick(1.5);head(Vector3(2.,.02,5.46),0,-.22);press_key(KEY_F)
	check(g.lock=="reach" and not fx.mode,"F door overrides gun inspection")
	g.cancel()
	await wait_frames(2)

func floor_start(at,y=0.):
	g.jumped=false
	head(at,y,-.11);await wait_frames(2)
	g.pawn.velocity=Vector3.DOWN;g.pawn.move_and_slide()
func jump_case(label):
	press_key(KEY_SPACE)
	check(g.jumped and g.pawn.velocity.y>5 and g.lock=="",label)
	g.pawn.velocity.y=1.
	press_key(KEY_SPACE);check(is_equal_approx(g.pawn.velocity.y,1.),label+" no repeat")
func traversal_checks():
	# A small obstruction between the original centre and cardinal rays.
	await floor_start(Vector3(-6.3,.003,13.5))
	g.play.posture(1,true)
	var lip=g.zone.collide(g.zone,g.pawn.position+Vector3(.14,1.515,.14),Vector3(.056,.04,.056))
	await wait_frames(2)
	g.play.posture(0)
	check(g.play.stance==1,"diagonal overhead lip blocks standing")
	lip.free()
	await wait_frames(2)
	g.play.posture(0)
	check(g.play.stance==0,"stand once the obstruction is removed")
	g.play.posture(0,true)
	var near_car=Vector3(-6.3,.003,11.41)
	await floor_start(Vector3(-6.3,.003,13.5));jump_case("distant car jumps")
	await floor_start(near_car,PI);jump_case("facing away jumps")
	await floor_start(Vector3(3.25,.003,4.77));jump_case("high shop wall jumps")
	var roof=g.zone.collide(g.zone,Vector3(-6.3,2.41,9.5),Vector3(3,.14,2.98))
	await floor_start(near_car);jump_case("low headroom rejects climb")
	roof.free()
	var crate=g.zone.collide(g.zone,Vector3(-6.3,.45,13.5),Vector3(1.6,.9,1.4))
	await floor_start(Vector3(-6.3,.003,14.95))
	press_key(KEY_SPACE)
	check(g.lock=="climb","ordinary ledge climbs too")
	var prior=g.first
	press_key(KEY_H)
	check(g.lock=="climb" and g.first!=prior,"change view while climbing")
	if g.lock:press_key(KEY_ESCAPE)
	check(not g.lock and not g.frozen,"Esc breaks climb")
	var saved_height=g.identity.style.height
	for cm in [155,169,195]:
		g.identity.style.height=cm
		g.play.posture(0,true)
		await floor_start(Vector3(-6.3,.003,14.95))
		press_key(KEY_SPACE)
		check(g.lock=="climb", "ledge unaffected by legacy height "+str(cm)+" cm")
		if g.lock:press_key(KEY_ESCAPE)
	g.identity.style.height=saved_height
	g.play.posture(0,true)
	crate.free();g.jumped=false;await wait_frames(2)

func range_checks():
	g.field_test=true
	g.guns.restore({})
	g.active="";g.refresh()
	preload("res://field_test.gd").start(g)
	check(g.active=="sling1" and g.quick.slice(0,3)==["sling1","sling2","axe"] and g.guns.equipped==0 and g.guns.mode=="","field kit ready")
	var before=FileAccess.get_file_as_string(g.path_save())
	var original=g.pawn.position
	press_key(KEY_F5);press_key(KEY_F9)
	check(FileAccess.get_file_as_string(g.path_save())==before and g.pawn.position==original,"field mode blocks save and restore")
	await floor_start(original)
	press_key(KEY_SPACE);g.timeline(.3);g.camera_tick(.1)
	check(g.lock=="climb" and not g.hand_prop.visible and not g.guns.views[0].visible,"Space vaults even carrying rifle")
	press_key(KEY_ESCAPE)
	press_key(KEY_H)
	g.camera_tick(.3)
	check(g.first and g.guns.views[0].visible,"cancel vault restores viewmodel")
	mouse_press(MOUSE_BUTTON_LEFT);g.guns.tick(.35)
	reload_key(true);reload_key(false)
	g.guns.tick(.6);press_key(KEY_H);g.camera_tick(.2)
	check(g.guns.mode=="reload" and not g.first and g.guns.ammo[0].rounds==29,"toggle view keeps reload progress")
	press_key(KEY_2);g.guns.tick(4.)
	check(g.guns.equipped==1 and g.guns.ammo[0].rounds==29 and g.guns.ammo[0].mags==[30,30],"switch weapon interrupts reload")
	mouse_press(MOUSE_BUTTON_RIGHT);g.camera_tick(.3)
	check(g.cam.position.is_equal_approx(g.street.leaning_eye()) and g.guns.views[1].visible,"Romero aims from eye in third person")
	press_key(KEY_3);g.camera_tick(.3)
	check(g.active=="axe" and not g.guns.ads and g.guns.equipped<0 and not g.pov_prop.find_child("Receiver",true,false),"axe clears firearm state")
	var solve=g.rig.find_children("*","SkeletonModifier3D",false,false).filter(func(m):return m.has_method("preview"))[0]
	mouse_press(MOUSE_BUTTON_RIGHT);g.camera_tick(.3);await wait_frames(4)
	check(g.play.guarding and g.play.clip(false)=="brace" and solve.support_error<.04 and solve.primary_error<.04,"both wrists brace on axe handle")
	g.play.click(false,false);press_key(KEY_H)
	press_key(KEY_F);g.timeline(.31);g.camera_tick(.3)
	check(g.lock=="present" and not g.held and g.pov_prop.visible,"inspect axe keeps single held mesh")
	g.cancel();mouse_press(MOUSE_BUTTON_LEFT);g.timeline(.21);g.camera_tick(.3)
	check(g.lock=="swing" and g.pov_prop.visible,"attack after inspection")
	g.cancel();press_key(KEY_1);g.camera_tick(.3)
	mouse_press(MOUSE_BUTTON_RIGHT)
	check(g.guns.ads,"aim immediately after drawing")
	reload_key(true);mouse_press(MOUSE_BUTTON_LEFT);reload_key(false);g.guns.tick(.8)
	check(g.guns.mode=="" and g.guns.ammo[0].loaded and g.guns.ammo[0].rounds==28,"release R during shot cannot cause delayed unload")
	g.field_test=false

func movement_checks():
	var fx=g.guns
	g.field_test=true
	g.play.clear();g.cancel();fx.restore({})
	g.active="";g.refresh()
	preload("res://field_test.gd").start(g)
	press_key(KEY_V);g.camera_tick(.1)
	check(g.first and fx.views[0].visible,"V switches to first person after starting with M4")
	var rig=g.hand_view.find_children("*","Skeleton3D",true,false)[0]
	check(rig.find_bone("index_flex3_r")>=0 and rig.find_bone("middle_flex3_l")>=0,"M4 drives both hand chains")
	var main=g.pov_prop.find_child("Main",true,false)
	check(main and main.is_visible_in_tree() and not g.cam.find_child("Hand_Mesh",true,false),"only one M4 receiver with the fitted arms")
	var world=g.rig.find_children("*","SkeletonModifier3D",false,false).filter(func(m):return m.has_method("preview"))[0]
	var arms=g.hand_view.find_children("*","SkeletonModifier3D",true,false)[0]
	for i in 2:
		var id=fx.GUNS[i]
		g.kit.select(id);fx.stop()
		g.first=true;g.camera_tick(.15)
		g.toggle_bag();await wait_pose()
		var mannequin=g.ui.mannequin.find_children("*","SkeletonModifier3D",true,false).filter(func(m):return m.has_method("preview"))[0]
		check(mannequin.display and is_instance_valid(mannequin.display_prop) and mannequin.display_prop!=g.hand_prop and g.ui.mannequin.is_ancestor_of(mannequin.display_prop),"private weapon on inventory body "+id)
		check(mannequin.last_left.distance_to(mannequin.last_right)>.16 and mannequin.support_error<.035 and mannequin.primary_error<.035,"inventory grips with both hands "+id)
		g.toggle_bag()
		press_key(KEY_O);g.camera_tick(.22)
		check(g.portrait and not g.first and not fx.views[i].visible,"portrait with equipped weapon "+id)
		press_key(KEY_O);press_key(KEY_V);g.camera_tick(.3)
		fx.inspect_weapon();fx.tick(.663);g.camera_tick(.1)
		check(fx.mode=="inspect" and fx.views[i].visible and not fx.ads,"inspection from first person "+id)
		fx.stop()
		fx.ammo[i].rounds=0
		fx.reload(false);fx.tick(fx.duration*.32);g.camera_tick(.15)
		for frame in 3:await g.get_tree().process_frame
		var before=fx.ammo.duplicate(true)
		if i==0:
			var mag=g.pov_prop.find_child("Mag1",true,false)
			check(mag and mag.position.distance_to(mag.get_meta("seated").origin)>.16,"magazine leaves receiver by more than 16 cm")
			check(world.pull>.9,"world reload follows magazine exit")
		else:
			check(arms.joint_open>.76 and is_equal_approx(world.joint_open,arms.joint_open) and g.hand_view.visible and fx.views[1]==g.hand_view and g.pov_prop.is_visible_in_tree(),"Romero opens the same hinge at both scales")
			check(not fx.part_visible(),"spent casing hidden between extraction and insertion")
		press_key(KEY_V);fx.tick(fx.duration*.11);g.camera_tick(.12);await wait_pose()
		check(not g.first and fx.mode=="reload" and fx.ammo==before and fx.part_visible(),"switch during reload retains pending transaction "+id)
		press_key(KEY_ESCAPE)
		check(fx.mode=="" and fx.ammo==before and not g.frozen,"interrupt reload does not mint ammo "+id)
		fx.reload(false);fx.tick(4.)
		check(fx.ammo[i].rounds==(1 if i else 30),"complete reload "+id)
		fx.reload(true);fx.tick(fx.duration*.83);g.camera_tick(.12);await wait_pose()
		check(not fx.part_visible() and world.joint_open<.01 and fx.ammo[i].rounds>0,"unload clears model and returns before commit "+id)
		fx.tick(1.)
		check(fx.ammo[i].rounds==0 and not fx.part_visible(),"empty after unload "+id)
		if not i:
			await wait_pose()
			var unloaded=g.pov_prop.find_child("Mag1",true,false)
			check(unloaded and not unloaded.visible and unloaded.transform.is_equal_approx(unloaded.get_meta("seated")),"unloaded magazine hidden at its original socket")
	g.slots.glove="hands";g.refresh()
	var covered=fx.arms_palette.materials.size()==2 and fx.views[1]==g.hand_view
	for mat in fx.arms_palette.materials:covered=covered and mat.get_shader_parameter("limb_kind")==3
	check(covered,"glove slot affects both gun rigs")
	g.slots.glove="world";g.identity.style.skin=3;g.refresh()
	var bare=true
	for mat in fx.arms_palette.materials:
		bare=bare and mat.get_shader_parameter("limb_kind")==1 and mat.get_shader_parameter("tone")==Color(g.identity.SKINS[3])
	check(bare,"selected skin on both bare arms after removing gloves")
	g.kit.select("axe");g.first=true
	g.play.click(true,true)
	var length=g.anim.get_animation("swing").length
	g.timeline(length*.26);g.camera_tick(.1);await wait_pose()
	var overhead=arms.last_model.basis.y
	check(not g.play.struck and overhead.y>.85,"axe wind-up before contact")
	g.timeline(length*.238);g.camera_tick(.1);await wait_pose()
	check(g.play.struck and arms.last_model.basis.y.z>.80 and arms.last_model.basis.x.y>.65,"broad axe edge leads through contact")
	check(arms.last_left.distance_to(arms.last_right)<.21 and arms.last_model.basis.y.is_equal_approx(world.last_model.basis.y),"sliding support grip in both views")
	g.timeline(length*.52);check(g.lock=="","swing ends ready for next strike")
	await preload("res://axe_checks.gd").new().run(self,arms,world)
	g.field_test=false
	await fitting_checks()

func fitting_checks():
	var before=FileAccess.get_file_as_string(g.auto_path())
	g.field_test=true;g.fitting=true
	g.first=false;g.identity.locked=false;g.active="";g.slots=g.play.defaults.items.duplicate()
	g.start_life()
	check(g.identity.locked and g.identity.fitted and not g.studio_active(),"fitting is an independent randomized life")
	var model=g.identity.choose(0)
	model.hair=2;model.beard=3
	g.identity.use_style(model)
	g.actor_change()
	check(g.identity.locked and g.owns("scissors") and g.owns("knife") and g.quick.slice(0,2)==["scissors","knife"],"trial outfit only after confirmation")
	g.looks.grow(20000.)
	press_key(KEY_K)
	check(g.inspection and g.active=="scissors" and g.ui.buttons.crop.visible and g.ui.buttons.beard.visible,"K opens three tool actions")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=g.ui.buttons.crop.get_global_rect().get_center()
	g.ui._input(click)
	var style=g.identity.style
	check(style.hair==1 and g.looks.profile().age==0 and style.beard==3 and g.looks.profile().trim>14400.,"scissors trim hair without resetting beard")
	g.toggle_bag();press_key(KEY_2);press_key(KEY_K)
	check(g.active=="knife" and g.looks.groom("beard") and style.beard==1,"knife trims beard")
	g.slots.mask="face";g.refresh()
	check(not g.looks.groom("shave") and style.beard==1,"mask prevents shaving")
	g.slots.mask="p7";g.refresh()
	check(g.looks.groom("shave") and style.beard==0 and not g.looks.beard.visible,"knife shaves after mask removed")
	g.looks.grow(14401.)
	check(g.looks.beard.visible,"stubble regrows")
	g.toggle_bag();press_key(KEY_F8)
	check(g.identity.style.life==style.life+1 and g.identity.style.id in [0,1] and not g.owns("scissors") and g.identity.locked,"fitting death uses real random life with no replacement kit")
	check(FileAccess.get_file_as_string(g.auto_path())==before,"trial death preserves previous autosave bytes")
	g.field_test=false;g.fitting=false
	var current=g.identity.style.duplicate()
	press_key(KEY_F8)
	check(current==g.identity.style,"F8 disabled outside fitting")

func impact_checks():
	var fx=g.guns
	var impacts=fx.impacts
	fx.restore({})
	g.slots.sling1="back1";g.slots.sling2="back2"
	g.field_test=true;g.first=true;g.zone.door_goal=false
	g.zone.slide(1.,Vector3(8.,0.,8.))
	head(Vector3(2.,.005,6.8),0,-.06)
	check(g.kit.select("sling1") and fx.equipped==0,"rifle available on impact range")
	fx.stop()
	for j in 2:await g.get_tree().physics_frame
	var aim_point=Vector3(1.987,1.39,4.1)
	g.cam.look_at(aim_point)
	fx.fire()
	check(impacts.count==0 and fx.live.size()==1,"pulling trigger alone leaves no mark")
	fx.flight(.002)
	check(impacts.count==0,"projectile still in flight")
	fx.tick(.32)
	var mark=impacts.latest
	check(impacts.count==1 and mark!=null and mark.get_parent()==g.zone.hinge,"rifle leaves one door decal at collision")
	if mark:
		check(mark.global_position.distance_to(aim_point)<.058 and mark.global_basis.y.dot(Vector3.BACK)>.99,"decal is surface aligned at physical hit")
		var position=mark.global_position
		var local=mark.transform
		g.zone.door_goal=true;g.zone.slide(.27,g.pawn.position)
		check(mark.transform==local and position.distance_to(mark.global_position)>.3 and mark.global_basis.y.dot(g.zone.hinge.global_basis.z)>.99,"door carries its own mark as it opens")
		g.zone.door_goal=false;g.zone.slide(1.,g.pawn.position)
		check(mark.global_position.distance_to(position)<.0001 and mark.size.y*.5<.096,"closed door returns to original position without projecting through panel")
	g.kit.select("sling2");fx.stop();g.cam.look_at(aim_point)
	await wait_frames(2)
	fx.fire();fx.tick(1.2)
	check(impacts.count==7 and impacts.latest.size.x<.09,"six smaller shotgun impacts for six pellet contacts")
	fx.fire();fx.tick(1.2)
	check(impacts.count==7,"dry fire leaves no mark")
	fx.live.append({"v":Vector3.UP*114.,"p":Vector3(2.,40.,8.),"power":1,"life":.02})
	fx.flight(.1)
	check(impacts.count==7 and not fx.live,"no air decal on expiry")
	var prey=g.life.hounds[0]
	var old=prey[0].position
	var dead=g.life.dead[0]
	var hp=prey[2]
	g.life.dead[0]=false;prey[2]=4
	prey[0].position=Vector3(2.,1.121,5.31)
	fx.live.append({"v":Vector3.FORWARD*140.,"p":Vector3(2.,1.371,6.8),"power":2,"life":1.})
	fx.flight(.03)
	check(prey[2]==2 and impacts.count==7,"a hit on the animal intercepts the wall shot")
	prey[0].position=old;g.life.dead[0]=dead;prey[2]=hp
	var wall=g.cast(Vector3(3.21,1.44,6.8),Vector3(3.21,1.44,3.))
	check(not wall.is_empty(),"plaster fixture reached")
	if wall:
		impacts.stamp(wall,false)
		check(impacts.latest.texture_albedo in impacts.textures.stone,"plaster receives chipped stone pattern")
		var first=impacts.pool[0]
		for j in impacts.LIMIT-impacts.count+1:impacts.stamp(wall,false)
		check(impacts.pool.size()==impacts.LIMIT and first==impacts.latest and first.get_parent()==wall.collider,"bounded decal pool reuses oldest across surfaces")
		for j in 420:impacts.stamp(wall,j%2==1)
		check(impacts.pool.size()==128 and impacts.latest.global_basis.is_conformal(),"sustained impact stress retains normalized projection")
	fx.restore({})
	check(impacts.count==0 and impacts.pool.is_empty() and not is_instance_valid(mark),"restore clears visual traces without adding save fields")
	g.field_test=false

func stride_checks():
	g.field_test=true
	g.cancel()
	g.active="";g.refresh()
	preload("res://field_test.gd").start(g)
	var p=g.play
	g.energy=100.
	press_key(KEY_X)
	check(p.stance==2 and g.active=="sling1","prone retains armed slot")
	press_key(KEY_X)
	g.guns.ads=true
	check(p.pace(true,true,.1)==2.85 and not g.run,"aim prevents sprint")
	g.guns.ads=false
	press_key(KEY_Z)
	check(not g.active and p.stance==0,"stow preserves stance")
	for preset in [0,1]:
		g.identity.use_style(g.identity.choose(preset))
		g.actor_change()
		var player=g.anim
		for key in ["walk","jog","sprint","low","crouch","air","land"]:
			var name="stride/"+key
			var clip=player.get_animation(name)
			var valid=clip and clip.get_track_count()==21
			var clearance=5.
			var high=0.
			var low=5.
			player.play(name,0.);player.advance(0.);player.pause()
			for frame in 32:
				player.seek(clip.length*frame/32.,true)
				var sk=g.rig
				var hip=sk.get_bone_global_pose(sk.find_bone("pelvis")).origin.y
				high=maxf(high,hip);low=minf(low,hip)
				for side in ["_r","_l"]:
					var foot=sk.get_bone_global_pose(sk.find_bone("foot"+side))
					var ball=sk.get_bone_global_pose(sk.find_bone("ball"+side))
					valid=valid and foot.is_finite() and ball.is_finite()
					clearance=minf(clearance,minf(foot.origin.y-.086,ball.origin.y-.024))
			check(valid and clearance>-.018 and low>.43 and high<1.01,"stride feet and pelvis "+str(preset)+" "+key)
			if key=="sprint":check(high-low>.05 and high-low<.145 and clearance<.016,"sprint compression and ground contact "+str(preset))
		for key in ["prone","crawl"]:
			player.play("stride/"+key,0.);player.advance(0.);player.pause()
			var height=0.
			var toe=1.
			for frame in 16:
				player.seek(player.current_animation_length*frame/16.,true)
				for s in ["_r","_l"]:
					height=maxf(height,g.rig.get_bone_global_pose(g.rig.find_bone("calf"+s)).origin.y)
					toe=minf(toe,g.rig.get_bone_global_pose(g.rig.find_bone("ball"+s)).origin.y)
			check(height<.128 and toe>.005,"grounded "+key+" "+str(preset)+" knee "+str(height)+" toe "+str(toe))
	g.anim.play("idle",0.);g.anim.advance(0.)
	g.first=false
	await floor_start(Vector3(-6.3,.003,13.5))
	g.camera_tick(1.)
	var distance=g.cam.position.distance_to(g.eye())
	check(distance>1.49 and distance<2.02,"near shoulder framing")
	var screen=g.zone.collide(g.zone,g.eye()+Vector3.BACK*.91,Vector3(2.,2.,.1))
	await wait_frames(2)
	g.camera_tick(.016)
	check(g.cam.position.distance_to(g.eye())<.87,"camera retracts before wall")
	screen.free();await wait_frames(2)
	g.camera_tick(.016)
	check(g.cam.position.distance_to(g.eye())<distance-.1,"follow camera expands smoothly")
	g.first=true;g.camera_tick(.016)
	check(g.cam.position.distance_to(g.eye())<.01,"first person skips shoulder lag")
	press_key(KEY_C)
	var roof=g.zone.collide(g.zone,g.pawn.position+Vector3.UP*1.48,Vector3(2.,.1,2.))
	await wait_frames(2)
	press_key(KEY_C);check(p.stance==1,"low ceiling blocks standing")
	roof.free();await wait_frames(2)
	press_key(KEY_C);check(p.stance==0,"clear overhead permits standing")
	await floor_start(Vector3(-6.3,.003,13.5))
	press_key(KEY_SPACE);press_key(KEY_X)
	check(g.jumped and p.stance==0,"in-air posture change blocked")
	var peak=0.
	var landed=false
	for i in 84:
		await g.get_tree().physics_frame
		g.travel(1./60.,Vector2.ZERO,false,false)
		peak=maxf(peak,g.pawn.position.y)
		if not g.jumped:
			landed=g.anim.assigned_animation=="stride/land";break
	check(peak>1.58 and peak<1.85 and landed,"measured jump height and landing "+str(peak))
	g.travel(.016,Vector2.RIGHT,false,false)
	check(g.legs.angle<0. and g.anim.assigned_animation=="stride/jog","sidestep turns legs")
	g.travel(.016,Vector2.DOWN,true,false)
	check(g.gait.reverse and g.anim.assigned_animation=="stride/walk","reverse walk")
	g.street.select("sling1");g.guns.stop()
	g.first=true
	g.gait.carry=0.;g.gait.sway=Vector3.ZERO
	g.camera_tick(.1)
	await wait_pose()
	var normal=g.pov_prop.transform
	var forward=g.cam.global_basis.z
	g.anim.play("stride/sprint",0.);g.anim.advance(.11)
	g.gait.carry_motion(g,.24);g.camera_tick(.1)
	await wait_pose()
	check(g.gait.carry>.95 and not g.pov_prop.transform.is_equal_approx(normal) and g.cam.global_basis.z.is_equal_approx(forward),"sprint shifts rifle without disturbing camera")
	g.guns.ads=true;g.gait.carry_motion(g,.016);g.camera_tick(.016)
	check(g.gait.carry==0. and g.gait.sway==Vector3.ZERO,"sights suppress movement offsets immediately")
	g.guns.stop()
	g.field_test=false

func winter_photos():
	g.frames=500;g.ui.status()
	await snap("p3c_street")
	g.ui.hud.hide()
	aim(Vector3(4.3,1.72,11.25),Vector3(22.,4.,11.9))
	await snap("p3c_line")
	g.field_test=true
	preload("res://field_test.gd").dusk(g)
	g.ui.hud.hide()
	await snap("p3c_evening")
	aim(g.pawn.position+Vector3(.99,1.72,-1.24),g.pawn.position+Vector3.UP*1.46)
	await snap("p3c_hat")
	g.toggle_bag();await snap("p3c_bag");g.toggle_bag()
	g.ui.hud.hide()
	g.zone.daylight(true)
	aim(Vector3(-4.,1.66,13.7),Vector3(3.,2.35,3.2))
	await snap("p3c_night")
	g.zone.door_goal=true;g.zone.slide(1.,g.pawn.position)
	g.first=true
	head(Vector3(1.7,0,2.76),.51,-.264)
	g.zone.shift.tick(g,1.)
	await snap("p3c_inside")
	head(Vector3(1.71,0,.92),-PI*.5,-.41)
	g.toggle_bag();await snap("p3c_help");g.toggle_bag();g.ui.hud.hide()
	g.life.fire_action("tinder");g.life.fire_action("log");g.life.fire_action("light")
	g.life.tick(.21)
	await snap("p3c_fire")
	g.zone.daylight(false)
	g.first=false
	head(g.life.homes[0]+Vector3(.05,0,7.3),0,-.05)
	g.zone.shift.tick(g,1.)
	await snap("p3c_home")

func winter_checks():
	g.guns.stop();g.play.clear();g.active="";g.cancel()
	g.restore()
	var shift=g.zone.shift
	var z=g.zone
	var original=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	var legacy=original.duplicate(true)
	legacy.erase("shift")
	legacy.night=true
	write_fixture(legacy)
	var old=FileAccess.get_file_as_string(g.path_save())
	g.restore()
	check(z.night and shift.clock_text()=="22:00" and old==FileAccess.get_file_as_string(g.path_save()),"pre-clock save keeps night, untouched on disk")
	g.pawn.position=g.START
	g.kit.weather(false)
	shift.set_time(1439.5);shift.tick(g,1.)
	check(shift.clock_text()=="00:00" and z.night,"midnight wraps without toggling daylight")
	var lights=z.streetlights[0].light_energy
	shift.set_time(839.);shift.tick(g,1.)
	check(not z.night and shift.clock_text()=="14:00" and lights>4. and z.streetlights[0].light_energy==0.,"daytime lamps off")
	var sky=z.sun.light_energy
	g.kit.weather(true);shift.tick(g,7.)
	check(z.sun.light_energy<sky*.3 and z.env.fog_depth_begin>7.,"storm darkens distant view only")
	g.pawn.position=Vector3(1.,0.,1.);shift.tick(g,1.)
	check(shift.interior==1. and (not z.wind.playing or z.wind.volume_db<=-35.),"indoor sound and lighting transition")
	g.pawn.position=g.START;g.kit.weather(false);shift.tick(g,7.)
	z.gust_clock=2.;z.gust(.1,-16.,0.)
	check(shift.interior==0. and z.wind.playing and is_equal_approx(z.wind.volume_db,-16.),"outdoor gust returns")
	z.gust(6.,-16.,0.)
	check(not z.wind.playing,"outdoor wind actually stops between gusts")
	z.daylight(true)
	var slots=g.slots.duplicate()
	var wet=g.kit.wet.duplicate()
	for id in g.kit.wet:
		g.kit.wet[id]=0.;g.slots[id]="used"
	g.slots.merge({"shirt":"top","trousers":"legs","shoes":"feet"},true)
	var unprotected=g.kit.cooling(0,false,false)
	g.slots.merge({"shirt":"used","cloth1":"top","cap":"head","glove":"hands","shoes":"used","boots":"feet"},true)
	check(unprotected<0. and g.kit.cooling(0,false,false)>0.,"dry coat, cap, boots and gloves insulate")
	var damp=g.kit.cooling(2,false,false)
	g.kit.wet.cloth1=55.
	check(g.kit.cooling(2,false,false)<damp and g.kit.cooling(2,true,false)>damp,"wet coat loses insulation, roof stops wind")
	check(g.kit.cooling(3,true,true)>0. and g.kit.cooling(0,true,false)>0.,"fire and dry shelter restore heat")
	g.slots=slots;g.kit.wet=wet
	shift.set_time(1050.25);z.paint_sky()
	g.identity.hunger_clock=42.;g.identity.thirst_clock=29.;g.identity.damage_clock=2.;g.kit.phase=3.
	g.store_game()
	var valid=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	z.daylight(false);g.identity.thirst_clock=0.;g.kit.phase=0.
	g.restore()
	check(shift.save(g)==[1050.25,42.,29.,2.,3.] and shift.clock_text()=="17:30","clock and survival counters round trip")
	for bad in [null,[0.,0.],[-1,0,0,0,0],[1440,0,0,0,0],[1,"a",0,0,0],[1,0,40,0,0],[1,0,0,7,0],[1,0,0,0,9]]:
		valid.shift=bad
		var hp=g.hp;valid.hp=1
		write_fixture(valid);g.restore()
		check(g.note=="审核存档不完整" and g.hp==hp and shift.minute==1050.25,"invalid clock rejected before changes "+str(bad))
	write_fixture(original);g.restore()
	g.field_test=true
	g.slots=g.play.defaults.items.duplicate()
	preload("res://field_test.gd").dusk(g)
	check(g.cap.visible and g.kit.equipped("head")=="cap" and g.owns("log0") and g.wild.twigs==2,"dusk equipment")
	var data=FileAccess.get_file_as_string(g.path_save())
	g.store_game();g.restore()
	check(shift.clock_text()=="17:26" and data==FileAccess.get_file_as_string(g.path_save()),"dusk does not read or alter normal save")
	head(Vector3(1.71,0,.92),-PI*.5,-.41)
	g.life.stoves[0].on=false
	g.life.fire_action("tinder");g.life.fire_action("log");g.life.fire_action("light")
	check(g.life.warm() and g.life.stoves[0].on and not g.owns("log0") and g.wild.twigs==0,"field kit can light shop stove")
	var cold=g.kit.temperature
	g.kit.tick(2.)
	check(g.kit.temperature>cold,"live stove radiates heat")
	g.life.tick(.05)
	check(g.life.crackle.playing and g.life.crackle.stream.loop_end>0,"crackle in reach")
	g.pawn.position=g.START;g.life.tick(.05)
	check(not g.life.crackle.playing,"crackle stops away from fire")
	g.field_test=false
