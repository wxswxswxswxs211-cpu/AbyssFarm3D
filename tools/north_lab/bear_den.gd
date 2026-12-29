extends RefCounted
const CRAG=preload("res://wild_crags.gd")
const SITE=Vector2(-4620.,-3790.)
const COVER=Rect2(-1.62,-.96,3.24,5.07)
const U=Vector3.UP
var root:Node3D
var planted=0

func stream(g,p):
	var distance=p.distance_to(SITE)
	if distance>520. and root:
		root.free();root=null
		return
	if distance>455. or root:return
	root=Node3D.new()
	root.name="BoulderDen"
	g.zone.add_child(root)
	root.position=Vector3(SITE.x,g.region.ground_at(SITE.x,SITE.y),SITE.y)
	var crag=CRAG.new()
	crag.start(g,root,"ShelterStone",90313)
	# Open towards the road. Leave a paw-worn gap between the buttresses.
	for s in [-1.,1.]:
		crag.rock(Vector3(3.93*s,.718,1.03),Vector3(2.08,3.2,4.24),Vector3(-.09,.033,.11*s))
		crag.rock(Vector3(5.63*s,.95,3.14),Vector3(3.33,4.17,4.13),Vector3(-.038,.14*s,.24*s))
		crag.rock(Vector3(6.73*s,.84,.076),Vector3(3.11,2.71,2.87),Vector3(.31,.03*s,.321*s))
		crag.rock(Vector3(3.75*s,.956,-1.54),Vector3(1.68,2.55,1.733),Vector3(-.13,.031,.18*s))
		crag.rock(Vector3(5.8*s,-.115,-2.78),Vector3(3.02,1.17,2.61),Vector3(-.24,.0,-.125*s))
		for k in 25:
			var size=crag.rng.randf_range(.112,.743)
			var v=Vector3((2.7+crag.rng.randf_range(.0,5.86))*s,0.,crag.rng.randf_range(-6.72,6.))
			v.y=g.region.ground_at(SITE.x+v.x,SITE.y+v.z)-root.position.y-.162*size
			crag.rock(v,Vector3(1.3,.82,1.)*size,Vector3(-.17,k*.913,.18*s),size>.35)
	crag.rock(Vector3(.0,1.24,6.48),Vector3(4.53,4.2,2.33),Vector3(-.013,.041,.0))
	crag.rock(Vector3(.0,3.93,1.54),Vector3(5.12,1.46,4.18),Vector3(.073,.09,.068))
	crag.rock(Vector3(.6,5.43,3.14),Vector3(4.35,1.67,3.82),Vector3(.14,.15,.22))
	crag.rock(Vector3(-2.74,6.12,4.03),Vector3(3.91,2.33,2.63),Vector3(.21,.06,-.28))
	crag.rock(Vector3(-.95,5.94,1.23),Vector3(4.01,.71,2.73),Vector3(.23,.03,-.08))
	crag.end()
	var poses=[]
	var scrub=[]
	var local=[]
	for i in 153:
		var f=crag.rng.randf_range(-PI,PI)
		var v=Vector3.FORWARD.rotated(U,f)*crag.rng.randf_range(10.8,45.7)
		if v.z<.0 and absf(v.x)<5.72-v.z*.074:continue
		var x=SITE.x+v.x;var z=SITE.y+v.z
		if g.region.plan.clear_land(x,z):continue
		var free=true
		for q in local:
			if (q-v).length_squared()<8.66:free=false;break
		if not free:continue
		local.append(v)
		var h=g.region.ground_at(x,z)-root.position.y
		var size=crag.rng.randf_range(9.,21.)
		g.region.grove.add_pose(poses,v+U*(h-size*.042),f,size)
		g.region.grove.add_pose(scrub,v+U*(h-.13),f+.34,size*.114)
	CRAG.grove(g,root,poses)
	g.region.grove.batch(root,g.region.grove.Kind.SCRUB,scrub,true)
	planted=poses.size()
	bedding(g)

func roof(bounds,p):
	if root and p.distance_to(SITE)<174.:bounds.append(Rect2(SITE+COVER.position,COVER.size))

func bedding(g):
	# Frayed straw lines in a shallow depression, whittled bark on the
	# entry branch and a few worn trails instead of a glowing quest marker.
	var brush=preload("res://field_guide.gd").new()
	brush.animal=Node3D.new()
	brush.animal.name="Litter"
	root.add_child(brush.animal)
	var rng=RandomNumberGenerator.new()
	rng.seed=548
	var origin=root.position
	brush.joint("Needles")
	for i in 426:
		var angle=rng.randf()*TAU
		var length=rng.randf_range(.02,1.18)
		var h=Vector3(cos(angle),0.,sin(angle))
		var v=Vector3(-.23,0.,2.71)+h*length
		v.y=g.region.ground_at(origin.x+v.x,origin.z+v.z)-origin.y+.017+rng.randf_range(.0,.067)*length
		var dir=h.cross(U).rotated(U,rng.randf_range(-.67,.67))
		var tint=["453727","75603b","705c43","847449","ad9360"][rng.randi_range(0,4)]
		brush.feather(v,v+dir*rng.randf_range(.22,.64),dir.cross(U)*rng.randf_range(.009,.097),U,tint,"504734")
	for i in 47:
		var x=rng.randf_range(.75,1.98)*(1. if i%2==0 else -1.)
		var z=rng.randf_range(-3.,3.72)
		var v=Vector3(x,g.region.ground_at(origin.x+x,origin.z+z)-origin.y+.024,z)
		var tip=v+Vector3.FORWARD.rotated(U,rng.randf()*TAU)*rng.randf_range(.18,.518)
		var tint="9c7e53" if i%5==0 else "433223"
		brush.stem(v,tip,.017,.006,tint,5)
		brush.stem(v.lerp(tip,.52),tip+Vector3(.091,.04,.025),.009,.001,tint,4)
	brush.finish()
