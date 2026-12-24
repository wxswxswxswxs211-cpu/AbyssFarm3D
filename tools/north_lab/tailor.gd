extends RefCounted
const WORN=["top","legs","feet","hands","head","face","belt","pack","back1","back2"]
const GROUPS=["top","legs","pack"]
const GEAR={"cap":"head","mask":"face","glove":"hands","torch":"belt","shirt":"top","trousers":"legs","shoes":"feet","boots":"feet","ruck":"pack","sling1":"back1","sling2":"back2"}
const STATES=["干燥","微湿","中等湿","湿透了"]
var g
var wet={}
var soles={}
var home={}
var back=[]
var cloths=[]
var storage=[]
var temperature=36.8
var phase=0.
var outdoors=false
var raining=false
var shelter=false
var rain:CPUParticles3D
var flakes:CPUParticles3D
var previous=Vector3.ZERO
var marks=""
var clock=0.
var next_weather=150.
var walk_total=0.
func add(id,name_,mesh,h,where="used",p=Vector3.ZERO,slot=""):
	g.WORLD[id]=[name_,mesh,p,h]
	storage.append(id)
	g.slots[id]=where
	if slot!="":home[id]=slot
	if slot in ["top","legs","hands","feet","head"]:wet[id]=0.
	if slot=="feet":soles[id]=100.
func setup(game):
	g=game
	home=GEAR.duplicate()
	wet={"glove":0.,"cap":0.}
	add("paper","街区地图","chart",.032,"world",Vector3(1.34,.884,-.204))
	add("shirt","短袖上衣","fold_red",.098,"top",Vector3.ZERO,"top")
	add("trousers","短裤","fold_pants",.10,"legs",Vector3.ZERO,"legs")
	add("shoes","运动鞋","sneakers",.126,"feet",Vector3.ZERO,"feet")
	add("boots","皮靴","boots",.171,"world",Vector3(-1.45,.02,1.83),"feet")
	add("ruck","帆布背包","ruck",.504,"world",Vector3(-1.96,.03,1.18),"pack")
	add("sling1","长枪 A","sling1",.913,"world",Vector3(-3.45,.02,1.85),"back1")
	add("sling2","长枪 B","sling2",1.04,"world",Vector3(-3.42,.02,2.14),"back2")
	add("knife","小刀","utility",.233,"world",Vector3(-.52,.854,-.95))
	add("axe","消防斧","tool_fire_axe",.805,"world",Vector3(-1.24,.035,2.75))
	for i in 6:
		var n=str(i)
		var pos=[Vector3(-1.32,.016,1.37),Vector3(-1.69,.017,1.51),Vector3(-1.05,.016,1.87),Vector3(-12.9,.035,-1.),Vector3(13.6,.035,-2.),Vector3(1.4,.035,24.)][i]
		add("cloth"+n,["蓝衬衣","绿外套","旧上衣"][i%3],["fold_blue","fold_green","fold_red"][i%3],.105,"world",pos,"top")
		add("gauze"+n,"白色绷带","gauze",.042)
		add("mitt"+n,"布手套","mitts",.095,"used",Vector3.ZERO,"hands")
		add("wrap"+n,"裹脚布","wraps",.124,"used",Vector3.ZERO,"feet")
		add("pole"+n,"长木棍","pole",1.13)
		add("spear"+n,"简易木矛","skewer",1.13)
		add("meat"+n,"生肉","venison",.073)
		add("spit"+n,"生肉串","spit",1.13)
		add("supper"+n,"烤肉串","supper",1.13)
		add("log"+n,"木材","logpiece",.411)
	for id in wet:
		if home[id] in ["top","legs"]:cloths.append(id)
	previous=g.START
	rain=CPUParticles3D.new()
	rain.amount=770
	rain.lifetime=.83
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(8.,.7,8.)
	rain.direction=Vector3(.09,-1,0)
	rain.spread=2.
	rain.initial_velocity_min=10.
	rain.initial_velocity_max=13.
	rain.gravity=Vector3(0,-3.,0)
	var streak=QuadMesh.new()
	streak.size=Vector2(.006,.122)
	rain.angle_min=-7.;rain.angle_max=-4.
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	# The screen-reading PSX quad also uses the transparent pass. Draw
	# precipitation after that quad without disabling the depth test.
	mat.render_priority=2
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance=.86
	mat.distance_fade_max_distance=2.42
	mat.albedo_color=Color(.68,.76,.86,.29)
	streak.material=mat;rain.mesh=streak
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting=false
	g.add_child(rain)
	flakes=CPUParticles3D.new()
	flakes.emitting=false
	flakes.amount=1460
	flakes.lifetime=4.6
	flakes.preprocess=2.6
	flakes.local_coords=false
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(11.,1.45,11.)
	flakes.direction=Vector3(-.43,-1.,.14)
	flakes.spread=16.
	flakes.initial_velocity_min=1.23
	flakes.initial_velocity_max=1.94
	flakes.gravity=Vector3(-.076,-.152,0.)
	flakes.scale_amount_min=.36
	flakes.scale_amount_max=1.08
	flakes.angle_min=-45.
	flakes.angle_max=45.
	flakes.angular_velocity_min=-74.
	flakes.angular_velocity_max=74.
	var flake=QuadMesh.new()
	flake.size=Vector2(.024,.019)
	var ice=mat.duplicate()
	ice.albedo_color=Color(.82,.87,.91,.57)
	var edge=GradientTexture2D.new()
	edge.width=8;edge.height=8
	edge.fill=GradientTexture2D.FILL_RADIAL
	edge.fill_from=Vector2(.5,.5);edge.fill_to=Vector2(1.,.5)
	edge.gradient=Gradient.new()
	edge.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	edge.gradient.offsets=PackedFloat32Array([0.,.58,1.])
	ice.albedo_texture=edge
	flake.material=ice;flakes.mesh=flake
	flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(flakes)
