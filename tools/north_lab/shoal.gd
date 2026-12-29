extends RefCounted
# A feeding patch holds its ground when the camera turns. Seek another
# patch only after the previous group could no longer be resolved.
const P=preload("res://coast_plan.gd")
const B=P.FLOW
const Guide=preload("res://silver_fins.gd")
const U=Vector3.UP
const LIMIT=9
var book=Guide.new()
var rng=RandomNumberGenerator.new()
var root:Node3D
var drops:MeshInstance3D
var stock=[]
var material:ShaderMaterial
var centre=Vector2.ZERO
var where=Vector3.ZERO
var splash=Vector4.ZERO
var search=.0
var jump_in=.0
var alarm=.0
var time=.0
var kind=""
var heading=0.
var jumping=-1
var breaks=0
var entries=0
var sounds=0
var size=0
var bodies=PackedVector4Array()
var sway=PackedVector4Array()

func setup(host,water):
	material=water.material_override
	root=Node3D.new()
	root.name="Shoal"
	host.add_child(root)
	drops=preload("res://sprat_drops.gd").new()
	host.add_child(drops)
	bodies.resize(LIMIT);sway.resize(LIMIT)
	rng.seed=57434

func finish():
	if not kind:return
	kind=""
	size=0
	jumping=-1
	splash=Vector4.ZERO
	material.set_shader_parameter("school",Vector4.ZERO)
	material.set_shader_parameter("dimple",splash)
	for a in stock:a.node.free()
	stock.clear()
	drops.hide()

func fright(p:Vector3,radius):
	if kind and p.distance_to(where)<radius:alarm=4.8

func depth(g,p:Vector2):
	var top=P.waterline(p.x,p.y)
	if top==B.NONE:return -100.
	if kind=="trout" and (absf(p.y-B.LIP)<37. or top<.0 or B.margin(p.x,p.y)>-1.):return -100.
	if kind=="herring" and top!=P.SEA:return -100.
	return top-g.region.ground_at(p.x,p.y)

func find(g,q:Vector3):
	var fresh=q.x<0.
	var xy=Vector2(q.x,q.z)
	if fresh:
		if B.margin(q.x,q.z)>24. or absf(B.level(q.z)-q.y)>22.:return
	else:
		if q.x<4650. or absf(q.y-P.SEA)>18. or q.x<P.shore(q.z)-26.:return
	var start=INF
	kind="trout" if fresh else "herring"
	var east=1. if not fresh or q.x<B.center(q.z) else -1.
	for k in 16:
		var dir=Vector2(east,0.).rotated(k*TAU/16.)
		for dist in [5.5,8.,12.,18.,23.,30.]:
			var p=xy+dir*dist
			var d=depth(g,p)
			if d<.59:continue
			var score=absf(d-1.3)*.39+dist*.12+absf(dir.y)*.3-.25*dir.x*east
			if score>=start:break
			var free=true
			for around in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
				if depth(g,p+around*2.7)<.32:
					free=false;break
			if not free:continue
			var test=spot(p)
			# Do not feed beneath a slipway or inside a concrete footing.
			if g.cast(test+U*1.65,test-U*.165):continue
			start=score
			centre=p;where=test
			break
	if start==INF:
		kind=""
		return
	rng.seed=abs(hash(Vector2i(centre/8.)))+147
	heading=rng.randf_range(-.45,.45)
	jump_in=rng.randf_range(2.4,6.5)
	alarm=.0;time=.0
	size=5 if fresh else 9
	for k in size:
		var node=book.model(kind)
		root.add_child(node)
		var scale_=rng.randf_range(.76,1.18) if fresh else rng.randf_range(.63,1.01)
		node.scale*=scale_
		var delta=Vector2.from_angle(k*2.4)*sqrt(float(k))*.745
		var a={"p":centre+delta,"n":Vector2.UP.rotated(heading+rng.randf_range(-.2,.2)),
			"phase":k*1.972,"muscle":.0,"len":scale_*(.624 if fresh else .495),"node":node,
			"tail":node.get_node("Body/Wrist"),"fin":node.get_node("Body/Wrist/Fork"),
			"air":0.,"duration":.0,"speed":.0,"depth":rng.randf_range(.17,.44),"dive":.0}
		stock.append(a)
		node.hide()

func spot(p:Vector2):
	return Vector3(p.x,P.waterline(p.x,p.y),p.y)

func breach(g):
	var i=rng.randi_range(0,size-1)
	for k in size:
		var slot=(k+i)%size
		var a=stock[slot]
		var p=a.p+a.n*1.67
		if minf(depth(g,a.p),depth(g,p))<.57 or absf(spot(a.p).y-spot(p).y)>.38:continue
		if g.cast(spot(a.p)+U*.37,spot(p)+U*.37) or g.cast(spot(p)+U*1.23,spot(p)):continue
		jumping=slot
		a.air=0.
		a.duration=rng.randf_range(.65,.793) if kind=="trout" else rng.randf_range(.44,.609)
		a.speed=1.49/a.duration
		breaks+=1
		return true
	return false

