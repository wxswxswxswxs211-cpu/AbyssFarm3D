extends Node3D
const STUMP=Vector3(16.35,0.,-171.21)
const TREES=[Vector3(7.45,0,6.246),Vector3(9.28,0,16.98),Vector3(13.46,0,16.98),Vector3(17.45,0,16.98),STUMP]
const BUSHES=[Vector3(8.03,0.,7.8),Vector3(3.68,0.,17.49),Vector3(11.42,0.,17.1),Vector3(15.61,0.,17.),Vector3(-5.,0.,5.63),Vector3(-9.67,0.,6.27),
	Vector3(13.85,0.,-172.37),Vector3(14.15,0.,-177.32)]
const TYPES=["apple","pear","prune","plum"]
const NAMES=["苹果","梨","西梅","李子"]
var clocks={}
var ages={}
var g
var z
var camp:Node3D
var embers:Node3D
var fire:OmniLight3D
var logs=[]
var twigs=0
var long_wood=0
var bark=0
var fuel=0.
var burning=false
var time=0.
var found=[]
var picking=""
var waiting=0.
func grow(owner):
	g=owner;z=g.zone
	for i in 4:
		var p=TREES[i]
		z.put("tree03" if i==2 else "tree04_winter",p.x,p.z,4.62,-.08,float(i))
		z.collide(z,p+Vector3.UP,Vector3(.305,2.,.305))
		z.beam(p+Vector3.UP*1.17,p+Vector3(.58,1.565,.244),.059,"674330")
		for j in 2:
			var id="fruit"+str(i)+str(j)
			var h=[.098,.111,.071,.063][i]
			var pos=p+Vector3(.486,1.423,.192) if not j else p+Vector3(-.461,.022,.654)
			g.WORLD[id]=[NAMES[i],TYPES[i],pos,h]
			clocks[id]=0.
			ages[id]=0. if j==0 else [0.,390.,210.,405.][i]
	for i in BUSHES.size():
		var p=BUSHES[i]
		z.put("bush02" if i%2 else "bush01_winter",p.x,p.z,.934,-.034,i*.42)
		found.append(0.)
	z.put("stump",8.23,5.24,.621)
	# The GLB bounds include wide, low roots. Only the trunk should
	# obstruct movement or the eye-to-log pickup ray.
	z.put("stump",STUMP.x,STUMP.z,.64,-.04,.73)
	z.collide(z,STUMP+Vector3.UP*.292,Vector3(.72,.584,.72)).set_meta("surface","wood")
	z.put("rock",10.17,17.27,.568)
	for i in 19:
		if absf(-26.8+i*2.81-6.5)<4.5:continue
		z.put("pine_tree_snow",-26.8+i*2.81,-11.93-2.36*sin(i*12.3),6.+sin(i*4.5)*2.1,-.08,i*.53)
	for i in 16:
		z.put("bush03_winter",21.42+.5*cos(i),i*1.187-8.,.81+sin(i*1.7)*.23,-.04,i*.51)
	camp=Node3D.new();add_child(camp);camp.hide()
	for i in 12:
		var log_=z.make_asset("sticks");camp.add_child(log_);logs.append(log_)
		log_.scale=Vector3.ONE*.78
		log_.rotation.y=PI*.5*floorf(i*.5)+.216
		log_.position=Vector3(0.,.016+.029*floorf(i*.5),.081 if i%2 else -.081).rotated(Vector3.UP,log_.rotation.y)
	embers=Node3D.new();camp.add_child(embers)
	for i in 15:
		var flame=MeshInstance3D.new();flame.mesh=CylinderMesh.new()
		flame.mesh.radial_segments=5;flame.mesh.top_radius=0.;flame.mesh.bottom_radius=.059+.032*cos(i*3.);flame.mesh.height=.351
		flame.material_override=z.surf(["ff962d","ff5211","ffda6b"][i%3],"",true)
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		embers.add_child(flame);flame.position=Vector3(.105*cos(i*2.3),.251,.116*sin(i*2.3))
	fire=z.light(Vector3.ZERO,0,7.2,"ff9d53",true)
	refresh_camp()
func refresh_camp():
	camp.visible=fuel>0.
	for i in logs.size():logs[i].visible=i<ceili(fuel/45.)
	embers.visible=burning;fire.visible=burning;fire.position=camp.position+Vector3.UP*.54
func state(id):
	return 2 if ages[id]>=360 else 1 if ages[id]>=180 else 0
func fruit_name(id):
	return g.WORLD[id][0]+[" · 鲜"," · 干"," · 腐"][state(id)]
func color_fruit(id):
	var stage=state(id)
	var n=g.drops[id];n.scale=Vector3.ONE*[1.,.79,.82][stage]
	for mesh in n.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=null if stage==0 else z.surf("805338" if stage==1 else "3c3a24","cloth")
