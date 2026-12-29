extends SceneTree

var total=0
var failures=0
func check(ok,msg):
	total+=1
	if not ok:failures+=1
	print(("PASS " if ok else "FAIL ")+msg)

func _initialize():
	call_deferred("run")

func run():
	var m=preload("res://motor_travel.gd").new()
	var d=preload("res://motor_dials.gd").new()
	root.add_child(d)
	m.seat=0
	m.fuel=7.8
	m.parts.fill(true)
	m.revs(.3,0.)
	check(m.rpm==820. and m.gear==0,"idle with stationary car")
	m.speed=5.
	m.revs(1.,1.)
	var loaded=m.rpm
	m.revs(.3,0.)
	check(loaded>m.rpm and m.gear==1,"revs respond to load at same wheel speed")
	m.revs(1.,1.)
	m.speed=5.6
	m.revs(.14,1.)
	check(m.gear==2 and m.rpm<loaded,"revs fall on upshift")
	m.speed=4.8
	m.revs(.1,1.)
	check(m.gear==2,"gear hysteresis")
	m.speed=-2.
	m.revs(.55,-1.)
	d.read(m)
	check(m.rpm>820 and d.gear=="R" and d.kmh==7,"reverse")
	m.fuel=0.
	m.drive(null,.1,Vector2.UP,false)
	d.read(m)
	check(m.rpm==0 and d.kmh==0 and d.issue=="缺油","cut out without fuel")
	m.fuel=7.8
	m.distance=1860.
	m.speed=12.5
	m.lamps=true
	m.revs(.35,1.)
	m.revs(.6,1.)
	d.read(m)
	check(d.kmh==45 and d.gear=="D3" and d.rev>=3000 and d.lamps,"driving")
	if "--capture" in OS.get_cmdline_user_args():
		root.content_scale_size=Vector2i.ZERO
		root.size=Vector2i(1104,552)
		d.position=Vector2(66,48)
		d.scale=Vector2(3,3)
		await process_frame
		await RenderingServer.frame_post_draw
		var cap=root.get_texture().get_image()
		check(cap.save_png(ProjectSettings.globalize_path("res://../proof/dials.png"))==OK,"capture")
	print("RESULT ",total," checks, ",failures," failures")
	quit(1 if failures else 0)
