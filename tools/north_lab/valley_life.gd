extends RefCounted
# The centres of the bee loops follow entrances and real blossom patches.
# Air temperature, daylight and rain govern traffic. Calls share the forest
# bus with field birds, so the player can control these independently of UI.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var body
var markings
var panel
var pairs=[]
var time=.0
var bee_repeat=.0
var reed_repeat=.0
var mill_repeat=.0
var water_repeat=.0
var emitted={}
var rng=RandomNumberGenerator.new()

func batch(parent,num,mat):
	var n=MultiMeshInstance3D.new()
	parent.add_child(n)
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var geo=BoxMesh.new()
	geo.material=mat
	m.mesh=geo;m.instance_count=num
	n.multimesh=m
	n.visibility_range_end=47.
	n.extra_cull_margin=.33
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func build(f):
	rng.seed=45169
	pairs.clear()
	for row in 7:
		for j in 7:
			var a=Vector3(17.128,.447+.253*(j%3),28.31+row*5.836)
			var b=Vector3(22.91+rng.randf_range(.0,21.62),rng.randf_range(.684,.964),a.z+rng.randf_range(-5.,4.))
			pairs.append([a,b,1./rng.randf_range(9.3,18.86),rng.randf(),rng.randf()*TAU])
	body=batch(f.p,pairs.size(),f.ink)
	markings=batch(f.p,pairs.size(),f.ochre)
	panel=batch(f.p,pairs.size()*2,f.cloth)
	body.hide();markings.hide();panel.hide()
	bee_repeat=.0;reed_repeat=.0;mill_repeat=.0;water_repeat=.0

func fly(busy,local):
	var show=busy and absf(local.x-28.)<43. and absf(local.z-46.)<54.
	body.visible=show;markings.visible=show;panel.visible=show
	if not show:return
	for i in pairs.size():
		var pair=pairs[i]
		var v=fmod(time*pair[2]+pair[3],1.)
		var phase=pair[4]+time*3.9
		var path=smoothstep(.017,.477,v)-smoothstep(.543,.981,v)
		var crossing=1.-absf(path*2.-1.)
		var sway=Vector3(.126*cos(phase*.816),.134*sin(phase),.27*sin(phase*.578))
		var bow=Vector3(0.,.463+.184*cos(pair[4]),1.437*sin(pair[4]))
		var at=pair[0].lerp(pair[1],path)+crossing*bow+sway*(.391+.609*crossing)
		var ang=atan2(pair[0].z-pair[1].z,pair[1].x-pair[0].x)
		var pose=Basis(U,ang+.227*cos(phase)+PI*smoothstep(.48,.527,v))
		body.multimesh.set_instance_transform(i,Transform3D(pose.scaled_local(Vector3(.044,.022,.023)),at))
		markings.multimesh.set_instance_transform(i,Transform3D(pose.scaled_local(Vector3(.019,.026,.026)),at))
		for j in 2:
			var flap=1.-2.*j
			var a=pose*Basis(X,-flap*(.61+.585*sin(49.5*time+pair[4])))
			panel.multimesh.set_instance_transform(i*2+j,Transform3D(a.scaled_local(Vector3(.016,.004,.034)),at+U*.011+a.z*.018*flap))

func sound(calls,key,pos,volume,reach):
	if not calls.call_at(key,pos,volume,reach,true):return false
	emitted[key]=emitted.get(key,0)+1
	return true

func tick(f,g,dt):
	var s=g.zone.shift
	var local=g.cam.global_position-f.OFFSET
	var calls=g.region.fauna.calls
	time+=dt
	var warm=s.season in [0,1] and s.air>=8. and s.daylight>.52 and not g.kit.raining
	fly(warm,local)
	if calls.muted or not f.p.visible:return
	var xz=Vector2(local.x,local.z)
	var mill=Vector3(-92.,8.4,-69.)
	var wheel=Vector3(8.,.406,-63.)
	if time>mill_repeat and mill.distance_to(local)<48.:
		if sound(calls,"sail",mill+f.OFFSET,-19.1,9.8):mill_repeat=time+rng.randf_range(10.51,18.97)
	if time>water_repeat and wheel.distance_to(local)<25. and s.season!=3:
		if sound(calls,"sluice",wheel+f.OFFSET,-18.2,5.3):water_repeat=time+8.35
	var hive=Vector3(17.33,.96,28.31+clampf(roundf((local.z-28.31)/5.836),.0,6.)*5.836)
	if warm and time>bee_repeat and local.distance_to(hive)<9.21 and calls.hush<.021:
		if sound(calls,"nectar",hive+f.OFFSET,-22.6,1.92):bee_repeat=time+rng.randf_range(4.63,10.7)
	if time>reed_repeat and s.season in [1,2]:
		var r=f.Plan.RICE
		var here=xz.clamp(r.position,r.end)
		if here.distance_to(xz)<12.:
			var source=Vector3(here.x+1.31,.773,here.y-1.1)
			if sound(calls,"straw",source+f.OFFSET,-22.1,3.16):reed_repeat=time+rng.randf_range(12.16,22.87)
