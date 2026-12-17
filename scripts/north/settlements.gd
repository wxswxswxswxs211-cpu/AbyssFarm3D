extends Node3D
const Scene=preload("res://scripts/world/world_scenes.gd")
var points:Array=[]
var fires:Array=[]
var lamps:Array=[]
var streets:Array=[]
var crates:Dictionary={}
var land
func build(region):
	land=region
	for i in land.kit.db.spawn.size():camp(i)
	for site in land.kit.db.sites:
		var p:Vector3=land.get_node(site.id).position
		var n:=Node3D.new()
		add_child(n)
		n.position=p
		var b:=Scene.new(n)
		var at:=Vector3(-1.35,.04,-7.5 if site.id in ["flats","relay"] else -5.75)
		crate(b,site.id,at)
		points.append({"p":p+at,"id":site.id,"name":site.name,"loot":site.loot,"rad":site.rad})
		b.rng.seed=site.id.hash()
		street(b,site.id)
		streets.append_array(b.lamp_lights)
		b.barrel("road",Vector3(-3.7,0,-6.9))
		if site.id not in ["station","flats","relay"]:
			b.crate_prop("inside",Vector3(-2,.07,1.75),.16)
			b.crate_prop("inside",Vector3(-2.8,.07,1.36),.42)
			b.box("inside","wood_dark",Vector3(2,.77,1.3),Vector3(2,.09,.92))
			for x in [1.1,2.9]:
				for z in [.92,1.68]:
					b.box("inside","metal",Vector3(x,.39,z),Vector3(.09,.76,.09))
			b.collider("inside",Vector3(2,.4,1.3),Vector3(2,.8,.92))
		b.commit()
		for m in n.find_children("*","GeometryInstance3D",true,false):m.visibility_range_end=155.
