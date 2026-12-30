extends "res://verify_fever_fits.gd"
const Weight=Fight.Anvil
const ID="anvil_outlet"

func anatomy(b,layer):
	var frame=b.fit.frames[0]
	var a=frame.mesh.surface_get_arrays(0)
	var vertices=a[Mesh.ARRAY_VERTEX]
	var count=0
	for actor_part in b.fit.frames:
		if actor_part.visible:count+=actor_part.mesh.surface_get_array_index_len(0)/3
	for actor_part in b.fit.gear.layers.values():
		if actor_part.visible:count+=actor_part.mesh.surface_get_array_index_len(0)/3
	print("SURFACES ",layer," ",count)
	t.check(count<[13000,5900,2450][b.fit.tier],"budget "+layer)
	t.check(frame.mesh.get_blend_shape_count()==0 and frame.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES].has(b.gait.bones.ring_03_l),"skinned fist "+layer)
	var girths=[]
	for side in ["_l","_r"]:
		var radius=[]
		for test in [["upperarm","lowerarm",.52],["lowerarm","hand",.34]]:
			var base=b.gait.rest[test[0]+side].origin
			var end=b.gait.rest[test[1]+side].origin
			var joint=base.lerp(end,test[2])
			var axis=base.direction_to(end)
			var samples=[]
			for k in vertices.size():
				var section=roundi(a[Mesh.ARRAY_COLOR][k].r*63.)
				if section not in [10,11,15]:continue
				var v=vertices[k]-joint
				if absf(axis.dot(v))<.066 and v.length()<.233:samples.append(v.slide(axis).length())
			samples.sort()
			radius.append(samples[floori(samples.size()*.67)] if samples else .0)
		girths.append(radius)
	print("ARM ",layer,"  ",girths," tris ",a[Mesh.ARRAY_INDEX].size()/3)
	for n in 2:t.check(girths[0][n]>girths[1][n]*1.25 and girths[1][n]>.012,"left girth "+layer+" "+str(n))
	for part in ["upperarm","lowerarm","hand"]:
		var l=b.gait.rest[part+"_l"].origin
		var r=b.gait.rest[part+"_r"].origin
		t.check(absf(l.x+r.x)<.022,"original joint "+part)
	t.check(frame.skin==b.fit.book.skin and b.fit.book.skin.get_bind_count()==60,"skeleton "+layer)

# The last joint is offset from the tip, especially on the enlarged side.
# Use a bound point on the middle fingertip for the closure measurement.
func tip(b):
	var w=b.gait.rest.hand_l.origin
	var m=w+Vector3(.835,-.508,.211).normalized()*.168*1.342
	var point=b.gait.pose("ring_03_l")*b.gait.rest.ring_03_l.affine_inverse()*m
	return b.gait.pose("hand_l").origin.distance_to(point)

func observe_strike(b,attack,tag):
	b.combat.hand=1.
	b.attack=attack
	b.blend=.0
	var low=5.;var high=-5.;var top=.0;var left=.0;var right=.0
	var wrist=b.joint("hand_l")
	var open=tip(b)
	var step=.0;var slide=.0;var rise=.0;var rear=.0;var plant=.0
	var base=b.joint("foot_r")
	for i in 61:
		var p=i/60.
		b.pose("strike",p,.0,.026)
		var s=supports(b)
		low=minf(low,s.low);high=maxf(high,s.low)
		slide=maxf(slide,base.distance_to(b.joint("foot_r")))
		rise=maxf(rise,s.feet[1])
		rear=maxf(rear,s.feet[0])
		if i in [36,37]:
			plant=maxf(plant,s.feet[1])
			t.check(tip(b)<open*.831,"full fist")
		var next=b.joint("hand_l")
		top=maxf(top,next.y);left=minf(left,next.z);right=minf(right,b.joint("hand_r").z)
		step=maxf(step,wrist.distance_to(next))
		wrist=next
		if i in [21,36]:await view(tag+"fist"+str(i),wrist, wrist+Vector3(-.634,.321,-.381),35.)
		if i in [15,24,32,36,42,51]:await view(tag+"profile"+str(i),Vector3(0.,1.08,-.22),Vector3(-4.268,1.131,.132),32.4)
		if i in [1,21,31,36,47,59]:
			print(tag,i," curled ",tip(b)," open ",open," wrist ",wrist," fist ",b.joint("ring_01_l"))
			await view(tag+str(i),Vector3(.0,1.08,-.22),Vector3(-2.876,1.437,-3.524),32.4)
	print("SOLE ",tag," ",[slide,rise,rear,plant])
	t.check(slide<.03 and rise>.057 and rear<.03 and plant<.03,"planted rear, leading step, stable landing "+tag)
	t.check(tip(b)>open*.86,"release "+tag)
	print("MARK ",tag," ",[low,high,top,left,right,step])
	t.check(low>-.036 and high<.062,"boots "+tag)
	t.check(step<.273 and left<right-.25,"dominant side "+tag)

func run():
	if not OS.get_cmdline_user_args().has("--anvil-fit") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless";prefix="anvil_"
	mount()
	var b=actor(ID,2)
	var peer=actor("port_fire",2,Vector3(1.42,0.,.0))
	var c=actor("anvil_works",2,Vector3(-1.53,0.,.0))
	for who in [b,c,peer]:
		who.fit.show_level(0);who.pose("idle",.0,.0,.0)
	t.check(b.combat.anvil() and c.combat.anvil() and not peer.combat.anvil(),"roles")
	t.check(b.fit.frames[0].mesh==c.fit.frames[0].mesh and b.fit.frames[0].mesh!=peer.fit.frames[0].mesh,"shared only for same arm")
	await view("row",Vector3(.0,1.,.0),Vector3(-.217,1.242,-4.6),31.2)
	peer.free();c.free()
	for mask in [0,b.fit.gear.COAT]:
		b.fit.gear.apply(b.fit,mask)
		for i in 3:
			b.fit.show_level(i)
			b.pose("idle",.0,.0,.0)
			anatomy(b,str(i)+"/"+str(mask))
			await view("body"+str(mask)+"_"+str(i),Vector3(.0,1.07,-.033),Vector3(-1.382,1.27,-4.14),31.7)
		b.fit.show_level(0)
		await view("detail"+str(mask),Vector3(-.379,1.175,-.132),Vector3(-1.723,1.421,-1.857),31.)
	b.fit.gear.apply(b.fit,0)
	await observe_strike(b,Weight.DRIVE,"arc")
	await observe_strike(b,Weight.DROP,"down")
	b.pose("dead",1.,.0,.0)
	t.check(tip(b)>.103,"relax on death")
	clear();stage.free();await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