func equipped(slot):
	var id=g.slots.find_key(slot)
	return id if id!=null else ""
func bins(index):
	var out=[]
	if equipped(GROUPS[index]):
		for i in (18 if index==2 else 12):out.append("p"+str(index*12+i))
	return out
func space(except=""):
	for i in 3:
		if GROUPS[i]==except:continue
		for key in bins(i):
			if key not in g.slots.values():return key
	return ""
func allowed(id,key):
	if key in ["back1","back2"]:return id in ["sling1","sling2"]
	if key in WORN:return home.get(id,"")==key
	if key.begins_with("p") and key.substr(1).is_valid_int():
		var num=int(key.substr(1))
		return num>=0 and num<42 and key in bins(mini(2,num/12))
	return false
func relocate(id,target):
	var old=g.slots[id]
	var other=equipped(target)
	if old==target:return true
	if not allowed(id,target):return false
	if other:
		if old=="world":
			old=space()
			if old=="":return false
		if not allowed(other,old):return false
	# Rehome contents only when the actual container goes away. Never spill into its own cells.
	var proposed=g.slots.duplicate()
	if other:proposed[other]=old
	proposed[id]=target
	for i in 3:
		if GROUPS[i] in proposed.values():continue
		for j in (18 if i==2 else 12):
			var code="p"+str(i*12+j)
			var displaced=proposed.find_key(code)
			if displaced==null:continue
			var spare=""
			for k in 3:
				if not GROUPS[k] in proposed.values():continue
				for s in (18 if k==2 else 12):
					var at="p"+str(12*k+s)
					if not at in proposed.values():spare=at;break
				if spare!="":break
			if spare=="":return false
			proposed[displaced]=spare
	g.slots=proposed
	if (target in WORN and g.active==id) or (old in WORN and g.active==other):g.active=""
	return true
func select(id):
	if not g.owns(id) or g.lock!="":return false
	var where=g.slots[id]
	if where in WORN and not where.begins_with("back"):
		var dest=space(where)
		if not dest or not relocate(id,dest):
			info("剩余空间不足，先腾出其他衣物格")
			return false
	g.active=id
	g.refresh()
	return true
func info(message):
	g.notify(message)
	if g.inspection:g.ui.tips.text=message
func free_of(prefix):
	for i in 6:
		var id=prefix+str(i)
		if g.slots[id]=="used":return id
	return ""
func count(prefix):
	var total=0
	for id in storage:
		if id.begins_with(prefix) and g.owns(id):total+=1
	return total
func first(prefix):
	for id in storage:
		if id.begins_with(prefix) and g.owns(id):return id
	return ""
func replace_one(id,result):
	if not g.owns(id) or g.slots[id] in WORN or result=="" or g.slots[result]!="used":return false
	var key=g.slots[id]
	g.slots[id]="used";g.slots[result]=key
	if g.active==id:g.active=result
	for j in 5:
		if g.quick[j]==id:g.quick[j]=result
	return true
func recipe(id,tool):
	if not g.owns(tool) or not g.owns(id) or id!=g.active or g.slots[id] in WORN:return ""
	if tool=="knife" and id in cloths:return "cut"
	if tool=="knife" and id.begins_with("pole"):return "spear"
	if id.begins_with("spear") and tool.begins_with("meat"):return "spit"
	if id.begins_with("meat") and tool.begins_with("spear"):return "spit"
	return ""