func harvest_rate()->float:
	return [.82,1.25,1.55,.34][z.shift.season]
func update(dt):
	time+=dt
	var growth=dt*harvest_rate()
	var ripening=dt*clampf(.72+z.shift.air*.027,.28,1.6)
	for id in ages:
		if g.slots[id]=="used":
			clocks[id]+=growth
			if clocks[id]>=155.:
				g.drops[id].position=g.WORLD[id][2]
				clocks[id]=0.;ages[id]=0.;g.slots[id]="world";g.drops[id].show();color_fruit(id)
		else:
			var before=state(id)
			ages[id]+=ripening
			if before!=state(id):color_fruit(id)
	for i in found.size():found[i]=maxf(found[i]-dt,0.)
	if burning:
		var prev=ceili(fuel/45.)
		fuel=maxf(0.,fuel-dt)
		if fuel<=0.:burning=false
		if prev!=ceili(fuel/45.):refresh_camp()
		fire.light_energy=3.53+.31*sin(time*13.4)+.23*cos(time*21.)
		for f in embers.get_children():
			f.scale.y=.65+.36*sin(f.get_index()*1.164+time*11.)
			f.position.y=.114+f.scale.y*.159
func nearest():
	var forward=-g.cam.global_basis.z
	for i in BUSHES.size():
		var p=BUSHES[i]+Vector3.UP*.69
		if found[i]<=0 and p.distance_to(g.eye())<2.01 and forward.dot(g.cam.position.direction_to(p))>.82:return "bush"+str(i)
	for p in TREES:
		if p.distance_to(g.pawn.position)<1.54 and (p!=STUMP or g.cast(g.eye(),p+Vector3.UP*.89).is_empty()):return "bark"
	return ""
func near_camp():
	return fuel>0. and camp.position.distance_to(g.pawn.position)<2.2
func gather(which):
	if which=="bark":
		bark+=1;g.notify("收集树皮  × "+str(bark))
	else:
		var id=g.kit.free_of("pole")
		var where=g.bag_slot()
		if not id or not where:g.notify("请先腾出物品格");return
		var i=int(which.substr(4))
		if found[i]>0:return
		found[i]=80.;long_wood+=1;g.slots[id]=where;g.refresh()
		g.notify("长树枝  × "+str(long_wood)+"     双击长木棍折成两段")
func split(preferred=""):
	if long_wood<1:g.notify("靠近灌木，按 F 收集长树枝");return
	var id=g.active if g.active.begins_with("pole") else g.kit.first("pole")
	if preferred:id=preferred
	if not id.begins_with("pole") or not g.owns(id):return
	g.consume(id)
	long_wood-=1;twigs+=2
	g.notify("短树枝  × "+str(twigs)+"     Tab  堆放或添柴")
func stack():
	if twigs<1:g.notify("需要短树枝，先在灌木旁收集长枝");return
	if fuel==0.:
		if twigs<2:g.notify("建立火堆需要两根短树枝");return
		var site=g.pawn.position+Vector3.FORWARD.rotated(Vector3.UP,g.yaw)*1.266
		if g.inside() or g.life.enclosed() or g.kit.covered_pixel(site) or absf(site.y)>.12 or (absf(site.x)<4.49 and absf(site.z)<4.43) or not g.cast(g.eye(),site+Vector3.UP*.2).is_empty():
			g.notify("请在户外平坦空地堆放");return
		site.y=.052;camp.position=site
	elif not near_camp():g.notify("请回到已有火堆添柴");return
	var amount=mini(twigs,2)
	fuel+=amount*45.;twigs-=amount;refresh_camp()
	g.notify("火堆   "+str(ceili(fuel))+" 秒    F  点燃或熄灭")
func spark():
	if not near_camp():g.notify("先在身前堆放树枝，或走近已有火堆");return
	if not burning and not g.life.has_lighter():
		if bark==0 or twigs==0:g.notify("需要打火机，或一份树皮和一根短枝");return
		bark-=1;twigs-=1
	burning=not burning;refresh_camp()
	g.notify("火堆已点燃" if burning else "火堆已熄灭")
func save_data():
	return {"fuel":fuel,"fire":burning,"xyz":[camp.position.x,camp.position.y,camp.position.z],"timers":found,"long":long_wood,"short":twigs,"bark":bark,"ages":ages,"clocks":clocks}
func restore(d):
	fuel=d.fuel;burning=d.fire;camp.position=Vector3(d.xyz[0],d.xyz[1],d.xyz[2])
	found=d.timers;long_wood=int(d.long);twigs=int(d.short);bark=int(d.bark);ages=d.ages;clocks=d.clocks
	for id in ages:color_fruit(id)
	refresh_camp()
