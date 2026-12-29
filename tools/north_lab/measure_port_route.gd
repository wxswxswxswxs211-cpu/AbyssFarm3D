extends SceneTree
# Reproducible Forward+ traversal. One simulated tick per draw, not an FPS
# estimate. The route stays on the 11 -> Primorsk carriageway.
const MAP=preload("res://port_layout.gd")
const PLAN=preload("res://coast_plan.gd")
const DT=1./60.
var groups={}
var crossings=0
var refreshes=0

func _initialize():call_deferred("run")

func add(key,ms):
	if not groups.has(key):groups[key]=[]
	groups[key].append(ms)

func report():
	for key in groups:
		var timings=groups[key]
		timings.sort()
		var n=timings.size()
		print("FRAME %s n=%d p50=%.2f p95=%.2f peak=%.2f ms"%[key,n,timings[ceili(.5*n)-1],timings[ceili(.95*n)-1],timings[-1]])

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--motor"):
		push_error("Use Forward+ --disable-vsync -s measure_port_route.gd -- --motor")
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	var g=current_scene
	g.set_physics_process(false);g.set_process_unhandled_input(false)
	var m=g.motor
	m.parts.fill(true);m.fuel=3.;m.sync_body()
	m.sit(g,0);m.tick(1.)
	g.slots[MAP.DISPATCH]="cargo";g.region.port.dispatch.refresh(g)
	print("VIEW ",root.size," device ",RenderingServer.get_video_adapter_name())
	for i in 45:
		g.update_street(DT)
		await RenderingServer.frame_post_draw
	var phase=0
	var window=0
	var last=Time.get_ticks_usec()
	for step in 2700:
		var input=Vector2.UP
		var old_tile=PLAN.cell_at(m.position.x,m.position.z)
		var anchor=g.region.anchor
		if phase==0 and m.position.z-m.base.z>=22.:phase=1
		if phase==1 and absf(wrapf(m.heading-PI*.5,-PI,PI))<.065:phase=2
		if phase==1:input=Vector2(1.,-.23)
		elif phase==2:input.x=clampf((m.heading-PI*.5)*3.,-1.,1.)
		var label="exit" if phase==0 else "turn" if phase==1 else "highway"
		if phase==2 and m.position.x<MAP.ORIGIN.x+425.:label="emergency" if m.position.x>MAP.ORIGIN.x+280. else "city"
		m.drive(g,DT,input,false)
		g.breath.tick(DT,g.energy,false,g.burden.factor,false)
		g.update_street(DT)
		var next_tile=PLAN.cell_at(m.position.x,m.position.z)
		if old_tile!=next_tile:
			window=12;crossings+=1
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		var ms=float(now-last)*.001
		last=now
		add("all",ms);add(label,ms)
		if anchor!=g.region.anchor:
			refreshes+=1;add("stream",ms)
		if window>0:
			window-=1;add("tile_12",ms)
		if m.position.x<MAP.ORIGIN.x+12. or m.speed==0.:break
	report()
	var ok=m.position.x<MAP.ORIGIN.x+12. and crossings>=2 and refreshes>=10 and g.region.port.root!=null
	print("ROUTE metres=%.1f cell_changes=%d refreshes=%d end="%[m.distance,crossings,refreshes],m.position," complete=",ok)
	quit(0 if ok else 1)