func combine(tool,id):
	var how=recipe(id,tool)
	if how=="":return false
	if how=="cut":
		g.ui.cut_target=id;g.ui.redraw_bag()
		return true
	var output=free_of(how)
	if not replace_one(id,output):info("暂时没有可用的制作位置");return true
	if how=="spit":g.consume(tool)
	else:g.wild.long_wood=count("pole")
	g.refresh();info("已制作  "+g.label(output))
	return true
func cut(id,kind):
	if kind not in ["gauze","mitt","wrap"] or recipe(id,"knife")!="cut":return false
	var out=free_of(kind)
	if not replace_one(id,out):return false
	if wet.has(out):wet[out]=wet[id]
	if soles.has(out):soles[out]=100.
	g.ui.cut_target=""
	g.refresh();info("获得  "+g.label(out))
	return true
func stage(id):
	var n=wet.get(id,0.)
	return 3 if n>=70. else 2 if n>=35. else 1 if n>0. else 0
func wring():
	var id=g.active
	if not wet.has(id) or g.slots[id] in WORN:return false
	if home[id]=="feet":info("鞋子只能靠火烘干");return false
	if stage(id)<2:info("衣物已无法再拧干，靠火烘干");return false
	wet[id]=12.
	g.refresh();info("已拧至微湿")
	return true
func wettest():
	var high=0
	for id in wet:
		if g.slots[id] in WORN:high=maxi(high,stage(id))
	return high
func cooling(level:int,indoors:bool,hot:bool)->float:
	if hot:return .19
	if indoors:return .024 if level==0 else -.005*level
	var chill=1.-g.zone.shift.daylight
	var insulation=0.
	for id in wet:
		if not g.slots[id] in WORN:continue
		var rating=0.
		match g.slots[id]:
			"head":rating=.26
			"hands":rating=.18 if id=="glove" else .09
			"feet":rating=.16 if g.WORLD[id][1]=="boots" else .06
			"top":rating=.41 if g.WORLD[id][1]=="fold_green" else .19 if id.begins_with("cloth") else .07
			"legs":rating=.06
		insulation+=rating*(1.-.8*float(wet[id])*.01)
	var cold=chill*(.018-.021*minf(1.,insulation))
	return .023*(1.-chill)-cold if level==0 else -.014*level-cold

# Old saves record precipitation and time. Derive its phase from the sun
# so reloading at dusk does not force an extra weather roll.
func snowing():
	return raining and g.zone.shift.daylight<.45

func tick(dt):
	next_weather-=dt
	if next_weather<=0:weather(not raining)
	clock-=dt
	if clock<=0:
		clock=.14
		var a=g.eye()
		shelter=not g.cast(a,a+Vector3.UP*30.,[g.pawn]).is_empty()
	outdoors=raining and not shelter
	rain.position=g.pawn.position+Vector3.UP*8.1
	var snowy=snowing()
	rain.visible=outdoors and not snowy
	rain.emitting=rain.visible
	flakes.position=g.pawn.position+Vector3(1.7,5.8,-.62)+g.pawn.velocity.slide(Vector3.UP)*1.46
	flakes.visible=outdoors and snowy
	flakes.emitting=flakes.visible
	var hot=g.life.warm()
	var distance=Vector2(previous.x,previous.z).distance_to(Vector2(g.pawn.position.x,g.pawn.position.z))
	previous=g.pawn.position
	if distance<1. and g.pawn.is_on_floor():wear(distance)
	for id in wet:
		var worn=g.slots[id] in WORN
		if not worn and g.active!=id:continue
		if outdoors:wet[id]=minf(100,wet[id]+dt*2.6)
		if hot:wet[id]=maxf(0,wet[id]-dt*6.)
		elif not outdoors and home[id]!="feet":wet[id]=maxf(0,wet[id]-dt*.14)
	var level=wettest()
	var before=temperature
	temperature=clampf(temperature+dt*cooling(level,g.inside() or g.life.enclosed(),hot),32.,36.8)
	if before>=35. and temperature<35.:
		g.notify("体温过低    进屋避风，靠火烘干衣物",5.)
	if temperature<34.5:
		phase+=dt
		if phase>8.:g.hp=maxi(1,g.hp-1);phase=0.
	else:phase=0.
	var state=""
	for id in wet:
		if g.slots[id] in WORN:state+=str(stage(id))
	if state!=marks:marks=state;garments()
func weather(on):
	var snow=snowing()
	raining=on
	next_weather=105. if on else 180.
	clock=0.
	if on:g.notify("开始下雪了，进屋避寒" if snowing() else "开始下雨了，寻找屋顶避雨")
	else:g.notify("雪停了" if snow else "雨停了")
