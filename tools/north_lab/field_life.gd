extends RefCounted
# The trees store only world anchors. No extra nodes go into distant cells.
# Nine actors, two insect batches and a single pursuit move with the player.
const UP=Vector3.UP
var host:Node3D
var book
var calls=preload("res://wild_calls.gd").new()
var litter=preload("res://litter_swarm.gd").new()
var herd=preload("res://herd_range.gd").new()
var fish=preload("res://shoal.gd").new()
var chase=preload("res://flushed.gd").new()
var birds=[]
var nuts=[]
var poles=[]
var bases=[]
var next_song=1.3
var settled=false
var waiting=true
var rng=RandomNumberGenerator.new()
var bole={}

func setup(g):
	book=g.zone.bird_book
	host=Node3D.new()
	host.name="FieldLife";g.zone.add_child(host)
	rng.seed=36248
	calls.setup(g,host)
	fish.setup(host,g.region.ocean)
	litter.setup(book,host)
	chase.setup(g,self)
	herd.setup(host)
	for kind in ["rook","rook","rook","finch","thrush","finch","thrush"]:
		var n=book.model(kind)
		host.add_child(n)
		n.scale=Vector3.ONE*(.882+rng.randf()*.058 if kind=="rook" else .48 if kind=="finch" else .62)
		n.set_meta("species",kind)
		bird_pose(n,0.,.0,.0,.0)
		n.hide()
		birds.append({"kind":kind,"n":n,"taken":false,"clock":rng.randf_range(.0,5.),"air":0.,"scare":false,
			"duration":0.,"delay":0.,"phase":rng.randf_range(.0,TAU),"next":rng.randf_range(18.,55.)})
	for i in 2:
		var n=book.model("squirrel")
		host.add_child(n);n.hide()
		n.scale=Vector3.ONE*(1.03 if i else .91)
		nuts.append({"n":n,"taken":false,"alert":.0,"height":.0,"axis":Vector3.RIGHT,"time":.0,"phase":1.7*i+.6})

func stop():
	if not host or not settled:return
	calls.stop()
	chase.stride.active=false
	settled=false

func relocate(g):
	if not host:return
	waiting=true
	fish.search=.0
	litter.check=0.
	herd.next_update=.0

func find_posts(g,p):
	poles.clear()
	for i in [-2,-1,0,1,2]:
		var base=Vector3(14.67*i,5.485,7.68)
		if p.distance_squared_to(base)<9604.:
			poles.append(base)
			for j in [2,6,8]:
				poles.append(Vector3(base.x+1.467*j,5.395-.65*sin(j*.1*PI),7.68))
	for at in preload("res://freight_rail.gd").TRACKS:
		for x in [-68,-40,-12,16,44]:
			var a=Vector3(x,8.002,at+signf(at-180.)*3.18)
			if p.distance_squared_to(a)<9604.:poles.append(a)
	for row in g.region.railway.perches.values():
		for v in row:
			if p.distance_squared_to(v)<9604.:poles.append(v)
	poles.sort_custom(func(l,r):return l.distance_squared_to(p)<r.distance_squared_to(p))
	if p.distance_to(Vector3(0.,0.,7.68))<32.:
		for point in [Vector3(-14.67,5.485,7.68),Vector3(0.,5.485,7.68)]:
			poles.erase(point);poles.push_front(point)

func find_wood(g,p):
	bases.clear()
	bole.clear()
	var garden=g.region.valley
	if is_instance_valid(garden.p):
		for tree in garden.trunks:
			var loc=garden.OFFSET+tree
			if loc.distance_squared_to(p)<9025.:
				bases.append(loc)
				bole[loc]=garden.profiles[tree]
	for i in 4:
		var loc=g.wild.TREES[i]
		if loc.distance_squared_to(p)<9216.:
			bases.append(loc)
			bole[loc]=g.wild.profiles[loc]
	for x in [-7.,-18.,-11.,19.5]:
		var loc=Vector3(x,0.,3.92)
		if loc.distance_squared_to(p)<9216.:bases.append(loc)
	for cell in g.region.cells.values():
		if not cell.detail or not cell.trees.has_meta("roosts"):continue
		var start=cell.node.position
		if maxf(absf(p.x-start.x-125.),absf(p.z-start.z-125.))>220.:continue
		var packed:PackedFloat32Array=cell.trees.get_meta("roosts")
		for j in range(0,packed.size(),5):
			var loc=Vector4(packed[j],packed[j+1],packed[j+2],packed[j+3])
			var world=Vector3(loc.x,0.,loc.z)+start
			var d=world.distance_squared_to(p)
			if d>9025. or d<9.:continue
			world.y=g.region.ground_at(world.x,world.z)
			var tree=-(world.y-loc.y)/.042
			if absf(tree+absf(loc.w))<.15:tree=absf(loc.w)
			bole[world]=Vector3(tree,packed[j+4],loc.y-world.y)
			bases.append(world)
	bases.sort_custom(func(l,r):return l.distance_squared_to(p)<r.distance_squared_to(p))