func glide(g,a,i,t,avoid,still,dt):
	var p:Vector2=a.p
	var angle=time*.51+a.phase
	var school=Vector2(cos(heading),sin(heading))
	var home=centre-p
	var length_=home.length()
	var pack=.25 if kind=="trout" else .83
	var steer=a.n.rotated(.19*sin(angle))
	steer=steer.lerp(school,pack)+home.normalized()*smoothstep(1.1,5.6,length_)*1.72
	# Ripples, footsteps in shallow water and a nearby report break formation.
	var away=p-t
	var rush=maxf(avoid*(1.-smoothstep(1.4,5.1,away.length())),minf(1.,alarm))
	if rush>.0:
		steer+=away.normalized()*minf(1.,5.4/maxf(.1,length_))*rush*2.27
	for b in stock:
		var v=p-b.p
		var sq=v.length_squared()
		if sq<.47 and sq>.0001:steer+=v*(.31/sq)
	if depth(g,p+a.n*1.26)<.43:steer=home.normalized()*2.+a.n.orthogonal()
	a.n=a.n.slerp(steer.normalized(),minf(1.,dt*(2.96+rush*4.))).normalized()
	var speed=(.41+.173*sin(angle*1.6)+pack*.28)*still+1.55*rush
	var next=p+a.n*dt*speed
	if depth(g,next)<.31:
		a.n=home.normalized()
	else:a.p=next
	a.muscle+=dt*(4.3+speed*9.)
	a.dive=move_toward(a.dive,rush,dt*1.87)
	var sink=clampf(a.depth+.103*sin(angle*2.)+.43*a.dive+.25*(1.-still),.047,.92)
	var pos=spot(a.p)-U*sink
	pose(a,i,pos,-.02,sink)

func pose(a,i,pos,elevation,deep):
	var n=a.n
	var wave=sin(a.muscle+a.phase)
	a.node.visible=deep<.148
	if a.node.visible:
		a.node.position=pos
		a.node.rotation=Vector3(elevation,atan2(-n.x,-n.y),.237*wave)
		a.tail.rotation.y=.265*wave
		a.fin.rotation.y=.44*sin(a.muscle+a.phase-.812)
	bodies[i]=Vector4(a.p.x,a.p.y,n.x,n.y)
	sway[i]=Vector4(a.len,deep,wave,.54+.44*sin(a.phase+.5*time))

func airborne(g,a,i,dt,calls):
	a.air=minf(a.duration,a.air+dt)
	var life=a.air/a.duration
	a.p+=a.n*a.speed*dt
	a.muscle+=dt*19.
	var angle=atan2((.5-life)*9.81*a.duration,a.speed)
	var rise=.5*9.81*a.air*(a.duration-a.air)-.09
	var surface=spot(a.p)
	pose(a,i,surface+U*rise,angle,-rise)
	if life>=1.:
		jumping=-1
		a.dive=.84
		entries+=1
		drops.kick(surface,a.n,a.len)
		splash=Vector4(a.p.x,a.p.y,.005,a.len)
		if calls.call_at("fish",surface+U*.063,-13.,4.7,true):sounds+=1

func tick(g,calls,dt):
	var q=g.pawn.position
	var t=Vector2(q.x,q.z)
	if kind and (t.distance_squared_to(centre)>39.*39. or absf(q.y-where.y)>22.):finish();search=.0
	if not kind:
		search-=dt
		if search>.0:return
		search=1.17
		find(g,q)
		if not kind:return
	var air=g.zone.shift
	time+=dt
	heading+=dt*(.481+.21*sin(time*.541))
	var avoid=1. if g.Sea.depth(g)>.04 or g.motor.seat>=0 else .47
	var calm=lerpf(.65,1.,air.daylight)*(1.-.51*air.ice)
	alarm=maxf(.0,alarm-dt)
	if splash.w>.0:
		splash.z+=dt
		drops.advance(splash.z)
		if splash.z>1.61:splash=Vector4.ZERO
	if jumping<0:
		jump_in-=dt*calm
		if jump_in<=.0 and air.daylight>.17 and air.ice<.68 and alarm<=.0 and t.distance_to(centre)>1.5:
			var dawn=1.-smoothstep(.0,123.,minf(absf(air.minute-air.sunrise),absf(air.minute-air.sunset)))
			jump_in=1.76
			if breach(g):jump_in=rng.randf_range(11.,24.)*(1.-.41*dawn)
	for i in size:
		if i==jumping:airborne(g,stock[i],i,dt,calls)
		else:glide(g,stock[i],i,t,avoid,calm,dt)
	material.set_shader_parameter("school",Vector4(centre.x,centre.y,size,minf(1.,time*.92)*(1.-smoothstep(27.,39.,t.distance_to(centre)))))
	material.set_shader_parameter("subsurface",bodies)
	material.set_shader_parameter("tails",sway)
	material.set_shader_parameter("dimple",splash)