func wear(metres):
	var id=equipped("feet")
	if not id or metres<=0:return
	walk_total+=metres
	soles[id]=maxf(0.,soles[id]-metres*100./(2500. if id.begins_with("wrap") else 40000. if g.WORLD[id][1]=="boots" else 25000.))
	if soles[id]<=0.:
		g.consume(id);info("鞋子已经磨坏")
func attach():
	back.clear()
	var spine=BoneAttachment3D.new()
	g.rig.add_child(spine);spine.bone_name="spine_03"
	var rest=g.rig.get_bone_global_rest(g.rig.find_bone("spine_03")).affine_inverse()
	for i in 3:
		var id=["ruck","sling1","sling2"][i]
		var offset=[Vector3(0,1.014,-.221),Vector3(-.158,.81,-.255),Vector3(.154,.8,-.255)][i]
		var prop=g.zone.fit(id,spine,rest*offset,g.WORLD[id][3])
		prop.basis=rest.basis*Basis(Vector3.BACK,[0.,.136,-.136][i])
		if i==0:prop.basis=rest.basis*Basis(Vector3.UP,PI)
		else:
			# Keep the leather keepers on the gun node so drawing it hides
			# both loops. The imported barrels sit off the mesh centre line.
			for high in [false,true]:
				var x=(.072 if i==1 else .044) if high else (.043 if i==1 else .019)
				var y=(.486 if i==1 else .552) if high else (.265 if i==1 else .319)
				var span=.095 if high else .136
				g.zone.box(Vector3(x,y,-.026),Vector3(span,.034,.012),"60432e","cloth",false,prop)
				for end in [-1.,1.]:
					g.zone.box(Vector3(x+end*(span-.012)*.5,y,.032),Vector3(.012,.034,.117),"503823","cloth",false,prop)
				g.zone.box(Vector3(x,y,-.035),Vector3(.032,.025,.009),"a38d63","steel",false,prop)
		back.append(prop)
func garments():
	g.guns.arms_palette.update(g)
	var shirt=equipped("top")
	var pants=equipped("legs")
	var feet=equipped("feet")
	var hands=equipped("hands")
	var c=g.looks.TOP[int(g.looks.profile().shirt)] if shirt=="shirt" else "b9afa2" if not shirt else ["395678","44664c","9b4532"][int(shirt.right(1))%3]
	var colors={"Shirt":[c,shirt],"Jacket":[c,shirt],"Shorts":[g.looks.BOTTOM[int(g.looks.profile().shirt)] if pants else "54565c",pants]}
	for m in [g.skin,g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]]:
		for i in m.mesh.get_surface_count():
			var mat=m.mesh.surface_get_material(i).resource_name
			if mat=="Gloves":
				m.set_surface_override_material(i,g.zone.surf("402f26" if hands=="glove" else "d2c6a6","cloth") if hands else null)
			if m!=g.skin:continue
			if mat in colors:
				var pair=colors[mat]
				m.set_surface_override_material(i,g.zone.surf(Color(pair[0]).darkened(.125*stage(pair[1])).to_html(false),"cloth"))
			elif mat.begins_with("char_tex") or mat=="Shoes":
				var shoe="654534" if feet and g.WORLD[feet][1]=="boots" else "c6b88b" if feet.begins_with("wrap") else "b97f67" if feet=="" else "f2eedc"
				m.set_surface_override_material(i,g.zone.surf(Color(shoe).darkened(.14*stage(feet)).to_html(false),"cloth"))
	for i in 3:
		var id=["ruck","sling1","sling2"][i]
		if i==0:id=equipped("pack")
		back[i].visible=not id.is_empty() and g.slots[id] in ["pack","back1","back2"] and g.active!=id
		if i:
			var side=-1. if g.slots[id]=="back1" else 1.
			var rest=g.rig.get_bone_global_rest(g.rig.find_bone("spine_03")).affine_inverse()
			var packed=back[0].visible
			var lane=.149 if packed else .105
			var centre=.031 if i==1 else .008
			back[i].position=rest*Vector3(lane*side-centre,.902 if i==1 else .846,-.37 if packed else -.146)
			back[i].basis=rest.basis*Basis(Vector3.BACK,.089-.021*side)
func data():
	return {"wet":wet,"soles":soles,"temp":temperature,"rain":raining,"weather":next_weather,"walk":walk_total}
func restore(d):
	wet=d.wet;soles=d.soles;temperature=d.temp;raining=d.rain;next_weather=d.weather;walk_total=d.walk
	previous=g.pawn.position;clock=0.
