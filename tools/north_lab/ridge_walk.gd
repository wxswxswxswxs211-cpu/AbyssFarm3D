extends "res://coast_sites.gd"
const R=preload("res://ridge_plan.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const VIEW=Vector3(72.,42.114,33.25)
const CREST=Vector3(25.6,101.946,-6.86)
var cedar
var split
var patina
var bone

func build_path(g,parent):
	p=Props.new()
	p.name="RangersTrail"
	parent.add_child(p)
	p.setup(g.zone)
	palette(g.zone,1)
	cedar=g.zone.surf("695544","wood")
	split=g.zone.surf("a48e6f","wood")
	patina=g.zone.surf("3e5153","enamel")
	bone=g.zone.surf("cec6ab","enamel")
	markers(g)
	lookout(g)
	rim(g)
	fringe(g)
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func foot(g,x,z):
	var world=R.ORIGIN+Vector3(x,.0,z)
	return Vector3(x,g.region.falls.ground(g,world.x,world.z)-R.ORIGIN.y,z)

func guide(g,x,z,angle,text,back,dir):
	var q=foot(g,x,z)
	var turn=Basis(U,angle)
	p.box(q+U*.786,Vector3(.15,2.185,.154),cedar,"wood",angle)
	p.box(q+U*1.889,Vector3(.179,.035,.188),iron,"",angle)
	for s in [-1.,1.]:
		p.box(q+U*(1.52+.187*s),Vector3(1.69,.179,.062),split,"",angle)
	p.box(q+U*1.52,Vector3(1.684,.203,.065),cedar,"",angle)
	for s in [-1.,1.]:
		var a=q+U*1.509+turn.z*s*.116
		p.box(a,Vector3(1.568,.377,.039),patina,"",angle)
		p.sign_text(text if s>0. else back,a+turn.z*s*.032+turn.x*(.086*s*dir),.148,"e2d7b9",angle if s>0. else angle+PI)
		var tip=a-turn.x*dir*s*.684+turn.z*s*.026
		for dy in [-.06,.06]:
			p.strut(tip,tip+turn.x*s*dir*.085+U*dy,.028,bone)
		p.box(q+turn.z*(.096*s)+U*1.075,Vector3(.129,.162,.026),bone,"",angle)
		p.box(q+turn.z*(.112*s)+U*1.075,Vector3(.135,.051,.012),rust,"",angle)

func markers(g):
	guide(g,52.42,85.12,-1.115,"巡护站  460 m","回声潭  10 m",-1.)
	guide(g,82.37,126.94,PI-.38,"回声台  105 m","回声潭  55 m",-1.)
	guide(g,82.83,32.95,.038,"巡护站  300 m","回声潭  160 m",-1.)
	guide(g,126.16,117.32,-2.13,"巡护站  200 m","回声台  100 m",1.)
	guide(g,64.6,-14.08,1.88,"上游崖口  40 m","回声潭  460 m",-1.)
	for i in [2,6,8,13,14,16,19,21,23,25,27,31]:
		var a=R.WALK[i]
		var right=U.cross(R.WALK[i+1]-R.WALK[i-1]).normalized()
		var edge=a+right*(2.18 if i%3 else -2.27)
		var q=foot(g,edge.x,edge.z)
		var yaw=atan2(-right.z,right.x)
		p.box(q+U*.354,Vector3(.104,1.164,.123),cedar,"",yaw)
		p.box(q+U*.941,Vector3(.116,.02,.133),split,"",yaw)
		for dy in [.816,.677]:p.box(q+U*dy,Vector3(.114,.061,.132),bone,"",yaw)
		p.box(q+U*.747,Vector3(.116,.084,.134),rust,"",yaw)

func fence(a,b,n):
	var edge=b-a
	var angle=atan2(-edge.z,edge.x)
	for j in n+1:
		var stake=a.lerp(b,float(j)/n)
		p.box(stake+U*.42,Vector3(.122,1.43,.126),cedar,"",angle)
		p.box(stake+U*1.148,Vector3(.142,.051,.151),iron,"",angle)
		p.box(stake+U*1.178,Vector3(.15,.027,.16),frost,"",angle)
		if j==0:continue
		var prior=stake-edge/n
		p.strut(stake+U*1.025,prior+U*1.025,.103,split)
		p.strut(stake+U*.494,prior+U*.494,.057,cedar)
		if j%3!=1:p.strut(stake+U*.848,prior+U*.182,.036,iron)
		p.block((stake+prior)*.5+U*.497,Vector3(edge.length()/n+.064,1.108,.104),"wood",Basis(U,angle))

func lookout(g):
	# West-facing timber cantilever. The final board slopes down to the
	# path. Only a single floor collider so boots never snag between slats.
	var q=VIEW
	for i in 40:
		var x=69.07+.225*i
		var c=Vector3(x,q.y-.049,33.25)
		p.box(c,Vector3(.218,.098,2.672+.032*sin(i*2.74)),[split,bark,split,cedar,bark][i%5])
		if i%3==0:
			for s in [-1.,1.]:p.box(c+Z*s*1.055+U*.051,Vector3(.032,.011,.032),iron)
	p.block(Vector3(73.454,q.y-.083,33.25),Vector3(9.,.166,2.635),"wood")
	for s in [-1.,1.]:
		var z=33.25+s*1.166
		p.box(Vector3(73.454,q.y-.182,z),Vector3(9.08,.242,.161),cedar)
		for x in [69.62,72.274,74.91,77.41]:
			var b=foot(g,x,z)-U*.271
			var top=Vector3(x,q.y-.22,z)
			p.strut(b,top,.18,cedar)
			if b.distance_to(top)>.77:p.strut(b,top-X*.927,.128,cedar)
		fence(Vector3(69.059,q.y,z),Vector3(77.71,q.y,z),5)
	fence(Vector3(69.059,q.y,32.129),Vector3(69.059,q.y,34.371),2)
	var ramp=Basis(Z,-.161)
	p.bucket(split).append(Transform3D(ramp.scaled_local(Vector3(1.31,.086,1.768)),Vector3(78.583,q.y-.151,33.25)))
	p.block(Vector3(78.583,q.y-.151,33.25),Vector3(1.31,.086,1.768),"wood",ramp)
	var mark=Vector3(69.145,q.y+.808,33.25)
	p.box(mark,Vector3(.082,.277,.99),patina)
	p.sign_text("回 声 台   216 m",mark+X*.054,.101,"d5cab3",PI*.5)

func rim(g):
	var last=foot(g,19.92,-.584)
	for u in [24.05,30.28,36.6,42.43]:
		var next=foot(g,u,-.57-.45*cos(.278*u))
		fence(last,next,3)
		last=next
	# A quiet rest above the lip, clear of both the path and the rail.
	for side in [-1.,1.]:
		var q=CREST+X*(side*.892)
		p.box(q-U*.337,Vector3(.142,.611,.481),cedar)
		p.box(q-Z*.223,Vector3(.1,.768,.107),cedar)
		p.box(q-U*.115,Vector3(.164,.083,.548),iron)
	for i in [-1.,0.,1.]:
		p.box(CREST+Z*(i*.158)-U*.04,Vector3(2.211,.08,.147),bark)
	p.block(CREST-U*.28,Vector3(2.211,.56,.486),"wood")
	for d in [.149,.308]:p.box(CREST-Z*.232+U*d,Vector3(2.208,.144,.063),split)
	p.box(CREST+U*.016,Vector3(2.211,.032,.459),frost)

func bench(g):
	if not is_instance_valid(p):return null
	var at=CREST+R.ORIGIN
	if at.distance_squared_to(g.pawn.position)>5.:return null
	return [at,1.]

# Small islands of alder and grass leave clear gaps around the turns.
# Reuse the forest surface and its season uniforms for the exposed ledges.
func fringe(g):
	var lot=g.region.grove
	var scrub=[]
	var reeds=[]
	var trees=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=21554
	for i in range(1,R.WALK.size()-1):
		var a=R.WALK[i-1]
		var b=R.WALK[i]
		var across=U.cross(b-a).normalized()
		var n=rng.randi_range(1,3)
		for j in n:
			var q=a.lerp(b,rng.randf())+across*rng.randf_range(3.08,7.28)*(1. if rng.randf()>.48 else -1.)
			if R.SHELF.grow(6.).has_point(R.xz(q)) or (q.x<86. and q.z<43.):continue
			if q.x<55. and q.z<91.:continue
			var t=foot(g,q.x,q.z)
			if absf(t.y-q.y)>3.25 or R.path(R.xz(q)).x<2.76:continue
			for k in rng.randi_range(2,5):
				var at=q+X.rotated(U,k*2.4)*rng.randf_range(.14,1.227)
				var f=foot(g,at.x,at.z)
				if absf(f.y-t.y)>.48 or R.path(R.xz(f)).x<2.12:continue
				lot.add_pose(scrub,f-U*.085,rng.randf()*TAU,rng.randf_range(.743,1.594))
				lot.add_pose(reeds,f+X*.146-U*.089,rng.randf()*TAU,rng.randf_range(.7,1.266))
			if i>4 and j==0 and i%2 and R.path(R.xz(t)).x>3.43:
				lot.add_pose(trees,t-U*.39,rng.randf()*TAU,rng.randf_range(6.25,12.47))
	for group in [[lot.Kind.SCRUB,scrub],[lot.Kind.GRASS,reeds]]:
		if group[1]:
			lot.batch(p,group[0],group[1],true)
			p.get_child(-1).visibility_range_end=134.
	preload("res://wild_crags.gd").grove(g,p,trees)