func anchor(g,base):
	for i in 4:
		if base==g.wild.TREES[i]:return base+Vector3(.381,1.465,.161)
	return floor_at(g,base+Vector3(.37,0.,.35))

func floor_at(g,p):
	p.y=g.region.ground_at(p.x,p.z)+.012
	return p

func refresh(g):
	waiting=false
	var p:Vector3=g.pawn.position
	find_posts(g,p)
	find_wood(g,p)
	var used=[]
	var fence=0
	var twig=0
	for a in birds:
		if a.taken and a.n.position.distance_squared_to(p)<5100.:
			used.append(a.from)
			used.append(a.to)
			continue
		a.taken=false;a.n.hide()
		var spots=poles if a.kind=="rook" else bases
		if spots.is_empty():continue
		var start=fence if a.kind=="rook" else twig
		for i in spots.size():
			var target=spots[(start+i)%spots.size()]
			if a.kind!="rook":target=anchor(g,target)
			if target in used:continue
			a.from=target;a.to=target
			a.n.position=target
			a.taken=true
			a.n.rotation=Vector3(0.,.18*PI if a.kind=="rook" and fmod(absf(target.x),14.67)<.01 else rng.randf_range(-PI,PI),0.)
			a.clock=0.;a.duration=.0;a.scare=false
			used.append(target)
			if a.kind=="rook":fence+=1 if fence==0 else 2
			else:twig+=1
			break
	var i=0
	for s in nuts:
		if s.taken and s.tree.distance_to(p)<68.:
			used.append(s.tree)
			continue
		s.taken=false;s.n.hide()
		while i<bases.size() and bases[i] in used:i+=1
		if i>=bases.size():continue
		s.tree=bases[i];i+=1
		s.bark=bole.get(s.tree,Vector3(0.,0.,0.))
		used.append(s.tree)
		s.axis=Vector3.FORWARD.rotated(UP,rng.randf_range(-PI,PI))
		if s.bark is Dictionary:s.axis=s.bark.side
		s.taken=true;s.alert=0.;s.height=.0;s.flip=.0;s.time=s.phase
	chase.relocate(g)

func panic(p,scale):
	var reach=clampf(scale,.1,1.6)*84.
	calls.hush=maxf(calls.hush,clampf(14.*scale,3.4,20.))
	for a in birds:
		if a.taken and a.n.position.distance_to(p)<reach:a.scare=true
	for s in nuts:
		if s.taken and s.n.position.distance_to(p)<reach:s.alert=14.
	chase.alarm(p,reach)
	fish.fright(p,reach)
	herd.panic(p,scale)

func bird_pose(n,t,wing,stride,peck,distance=.0):
	preload("res://wingbeat.gd").render(n,t,wing,stride,peck,distance)

func launch(g,a,scared):
	var current:Vector3=a.n.position
	var choices=poles if a.kind=="rook" else bases
	var p:Vector3=g.pawn.position
	var best=-INF
	var landing=current
	var height=rng.randf_range(2.55,5.1)
	for i in mini(13,choices.size()):
		var v=choices[rng.randi_range(0,choices.size()-1)]
		if a.kind!="rook":v=anchor(g,v)
		var d=v.distance_to(current)
		if d<3.35 or d>32.:continue
		var free=true
		for b in birds:
			if a!=b and b.taken and b.to.distance_to(v)<.41:free=false;break
		if not free:continue
		var score=-absf(d-12.)+rng.randf_range(0.,5.)
		if scared:score+=v.distance_to(p)*.62
		if score<=best:continue
		var side=(v-current).slide(UP).normalized().cross(UP)*(.82+.26*cos(a.phase))
		if not clear_arc(g,current,v,side,height):continue
		best=score;landing=v
	a.duration=clampf(current.distance_to(landing)*.166,2.22,5.75)
	a.from=current;a.to=landing;a.height=height
	a.clock=.0;a.scare=false
	a.next=rng.randf_range(19.,52.) if a.kind!="rook" else rng.randf_range(44.,84.)
	if current!=landing:
		a.drift=(landing-current).slide(UP).normalized().cross(UP)*(.82+.26*cos(a.phase))
	else:
		# No second perch. Turn around a small oval with nonzero forward
		# speed instead of reversing the heading twice along the same line.
		var dir=(-a.n.basis.z).slide(UP).normalized()
		a.drift=dir*1.63
		for j in 8:
			var side=dir.rotated(UP,j*TAU/8.)*(1.889 if j<4 else .91)
			if clear_arc(g,current,current,side,height):
				a.drift=side
				break
			if j==7:
				a.duration=.0
				a.next=4.2
				return
	if a.kind=="rook" and scared:calls.call_at("rook",current,-13.,15.,true)

