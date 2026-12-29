extends "res://verify_fever_fits.gd"
const Rag=Fight.Bridge
const KEY="bridge_mall"

func curl_test():
	var b=actor(KEY,5)
	b.set_cuts(4,true,Rag.ATTACK)
	b.pose("chase",.3,.71,.06)
	var pos=b.head_point()
	b.fold=Rag.Curl.new(b)
	b.set_cuts(12,true,"咬踝")
	var max_step=.0;var low=INF;var height=.0;var first=pos
	for j in 49:
		b.pose("stagger",j/53.,.0,1./60.)
		var next=b.head_point()
		max_step=maxf(max_step,pos.distance_to(next))
		pos=next
		var c=supports(b)
		low=minf(low,c.low);height=maxf(height,c.low)
		if j in [0,11,21,34,46]:
			print("CURL ",j," ",pos," ",c.low," ",c.hip," ",c.hands)
			await view("curl"+str(j),Vector3(.0,.432,.0),Vector3(-2.42,.742,-.34),27.)
	t.check(max_step<.124 and b.fold==null and first.z-pos.z>.58,"head arc "+str(max_step)+" "+str(first.z-pos.z))
	t.check(low>-.021 and height<.132,"supported turn "+str(low)+" .. "+str(height))
	b.free()

func run():
	if not OS.get_cmdline_user_args().has("--bridges") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless";prefix="bridge_"
	mount()
	var runner=actor(KEY,5);runner.fit.show_level(0)
	t.check(runner.combat.bridging(),"ground variant")
	for action in ["idle","chase","strike","stagger","dead"]:
		runner.combat.hand=-1.
		runner.attack=Rag.ATTACK
		var lows=[];var times=0;var gaps=[]
		for i in range(0,25):
			var p=i/24.
			var dt=1./24.
			if action=="chase":
				dt=.92*Rag.STEP/Rag.CRUISE/24.
				runner.blend=1.
			runner.pose(action,p,Rag.CRUISE if action=="chase" else .0,dt)
			var contact=supports(runner)
			lows.append(contact.low)
			gaps.append(maxf(minf(contact.hands[0],contact.hands[1]),minf(contact.feet[0],contact.feet[1])))
			if contact.low>.02:times+=1
			if action=="idle" and i==0 or action=="chase" and i in [0,7,16] or action=="strike" and i in [7,14] or action=="dead" and i in [15,24]:
				print("SUPPORT ",action,i," ",contact)
				await view(action+str(i),Vector3(.0,.39,.0),Vector3(-2.94,.875,-.865),24.5)
			if action=="chase" and i==7:await view("face",Vector3(.0,.39,.0),Vector3(-1.87,.87,-2.64),26.)
		print("ENVELOPE ",action," ",lows.min()," .. ",lows.max()," air ",times," worst diagonal ",gaps.max())
		t.check(lows.min()>-.023 and lows.max()<.059,action+" surface")
		if action=="chase":t.check(times<8,"loaded feet")
		if action=="dead":
			var c=supports(runner)
			t.check(c.hip<.037 and c.head<.056 and c.head>-.027,"head and hips resting")
	for id in Rag.SITES:
		var b=actor(id,5)
		b.combat.hand=1.
		for tier in 3:
			b.fit.show_level(tier)
			b.at_rest=false
			b.pose("idle",0.,.0,.2)
			var rest=supports(b)
			t.check(absf(rest.low)<.016 and rest.hands.max()<.024 and rest.feet.max()<.024,id+" four contacts "+str(tier))
			b.pose("dead",1.,0.,.2)
			var bed=supports(b)
			print("BED ",id," ",tier," ",bed.low," ",bed.hip," ",bed.head)
			t.check(bed.low>-.011 and bed.hip<.035 and bed.head<.053,id+" landed "+str(tier))
		b.free()
	clear();await curl_test()
	clear();stage.free();await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