func street(b:Scene,id:String):
	const g:="streets"
	if id in ["relay","farm","lake","sawmill","rail","base"]:
		b.power_pole(g,Vector3(-10,0,-13),true)
		b.woodpile(g,Vector3(-6,0,-5))
		b.rubble(g,Vector3(3,0,-8),2.5,6,["stone","wood_old"])
		return
	for x:float in [-13.5,12.5]:
		var a:=Vector3(x,0,-14.)
		b.power_pole(g,a)
		b.collider(g,a+Vector3.UP*2.,Vector3(.22,4.,.22))
		b.wires(g,a,a+Vector3(26.,0,0),.78)
		b.dead_tree(g,Vector3(x+1.55,0,-7.2),b.rng.randf_range(6.7,10.),.24)
		b.collider(g,Vector3(x+1.55,2.,-7.2),Vector3(.38,4.,.38))
	b.power_pole(g,Vector3(38.5,0,-14.))
	b.lamp_post(g,Vector3(-4.2,0,-13.35),PI)
	b.rubble(g,Vector3(-4.54,0,-7.),1.7,11,["stone","brick","concrete_dark"])
	for j in 10:
		b.box(g,"concrete_dark",Vector3(0,-.05,-5.1-j*1.17),Vector3(2.36,.133,1.14))
		if j%2==0:b.box(g,"snow",Vector3(-.86,.022,-5.1-j*1.17),Vector3(.58,.02,1.1))
	for s:float in [-1.,1.]:
		b.guardrail(g,Vector3(s*2.4,0,-15.3),Vector3(s*5.3,0,-15.3))
	b.bus_stop(g,Vector3(-9,0,-13.7),PI)
	if id=="station":return
	var med:=id in ["hospital","clinic"]
	if id in ["hospital","police","clinic","fire"]:
		var levels:=3 if id=="hospital" else 2
		for floor_no in levels:
			var y:=floor_no*3.26
			b.box(g,"concrete_dark",Vector3(0,y+.15,-4.07),Vector3(15.1,.22,.21))
			for x:float in [-7.3,-2.61,2.61,7.3]:
				b.box(g,"concrete_dark",Vector3(x,y+1.7,-4.03),Vector3(.067,3.26,.099))
			if floor_no==0:continue
			for x:float in [-6.24,-1.34,1.34,6.24]:
				var pos:=Vector3(x,y+1.56,-4.041)
				b.box(g,"metal_dark",pos,Vector3(1.41,1.53,.12))
				b.box(g,"glass_dark",pos+Vector3(0,0,-.079),Vector3(1.18,1.33,.07))
				b.box(g,"metal",pos+Vector3(0,0,-.131),Vector3(.057,1.32,.03))
				b.box(g,"concrete",pos+Vector3(0,-.76,-.08),Vector3(1.52,.12,.37))
		b.box(g,"concrete_dark",Vector3(0,levels*3.26,-4.04),Vector3(15.49,.34,.44))
		b.box(g,"concrete",Vector3(-4.,levels*3.26+.72,.21),Vector3(4.7,1.6,3.7))
		for x:float in [-7.25,7.25]:
			b.cyl(g,"rust",Vector3(x,.34,-4.26),.086,levels*3.26-.32,7)
			for i in levels:b.box(g,"metal",Vector3(x,.56+3.26*i,-4.245),Vector3(.32,.126,.26))
	if med:
		# Clinic cots and privacy screens flank the entry.
		for side in [-1,1]:
			var pos:=Vector3(side*(5.3 if id=="hospital" else 3.85),0,-1.26)
			b.box(g,"metal",pos+Vector3.UP*.51,Vector3(1.05,.105,2.15))
			b.box(g,"paint_white",pos+Vector3.UP*.66,Vector3(1.01,.21,2.07))
			b.box(g,"cloth",pos+Vector3(0,.79,.33),Vector3(1.04,.092,1.45))
			b.box(g,"paint_white",pos+Vector3(0,.83,-.78),Vector3(.78,.16,.43))
			b.collider(g,pos+Vector3.UP*.45,Vector3(1.06,.9,2.12))
			for edge in [-1.,1.]:
				b.box(g,"metal",pos+Vector3(0,.99,edge*1.07),Vector3(1.11,.076,.06))
				for k in [-.49,.49]:
					b.cyl(g,"metal",pos+Vector3(k,.0,edge*1.07),.036,1.,6)
			var screen:=pos+Vector3(-side*.93,0,-.13)
			b.box(g,"paint_green",screen+Vector3.UP*1.3,Vector3(.068,1.3,1.88))
			for edge in [-.94,.94]:b.cyl(g,"metal",screen+Vector3(0,0,edge),.045,2.,6)
			b.collider(g,screen+Vector3.UP,Vector3(.085,2.,1.93))
		for j in 4:
			var p:=Vector3(1.44+.31*j,.84,1.35)
			b.cyl(g,"tile",p,.087,.21,7)
			b.cyl(g,"paint_red",p+Vector3.UP*.21,.086,.045,7)
func crate(b,id:String,p:Vector3):
	var g:="box_"+id
	b.crate_prop(g,p,.0)
	b.box(g,"paint_red",p+Vector3(0,.72,0),Vector3(.16,.04,.56))
	b.box(g,"paint_red",p+Vector3(0,.721,0),Vector3(.56,.04,.16))
	for s in [-1.,1.]:
		b.box(g,"paint_white",p+Vector3(0,.32,s*.409),Vector3(.56,.25,.02))
		b.box(g,"paint_red",p+Vector3(0,.32,s*.425),Vector3(.37,.08,.02))
	crates[id]=b.group(g)

