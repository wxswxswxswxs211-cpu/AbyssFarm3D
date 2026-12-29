extends "res://verify_woodland.gd"
# Same location and lens across a weather change. Clock values come from
# the playable calendar including different sunrise/sunset per season.
var readings={}
func view(x,z,key:String,direction:Vector3,h=1.65):
	await spot(x,z,h,direction,key,65.)
	var im=root.get_texture().get_image()
	var high=0.
	var low=0.
	var yellow=0.
	var blue=0.
	var n=0
	var b=0
	var peaks=0
	for y in range(3,im.get_height(),11):
		for col in range(3,im.get_width(),11):
			var c=im.get_pixel(col,y)
			if y<im.get_height()*.29:
				high+=c.get_luminance()
				yellow+=c.r-c.b
				blue+=c.b
				if c.r>.985 and c.g>.985 and c.b>.985:peaks+=1
				n+=1
			if y>im.get_height()*.69:
				low+=c.get_luminance()
				b+=1
	readings[key]=Vector4(high/n,low/b,yellow/n,float(peaks)/n)
	print("READING ",key," ",readings[key])

func coast_hour(day,time,mode,x,z,name_,target=Vector3(.92,.08,-.28)):
	season_at(day,time,mode)
	await view(x,z,name_,target)
	if g.zone.get("reflected")!=null:
		var copy=g.region.ocean.material_override
		var sky=g.zone.clouds
		var coherent=copy.get_shader_parameter("cloudbank")!=null and copy.get_shader_parameter("cloudbank")==sky.get_shader_parameter("cloudbank")
		for field in ["solar","horizon","ceiling","twilight","mist","cover","drift","daylight"]:
			coherent=coherent and sky.get_shader_parameter(field)==copy.get_shader_parameter(field)
		t.check(coherent and sky.get_shader_parameter("solar").is_equal_approx(g.zone.shift.sun_dir),"coast reflects current light "+name_)

func trip():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--coast"):quit(1);return
	prefix="former_" if flags.has("--before") else "sky_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	var x=Atlas.shore(2240.)-21.
	var z=2240.
	await stand(x,z)
	var s=g.zone.shift
	season_at(9,720.,0)
	var dawn=s.sunrise
	await coast_hour(9,dawn-44.,1,x,z,"first")
	await coast_hour(9,dawn+10.,1,x,z,"dawn")
	await coast_hour(9,dawn+64.,1,x,z,"warm")
	await coast_hour(9,811.,0,x,z,"marine")
	await coast_hour(9,811.,1,x,z,"layer")
	await coast_hour(9,811.,2,x,z,"grey")
	await coast_hour(9,811.,3,x,z,"rain")
	await coast_hour(9,811.,4,x,z,"mist")
	await coast_hour(9,72.,0,x,z,"stars",Vector3(.52,.43,-.35))
	await coast_hour(9,72.,0,x,z,"moon",(-s.sun_dir+Vector3(0.,-.21,.07)).normalized())
	await stand(-1112.,15.)
	season_at(18,720.,1)
	var dusk=s.sunset
	for data in [["pale",-54.],["embers",-16.],["after",23.],["blue",55.],["night",161.]]:
		await coast_hour(18,dusk+data[1],1,-1112.,15.,data[0],Vector3(-1.42,.13,.21))
	await stand(-1002.,191.)
	for data in [["grove",8,771.,0],["cloud",8,771.,1],["fog",8,771.,4],["rime",26,709.,1]]:
		await coast_hour(data[1],data[2],data[3],-1001.,193.,data[0],Vector3(1.29,-.119,-1.933))
	await stand(4.,-114.)
	for data in [["crossing",770.,0],["low",dusk-27.,1],["street",dusk+88.,1]]:
		await coast_hour(18,data[1],data[2],4.,-114.,data[0],Vector3(1.5,.04,-4.8))
	t.check(readings.marine.x>readings.stars.x+.19 and readings.marine.x>readings.rain.x,"clear weather and night/rain are distinct")
	t.check(readings.first.x<readings.warm.x and readings.blue.x<readings.embers.x,"light follows the clock")
	t.check(readings.dawn.z>readings.marine.z and readings.embers.z>readings.blue.z,"changing colour before and after the sun crosses the horizon")
	t.check(readings.grove.y>readings.night.y and readings.rime.y>readings.grove.y,"ground response to sun and snow")
	t.check(readings.values().all(func(a):return a.w<.087),"no broad clipped whites in sky")
	if g.zone.get("reflected")!=null:
		t.check(readings.marine.z<-.04 and readings.dawn.z>.06,"cool light balanced against peach horizon")
		t.check(readings.mist.x>readings.rain.x+.1 and readings.fog.y>readings.cloud.y,"silver fog versus rain")
		var clouds=g.zone.clouds.get_shader_parameter("cloudbank").get_image()
		t.check(clouds.get_size()==Vector2i(2048,2048) and clouds.has_mipmaps(),"three seamless vapour fields with mips")
		season_at(27,1439.96,1)
		var at=g.zone.clouds.get_shader_parameter("drift")
		season_at(0,.04,1)
		t.check(absf(at-g.zone.clouds.get_shader_parameter("drift")-1.)<.00001,"annual cloud cycle closes")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