static func arc(from,to,side,height,u):
	var offset=sin(u*TAU)*side
	if from==to:offset+=side.cross(UP)*(.657*(1.-cos(u*TAU)))
	return from.lerp(to,u)+UP*(sin(PI*u)*height)+offset

func clear_arc(g,from,to,side,height):
	var last=from+UP*.167
	for j in range(1,11):
		var next=arc(from,to,side,height,j*.1)+UP*.167
		if not g.cast(last,next).is_empty():return false
		last=next
	return true

func update_bird(g,a,p,dt,awake):
	var n:Node3D=a.n
	n.visible=a.taken and awake and n.position.distance_squared_to(p)<8281.
	if not n.visible:return
	var d=p.distance_squared_to(n.position)
	var air=.0
	a.clock+=dt
	if a.duration<=.0 and (a.scare or a.clock>a.next or a.clock>1.07 and d<5.45):launch(g,a,a.scare or d<5.45)
	if a.duration>.0:
		var f=minf(1.,a.clock/a.duration)
		var u=f*.669+smoothstep(.0,1.,f)*.331
		var next=arc(a.from,a.to,a.drift,a.height,u)
		var lead=arc(a.from,a.to,a.drift,a.height,minf(1.,u+.018))
		var last=arc(a.from,a.to,a.drift,a.height,maxf(.0,u-.018))
		var tangent=lead-last
		var level=smoothstep(.0,.057,f)*(1.-smoothstep(.88,1.,f))
		var pitch=clampf(.61*atan2(tangent.y,tangent.slide(UP).length()),-.589,.683)
		var yaw=atan2(-tangent.x,-tangent.z)
		var bank=.279*clampf(angle_difference(n.rotation.y,yaw)*2.8,-1.,1.)
		n.rotation=Vector3(pitch*level,lerp_angle(n.rotation.y,yaw,1.-exp(-15.*dt)),lerpf(n.rotation.z,bank,1.-exp(-7.*dt))*level)
		n.position=next
		air=smoothstep(.0,.059,f)*(1.-smoothstep(.928,1.,f))
		if f>=1.:
			a.duration=.0;a.clock=.0;a.from=a.to;n.position=a.to;n.rotation.x=.0;n.rotation.z=.0
	var t=calls.age+a.phase
	bird_pose(n,t,air,.0,1. if a.from.y<.1 else .15,sqrt(d))
	a.air=air

func squirrel(g,s,p,dt,awake):
	var n:Node3D=s.n
	n.visible=s.taken and awake and s.tree.distance_squared_to(p)<3136.
	if not n.visible:return
	var distance=p.distance_to(s.tree)
	if distance<3.2 and s.alert<=0.:calls.call_at("squirrel",s.tree,-13.,6.)
	preload("res://red_squirrel.gd").move(g,s,calls.age+s.phase,distance,dt)

func chorus(g):
	if calls.age<next_song or calls.hush>.0:return
	var s=g.zone.shift
	next_song=calls.age+calls.interval(s)
	if s.daylight<.13 or g.kit.raining and rng.randf()<.54:return
	var sources=[]
	for a in birds:
		if a.n.visible and a.air<.02 and a.kind!=calls.last_kind:sources.append(a)
	if sources.is_empty():return
	var b=sources[rng.randi_range(0,sources.size()-1)]
	calls.call_at(b.kind,b.n.position,-16. if b.kind=="rook" else -14.,13. if b.kind=="rook" else 10.)

func tick(g,dt):
	if not host:return
	if waiting:refresh(g)
	settled=true
	calls.update(g,dt)
	var p:Vector3=g.pawn.position
	var awake=g.zone.shift.daylight>.08
	for a in birds:update_bird(g,a,p,dt,awake)
	for s in nuts:squirrel(g,s,p,dt,awake)
	litter.update(g,dt,calls)
	chase.update(g,self,dt)
	herd.tick(g,dt,calls)
	fish.tick(g,calls,dt)
	chorus(g)