func camp(i:int):
	var center:Vector3=land.camp_pos(i)
	var n:=Node3D.new()
	n.position=center
	add_child(n)
	var b:=Scene.new(n)
	var g:="camp"
	b.house(g,Vector3(-2,0,-12),8.6,6.4,3.05,{"wall":"wood_old","roof":"gable","roof_mat":"snow","enterable":true,"door":"s","chimney":true})
	b.house(g,Vector3(9,0,-14),6.8,5.,2.84,{"wall":"paint_green","roof":"gable","roof_mat":"snow","enterable":true,"door":"s"})
	b.fence_run(g,Vector3(-15,0,-6.4),Vector3(-4.8,0,-6.4),.18)
	b.fence_run(g,Vector3(.35,0,-7.9),Vector3(5.,0,-7.9),.12)
	b.barrel(g,Vector3(-4.,0,-8.1))
	b.barrel(g,Vector3(-4.7,0,-7.7))
	b.crate_prop(g,Vector3(-.9,0,-8.3),.22)
	for j in 3:
		var a:=Vector3(-8.2,0,13-j*13.)
		b.power_pole(g,a,true)
		if j>0:b.wires(g,a,a+Vector3(0,0,13),.45)
	for a in [Vector3(-7,0,-5),Vector3(3,0,-10),Vector3(11,0,-6),Vector3(-10,0,1.2),Vector3(15,0,3.2)]:
		b.dead_tree(g,a,7.+sin(a.x)*1.65,.22)
		b.collider(g,a+Vector3.UP*2.,Vector3(.39,4,.39))
	for j in 14:
		var a:=Vector3(-17+j*2.6,0,-18+sin(j)*1.7)
		b.pine_tree(g,a,8.+cos(j*3.57)*3.6)
		b.collider(g,a+Vector3.UP*2.,Vector3(.31,4,.31))
	for j in 9:
		var t:=Vector3(-13+sin(j)*2.,0,14.-j*3.3)
		b.pine_tree(g,t,9.+sin(j*7.5)*2.)
		b.collider(g,t+Vector3.UP*2.,Vector3(.31,4,.31))
	var id:="camp"+str(i)
	var at:=Vector3(-.65,0,-2.45)
	crate(b,id,at)
	points.append({"p":center+at,"id":id,"name":"护林营地 "+str(i+1),"loot":["指南针","望远镜","手电筒","绷带","木料","铁钉","蓝色工装","背包","抗辐射药"],"rad":0})
	var rng:=RandomNumberGenerator.new()
	rng.seed=73881+i*4
	for j in 114:
		var p:=Vector3(rng.randf_range(-13,14),0,rng.randf_range(-16,13))
		if absf(p.x)<2.3 or (p.x>1 and p.x<6.8 and p.z> -6.) or (p.x<2.6 and p.z< -8. and p.x> -6.6):continue
		if j%4==0:b.rock(g,p,rng.randf_range(.17,.59))
		else:
			for k in 12:
				var base:=p+Vector3(rng.randf_range(-.16,.16),0,rng.randf_range(-.16,.16))
				var last:=base+Vector3(rng.randf_range(-.19,.19),rng.randf_range(.17,.52),rng.randf_range(-.21,.21))
				var side:=Vector3(rng.randf_range(.012,.044),0,rng.randf_range(-.033,.033))
				b.tri_out(g,"#806848",base,base+side,last,Vector3.BACK)
				b.tri_out(g,"#806848",base,base+side,last,Vector3.FORWARD)
	for j in 4:
		var p:=Vector3(-6.+j*.34,.02,-4.5)
		b.beam(g,"bark",p,p+Vector3(.34,.02,-1.8),.15,7)
	var fire:=Vector3(-3.1,0,-3.1)
	fires.append(center+fire)
	for j in 7:
		var a:=Vector3(cos(j*.93),0,sin(j*.93))
		b.box(g,"stone",fire+a*.58+Vector3.UP*.085,Vector3(.28,.21,.31),j*.93)
		b.beam(g,"wood_dark",fire+a*.49,fire-a*.28+Vector3.UP*.26,.092,7)
		b.beam("embers","glow:glow_warm",fire+a*.19+Vector3.UP*.11,fire+a*.12+Vector3.UP*(.54+sin(j)*.22),.12,6,.012)
	b.commit()
	var lamp:=OmniLight3D.new()
	n.add_child(lamp)
	lamp.position=fire+Vector3.UP*.64
	lamp.light_color=Color("ff8844")
	lamp.omni_range=6.
	lamps.append(lamp)
	for m in n.find_children("*","GeometryInstance3D",true,false):m.visibility_range_end=190.

func nearest(pos:Vector3)->Dictionary:
	var best:Dictionary={}
	var r:=INF
	for a in points:
		var dist:=pos.distance_squared_to(a.p)
		if dist<r:
			best=a
			r=dist
	return best
func point(id:String)->Dictionary:
	for a in points:
		if a.id==id:return a
	return {}
func update_fire(pos:Vector3,t:float)->float:
	var near:=INF
	for i in fires.size():
		var d:=pos.distance_to(fires[i])
		near=minf(near,d)
		lamps[i].visible=d<38.
		if d<38.:
			lamps[i].light_energy=4.9+sin(t*18.)*.53+sin(t*7.)*.5
			lamps[i].get_parent().get_node("embers").scale.y=1.+sin(t*15.)*.16
	return near
