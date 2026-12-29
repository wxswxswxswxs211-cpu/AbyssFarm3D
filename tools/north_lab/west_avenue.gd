extends RefCounted
const W=preload("res://west_layout.gd")
const Props=preload("res://coast_props.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var p
var iron
var pale
var gray
var tar
var light
var enamel

static func street(q):
	return Vector3(q.x,W.elevation(q),q.y)

func pole(at,side,index,hot):
	var dir=Z*side
	var head=at+Y*8.404-dir*2.57
	p.box(at+Y*4.172,Vector3(.166,8.755,.166),gray,"stone")
	p.box(at+Y*.677,Vector3(.273,1.587,.273),pale)
	p.box(at+Y*1.486,Vector3(.249,.137,.249),tar)
	p.box(at+Y*1.68,Vector3(.227,.104,.227),iron)
	p.strut(at+Y*7.583,head+dir*.46,.081,iron)
	p.strut(at+Y*7.088,head+dir*.46,.051,iron)
	p.lamp_head(head,side*PI*.5,1.24,"ffd09b",5.12 if hot else 0.,16.43)
	if index%4==2:
		var q=at+Y*2.88-dir*.133
		p.box(q,Vector3(2.032,.426,.083),enamel)
		p.sign_text("УЛ. ЛЕСНАЯ" if at.z< -120. else "ВОКЗАЛ" if at.z>50. else "ПЛОЩАДЬ",q-dir*.053,.264,"d4dcc9",PI if side>0. else 0.)
	if absf(at.z)>7.:return
	for k in [-1.,1.]:
		var anchor=at+Y*6.72+X*(.27*k)
		p.strut(at+Y*6.544,anchor,.061,iron)
		p.box(anchor+Y*.108,Vector3(.103,.261,.093),pale)

func conductors():
	# Twin hanging cables turn the central boulevard into a sight line.
	for d in [-1.,1.]:
		var prev
		for row in W.poles:
			if absf(row[0].y)>7. or row[1]!=d:continue
			var a=street(row[0])+Y*6.81
			if prev and a.x-prev.x<130.:
				var h=(a.x-prev.x)*.0145
				var mid=prev.lerp(a,.5)-Y*h
				p.strut(prev,mid,.024,tar);p.strut(mid,a,.024,tar)
				p.strut(prev-Y*.433,mid-Y*.526,.032,iron)
				p.strut(mid-Y*.526,a-Y*.433,.032,iron)
			prev=a

func planting(g,city,sector):
	var grove=g.region.grove
	var section=Node3D.new()
	city.root.add_child(section)
	section.name="Garden_%d"%sector
	var center=Vector2(-258.+172.*(sector%4),-167.+226.*floori(sector/4.))
	city.towns.append([section,center])
	var pine=[]
	var silver=[]
	var grass=[]
	var bushes=[]
	var trunks=StaticBody3D.new()
	trunks.set_meta("surface","wood")
	section.add_child(trunks)
	var rng=RandomNumberGenerator.new()
	rng.seed=31777+sector
	for entry in W.trees:
		var xz=entry[0]
		if sector!=(floori((xz.x+344.)/172.)+4*int(xz.y>= -45.)):continue
		var at=street(xz)
		var yaw=rng.randf_range(0.,TAU)
		grove.add_pose(pine if entry[2] else silver,at-Y*.24,yaw,entry[1])
		city.tree_count+=1
		var slot=trunks.create_shape_owner(trunks)
		trunks.shape_owner_add_shape(slot,grove.trunk)
		trunks.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,at+Y*1.96))
		for j in 7:
			var off=xz+Vector2.from_angle(j*2.47+yaw)*(.864+j*.245)
			if W.gap(off)<6.81 or W.hard_at(off):continue
			if j==5 and rng.randf()<.58:grove.add_pose(bushes,street(off)-Y*.166,yaw,rng.randf_range(.87,1.679))
			else:grove.add_pose(grass,street(off)-Y*.086,yaw+j,rng.randf_range(.57,1.27))
	grove.batch(section,grove.Kind.SPRUCE,pine,true)
	grove.batch(section,grove.Kind.BIRCH,silver,true)
	grove.batch(section,grove.Kind.BARK,silver,true)
	grove.batch(section,grove.Kind.SCRUB,bushes,true)
	grove.batch(section,grove.Kind.GRASS,grass,true)

func place(g,city):
	p=Props.new();p.name="Avenue"
	city.root.add_child(p);p.setup(g.zone)
	iron=g.zone.surf("504a43","steel");gray=g.zone.surf("8c8780","concrete")
	tar=g.zone.surf("2b2826","steel");pale=g.zone.surf("c9c0b2","enamel")
	enamel=g.zone.surf("445b66","enamel")
	light=g.zone.surf("a18b63","",true)
	for row in W.poles:
		var power=row[2]%5==1 or row[2]==14 and absf(row[0].y)<9.
		pole(street(row[0]),row[1],row[2],power)
	conductors()
	p.finish()
	for j in 8:planting(g,city,j)
