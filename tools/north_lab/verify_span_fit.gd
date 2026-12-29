extends "res://verify_fever_fits.gd"
const Perch=Fight.Span

func run():
	if not OS.get_cmdline_user_args().has("--span-fit") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless";prefix="span_"
	mount()
	for id in Perch.POSTS:
		var b=actor(id,5)
		b.span_gaze.x=-32. if Perch.POSTS[id][2] else 24.
		for tier in 3:
			b.fit.show_level(tier)
			b.blend=.0
			b.pose("cling",.0,.0,.1)
			var c=supports(b)
			print("REST ",id," ",tier," ",c.low," ",c.feet," ",c.hands)
			t.check(c.low>-.016 and c.hands.max()<.035 and c.feet.max()<.035,"four anchors "+id+" "+str(tier))
			b.pose("rasp",.6,.0,.1)
			c=supports(b)
			t.check(c.low>-.018 and c.hands.max()<.042 and c.feet.max()<.042,"warning contacts "+id+" "+str(tier))
		if id=="span_market":
			b.fit.show_level(0)
			for action in ["cling","rasp","leap"]:
				var lo=1.;var hi=-1.;var gaps=[]
				b.cycle=.0;b.blend=1. if action=="cling" else .0
				for i in 25:
					var p=i/24.
					b.pose(action,p,.414 if action=="cling" else .0,Perch.STRIDE/.414/24. if action=="cling" else .0297)
					var c=supports(b)
					lo=minf(lo,c.low);hi=maxf(hi,c.low)
					gaps.append(maxf(c.feet.min(),c.hands.min()))
					if i in [1,6,12,17,23]:
						print("FRAME ",action," ",i," ",c.low," ",c.feet," ",c.hands," ",b.head_point())
						await view(action+str(i),Vector3(.0,.374,.0),Vector3(-1.96,.875,-2.05),31.)
				if action!="leap":
					t.check(lo>-.021 and hi<.044 and gaps.max()<.048,action+" contact "+str([lo,hi,gaps.max()]))
		b.fit.show_level(0)
		b.pose("leap",1.,.0,.04)
		b.fold=Perch.Brace.new(b)
		var low=1.;var high=-1.
		for frame in 17:
			b.pose("stagger",frame/26.,.0,1./60.)
			var s=supports(b)
			if id=="span_market":print("TOUCH ",frame," ",s.low," ",s.feet," ",s.hands)
			low=minf(low,s.low);high=maxf(high,s.low)
			if id=="span_market" and frame in [1,5,10,15]:
				await view("spring"+str(frame),Vector3(.0,.38,.0),Vector3(-2.4,.716,-1.26),29.)
		t.check(low>-.027 and high<.053,"brace contacts "+id+" "+str(low)+" "+str(high))
		b.free()
	clear();stage.free();await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
