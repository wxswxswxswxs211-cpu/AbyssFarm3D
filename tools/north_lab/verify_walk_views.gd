extends "res://verify_frontage.gd"
# Source-level visual regression. Same lens, coordinates and manual tick
# on the old / new projects. 24 samples per second, no audio or UI.
const FLAT=preload("res://housing_block.gd")
const COUNT=72

var previous=PackedFloat32Array()
var differences=PackedFloat32Array()
var flashes=0

# Track the same points on the cut edge of the right-hand jamb instead
# of comparing fixed pixels, which would count intentional camera motion.
func measure_reveal(at:Vector3,img:Image):
	var z=-4. if prefix=="prev_" else -3.952
	var samples=PackedFloat32Array()
	var bounds=Rect2i(Vector2i.ZERO,img.get_size())
	for j in 128:
		var y=lerpf(.312,2.112,j/127.)
		for i in 11:
			var x=lerpf(2.139,2.261,i/10.)
			var pixel=Vector2i(g.cam.unproject_position(at+Vector3(x,y,z)))
			if not bounds.has_point(pixel):
				samples.clear()
				break
			samples.append(img.get_pixelv(pixel).get_luminance()*255.)
	if samples.size()==11*128 and previous.size()==samples.size():
		for i in samples.size():
			var change=absf(samples[i]-previous[i])
			differences.append(change)
			if change>30.:flashes+=1
	previous=samples

func report_reveal():
	var n=differences.size()
	t.check(n==11*128*(COUNT-1),"every jamb marker projected in each moving frame")
	if not n:return
	differences.sort()
	var p95=differences[floori(.95*(n-1))]
	print("REVEAL ",prefix," samples=",n," p95=",p95," peak=",differences[n-1]," jumps=",flashes)
	if prefix!="prev_":
		t.check(previous[0]>5. and p95<10. and flashes<n*.002,"lit timber stays stable under lateral movement")

func shot(offset,phase,u):
	var eye=Vector3.ZERO
	var look=Vector3.ZERO
	match phase:
		0:
			eye=Vector3(3.04+.988*u,1.62,-2.37-.997*u)
			look=Vector3(2.15,1.44,-3.888)
		1:
			eye=Vector3(.411+.928*u,4.816,-9.556+1.161*u)
			look=Vector3(2.263,4.601,-8.872)
		2:
			eye=Vector3(-.369+.832*u,1.642,-1.316-5.82*u)
			look=Vector3(.108-2.876*u*u,1.454,-13.71)
		3:
			eye=Vector3(1.124-1.922*u,1.642,-15.716+.415*u)
			look=Vector3(6.26-10.165*u,1.494,-3.094)
		4:
			eye=Vector3(1.768-.491*u,1.596,2.422+4.791*u)
			look=Vector3(1.775+1.74*u,1.47,10.796)
	g.pawn.position=offset+eye-Vector3.UP*1.581
	g.kit.previous=g.pawn.position
	g.cam.look_at_from_position(offset+eye,offset+look)

func sweep(phase):
	var origin=FLAT.ENTRY if phase<2 else M.ORIGIN+M.DOORS[M.HOSPITAL] if phase<4 else port.arcade.ENTRY
	shot(origin,phase,0.)
	g.region.ensure(g)
	await t.wait_frames(2)
	sun(false)
	if phase==2:
		port.opened[M.HOSPITAL]=true
		port.angles[M.HOSPITAL]=1.54
		port.leaves[M.HOSPITAL].rotation.y=1.54
	if phase==4:
		port.arcade.opened=true
		port.arcade.angle=port.arcade.OPEN
		port.arcade.pose()
	g.cam.fov=68.
	g.pawn.hide()
	g.kit.weather(true)
	await t.wait_frames(6)
	var good=0
	for k in COUNT:
		var u=k/float(COUNT-1)
		shot(origin,phase,u*u*(3.-2.*u))
		if phase==1:
			g.street.upper.open=k>=16
			g.street.tick_doors(1./24.)
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		if phase==0:measure_reveal(origin,img)
		if img.get_width()==1366 and img.get_height()==768 and img.save_jpg(ProjectSettings.globalize_path("res://../proof/"+prefix+("%03d.jpg"%(COUNT*phase+k))),.96)==OK:good+=1
	t.check(good==COUNT,"motion frames %d/72 for shot %d"%[good,phase])
	if phase==0:report_reveal()
	if phase==1:t.check(absf(g.street.upper.body.rotation.y+1.54)<.005,"upper leaf reaches open stop")

func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	prefix="prev_" if OS.get_cmdline_user_args().has("--before") else "post_"
	change_scene_to_file("res://review.tscn")
	for i in 11:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	g.ui.hide();g.hand_view.hide();g.pawn.hide()
	for phase in 5:await sweep(phase)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
