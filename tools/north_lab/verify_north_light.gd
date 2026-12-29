extends "res://verify_west.gd"
# Camera and wardrobe comparison on the same geography and hour.
# Isolated --motor. --before only changes filenames.
const Farm=preload("res://valley_plan.gd")
var stamp="tone_"

func time_at(at,hour,w=0):
	var shift=g.zone.shift
	shift.set_day(at);shift.set_time(hour*60.);shift.set_weather(g,w,true)
	g.zone.paint_sky();g.region.weather(g)
	for i in 3:g.region.tick(g,.21)
	for group in g.zone.find_children("*","Node3D",true,false):
		if group.get_script()==preload("res://coast_props.gd"):group.update_weather()
	if city.root:
		for n in city.root.get_children():
			if n is W.FLATS and n.is_processing():n._process(.52)
			if n is P.Props:n.update_weather()

func picture(key):
	if DisplayServer.get_name()=="headless":return
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	t.check(im.save_jpg(proof.path_join(stamp+key+".jpg"),.977)==OK,"view "+stamp+key)
	var dim=0
	var blown=0
	var mid=0.
	var energy_sq=0.
	var n=0
	for y in range(4,im.get_height()-4,6):
		for x in range(4,im.get_width()-4,6):
			var lum=im.get_pixel(x,y).get_luminance()
			if lum<.016:dim+=1
			if lum>.97:blown+=1
			mid+=lum;energy_sq+=lum*lum;n+=1
	var variance=energy_sq/n-(mid/n)*(mid/n)
	t.check(variance>.00083 and float(blown)/n<.22 and float(dim)/n<.58,"detail retained "+stamp+key)
	print("VIEW ",key," luma %.3f dark %.3f bright %.3f"%[mid/n,float(dim)/n,float(blown)/n])

func still(key,at,eye,target,lens=59.):
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	for view_model in g.guns.views:view_model.hide()
	g.cam.fov=lens
	g.cam.look_at_from_position(at+eye,at+target)
	await picture(key)

func dress(id,coat):
	var data=g.identity.choose(id)
	data.coat=coat
	g.identity.fitted=true;g.identity.use_style(data)
	g.actor_change();g.refresh()
	for i in 3:await physics_frame

func carried(key,id,first_person,at,heading,tilt):
	g.pawn.show();g.first=first_person
	g.active=id
	if id:g.slots[id]="p4"
	g.pawn.position=at;g.pawn.rotation.y=heading;g.yaw=heading;g.pitch=tilt
	g.refresh();g.guns.tick(1.)
	for i in 5:
		g.camera_tick(.14)
		await t.wait_pose()
	await picture(key)

func compare():
	var home=M.ORIGIN+M.DOORS[M.HOSPITAL]
	await relocate(home+Vector3(0,.032,1.6))
	port.opened[M.HOSPITAL]=true;port.angles[M.HOSPITAL]=1.58;port.leaves[M.HOSPITAL].rotation.y=1.58
	g.ui.hide();time_at(11,13.65)
	g.slots.ruck="pack";g.slots.cap="head";g.slots.glove="world"
	await dress(0,0)
	await carried("c_ward","sling1",false,home+Vector3(-.19,.035,2.03),0.,-.12)
	await carried("d_palm","sling1",true,home+Vector3(-.19,.035,1.5),0.,-.17)
	await carried("e_jar","glass",true,home+Vector3(.58,.035,-4.08),-.56,-.22)
	await still("f_lobby",home,Vector3(.41,1.65,-6.65),Vector3(-3.2,1.39,-14.),66.)
	g.first=false;g.active="";g.refresh();g.ui.show()
	g.toggle_bag();g.ui.status()
	await picture("a_pack")
	g.toggle_bag();g.ui.hide()
	time_at(11,22.33)
	await still("g_late",home,Vector3(.1,1.56,3.12),Vector3(0.,1.56,-13.),68.)
	await relocate(M.ORIGIN+Vector3(-166.,.037,-18.))
	time_at(11,14.23)
	await still("h_flats",M.ORIGIN,Vector3(-182.2,1.649,-21.4),Vector3(-163.,6.2,-30.),67.)
	await relocate(m.position+Vector3(2.,.05,3.))
	time_at(11,14.05)
	await still("i_car",m.position,Vector3(3.89,1.296,3.25),Vector3(.0,.77,.08),49.)
	await dress(1,2)
	await carried("j_coat","axe",false,m.position+Vector3(2.12,.02,3.71),.51,-.17)
	g.active="";g.refresh()
	g.anim.play("idle",0.);g.anim.advance(.15);g.first=false;g.portrait=true
	g.camera_tick(.31)
	await picture("q_face")
	g.portrait=false
	await relocate(W.A+Vector3(70.,.105,0.))
	time_at(18,14.86)
	await still("k_west",W.A,Vector3(70.,2.11,12.749),Vector3(70.7,22.,-71.),46.)
	await still("l_view",W.A,Vector3(238.,55.,92.),Vector3(48.,15.,-39.),47.)
	time_at(18,19.75)
	await still("m_street",W.A,Vector3(238.,2.,.79),Vector3(152.,5.,-.93),47.)
	await relocate(Farm.CENTRE+Vector3(-9.,.12,25.))
	for i in 215:
		g.region.tick(g,.016)
		if not g.region.queue:break
	time_at(11,14.36)
	await still("n_orchard",Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
	await still("o_farm",Farm.CENTRE,Vector3(-104.,1.736,-42.),Vector3(-92.,9.537,-73.),45.)
	time_at(25,12.,2)
	g.zone.shift.snow_depth=.235
	g.zone.paint_sky();g.region.weather(g)
	await still("p_winter",Farm.CENTRE,Vector3(-9.224,1.671,25.247),Vector3(-23.,2.12,19.578),49.)
	await relocate(g.START)
	time_at(4,12.4,1)
	g.pawn.show();g.ui.show();g.identity.locked=false;g.studio().open()
	g.studio().select_person(1);g.studio().yaw=-.36;g.studio().toggle_focus(true)
	await picture("b_studio")
	g.studio().toggle_focus(false)
	await picture("r_full")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	proof=OS.get_environment("NORTH_QA_PROOF")
	if not proof:quit(2);return
	if OS.get_cmdline_user_args().has("--before"):stamp="prior_"
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	fleet=m.fleet;city=g.region.west
	m.release(g)
	if DisplayServer.get_name()!="headless":await compare()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
