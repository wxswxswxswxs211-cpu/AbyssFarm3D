extends "res://verify_load_contact.gd"
var label=""
func watch():
	var mesh=g.pov_prop
	build_shape(mesh)
	var seen={}
	var closest=[INF,INF,INF,INF]
	var deep=[[],[],[],[]]
	for row in screen:
		var p=(samples[row.x][2]+samples[row.y][2])*500.
		var who=hand_lookup[row.x]
		var j=int(who[0])+2*int(who[1])
		var k=Vector3i(p.round())
		if seen.has(k):continue
		seen[k]=1
		if not bounds.grow(32.).has_point(p):continue
		var d=signed_gap(p)
		if d<closest[j]:
			closest[j]=d
			deep[j]=[samples[row.x][1],k]
	t.check(not dirty and closest[0]>=-6. and closest[0]<=8.,"support the wooden stock "+label)
	t.check(minf(closest[2],closest[3])>=-.6,"forearms clear "+label)
	# Once folded, the other palm follows the shell, not the wood.
	var u=g.guns.load_phase()
	t.check(closest[1]>=-6.,"support wrist clear as the hinge turns "+label)
	if u>=.345 and u<=.45:t.check(closest[1]<6.,"hand cups the shell "+label)
	if u<.096 or u>.78:
		t.check(closest[1]>=-6. and closest[1]<=6.,"hand under fore-end "+label)
	print("GAP ",label," %.1f %.1f %.1f %.1f "%closest,deep if closest[1]<-6. or closest[0]<-6. else "")
func run():
	if not OS.get_cmdline_user_args().has("--range") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	directions()
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	g.first=true
	var twin=OS.get_cmdline_user_args().has("--pair")
	g.active="double12" if twin else "sling2"
	g.slots.sling2="back2"
	g.refresh()
	setup()
	g.guns.tick(1.)
	g.slots.buck12="p2"
	g.guns.ammo[3 if twin else 1].rounds=0
	g.guns.reload(false)
	for i in 90:
		label="step"+str(i)
		g.guns.tick(g.guns.duration/90. if i>0 else .001)
		await sample()
		watch()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
