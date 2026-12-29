extends SceneTree
# Run from the north_lab project with --headless --script res://verify_north_paper.gd.
# No save files or player assets are needed for these tests.
const Paper=preload("res://north_index.gd")
const Grip=preload("res://grip.gd")
var failures=0
var total=0

func _initialize():
	call_deferred("run_checks")

func expect(ok,what):
	total+=1
	if not ok:
		failures+=1
		push_error("FAIL  "+what)
	else:print("PASS  ",what)

func verify_routes():
	var index=Paper.new()
	expect(Paper.SITES.size()==19 and Paper.CAMP.size()==9,"site and camp count")
	expect(index.links.size()==54 and index.distances.size()==54,"every junction reachable")
	var seen={}
	var edges=0
	for a in index.links:
		for b in index.links[a]:
			edges+=1
			var cost=index.links[a][b]
			expect(cost>0. and is_equal_approx(cost,index.links[b].get(a,-1.)),"undirected segment "+str(a)+" "+str(b))
	expect(edges==132,"66 road segments")
	# Expected lengths measured independently from the drawing, in metres.
	var reference=[2928.,2215.25,2947.72,2236.,2188.,1908.,1832.,1552.,1736.,1536.,1088.,1060.,780.,420.,156.,1204.,692.,2121.38,5922.28]
	for i in range(Paper.SITES.size()):
		var stop=index.site(i)
		var route=index.path_to(i)
		var name_on_map=str(Paper.SITES[i][0])
		expect(not seen.has(stop) and stop.x>=0 and stop.x<=1024 and stop.y>=0 and stop.y<=768,"unique location "+name_on_map)
		seen[stop]=true
		expect(route.size()>1 and route.front()==Paper.START and route.back()==stop,"route endpoints "+name_on_map)
		var walk=0.
		var visited={}
		var valid=true
		for j in range(route.size()):
			var here=route[j]
			if visited.has(here):valid=false
			visited[here]=true
			if j>0:
				var distance=index.links.get(route[j-1],{}).get(here,-1.)
				if distance<=0.:valid=false
				walk+=distance
		expect(valid and absf(walk-reference[i])<.02 and absf(walk-index.distances.get(stop,-1.))<.02,"road distance "+name_on_map)
	index.destination=0
	index.step(-1)
	expect(index.destination==18,"previous wraps to radar station")
	index.step(1)
	expect(index.destination==0,"next wraps to pier")
	index.previous.erase(index.site(0))
	expect(index.path_to(0).is_empty(),"missing segment never draws a straight shortcut")
	index.previous[index.site(0)]=index.site(0)
	expect(index.path_to(0).is_empty(),"cycle rejected")

func bone(sk,bone_name,parent,offset=Vector3(.05,0,0)):
	var id=sk.get_bone_count()
	sk.add_bone(bone_name)
	if parent>=0:sk.set_bone_parent(id,parent)
	sk.set_bone_rest(id,Transform3D(Basis.IDENTITY,offset))
	return id

func verify_hands():
	var grip=Grip.new()
	var sk=Skeleton3D.new()
	root.add_child(sk)
	expect(not grip.supports_grip(sk),"empty skeleton is safe")
	var right_wrist=-1
	for side in ["_r","_l"]:
		var upper=bone(sk,"upperarm"+side,-1)
		var lower=bone(sk,"lowerarm"+side,upper,Vector3(.26,0,0))
		var hand=bone(sk,"hand"+side,lower,Vector3(.24,0,0))
		if side=="_r":right_wrist=hand
		for digit in ["index","middle","ring","pinky","thumb"]:
			if digit=="pinky" and side=="_r":continue
			var parent=hand
			for i in range(1,4):
				parent=bone(sk,digit+"_0"+str(i)+side,parent)
	expect(grip.supports_grip(sk),"two arms remain usable with a missing finger")
	expect(grip.missing_chains.size()==1 and grip.missing_chains.has("pinky_r"),"only the missing digit is skipped")
	expect(grip.palm_reference(sk,"_r")==[sk.find_bone("middle_01_r"),sk.find_bone("ring_01_r")],"substitute palm roots")
	expect(grip.palm_reference(sk,"_l")==[sk.find_bone("ring_01_l"),sk.find_bone("pinky_01_l")],"intact palm calibration")
	var root_bone=bone(sk,"pinky_01_r",right_wrist)
	var joint=bone(sk,"pinky_02_r",root_bone)
	bone(sk,"pinky_03_r",joint)
	expect(grip.supports_grip(sk) and grip.missing_chains.is_empty(),"recheck when a finger chain is restored")
	var short_tip=bone(sk,"zero_length",joint,Vector3.ZERO)
	expect(not grip.chain_ok(sk,root_bone,joint,short_tip),"zero length segment rejected")
	expect(not grip.chain_ok(sk,root_bone,joint,sk.find_bone("hand_l")),"unrelated bones rejected")
	var frame=grip.axes(Vector3.UP,Vector3.UP)
	expect(frame.is_finite() and absf(frame.determinant()-1.)<.001,"parallel axes still give a valid basis")
	grip.free()
	sk.free()

func run_checks():
	verify_routes()
	verify_hands()
	print("NORTH_PAPER checks=",total," failures=",failures)
	print("RESULT ",total," checks, ",failures," failures")
	quit(1 if failures else 0)
