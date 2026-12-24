extends Node3D
const HUT=preload("res://road_hut.gd")
const LIGHTERS=["lighter","flip","lighter_hut","lighter_works"]
var g
var z
var homes=[]
var stoves=[]
var residual=[]
var hounds=[]
var dead=[]
var chopped=[0.,0.,0.,0.,0.]
var cooking=0.
var roast_id=""
var tempo=0.
var stove_index=-1
var bite=AudioStreamPlayer.new()
var sounds=[]
var ready_heat=false
var crackle=AudioStreamPlayer3D.new()
func setup(game):
	g=game;z=g.zone
	add_child(bite)
	add_child(crackle)
	crackle.stream=preload("res://hearth_audio.gd").make_loop()
	crackle.max_distance=6.
	crackle.volume_db=-9.
	crackle.unit_size=1.55
	for i in range(1,8):sounds.append(AudioStreamOggVorbis.load_from_file("res://art/crunch."+str(i)+".ogg"))
	furnace(Vector3(3.48,0.,.94),-PI*.5)
	for side in [1,-1]:
		for i in range(-2,3):
			if side==1 and i==0:continue
			cabin(Vector3(12.7*i if side==1 else 13.*i,0.,-2. if side==1 else 24.5),side)
	# Append only. P3J stored indices 0..8 and P3K added the sewing room at 9.
	furnace(preload("res://housing_block.gd").ENTRY+Vector3(2.86,3.2,-3.76),PI*.5)
	furnace(HUT.STOVE,HUT.HEADING)
	var smoke=HUT.flue()
	add_child(smoke)
	stoves.back().smoke=smoke
	furnace(preload("res://boiler_room.gd").HEARTH,PI)
	for p in [Vector3(4,0,11.5),Vector3(-3,0,16.5),Vector3(11,0,13)]:
		var rabbit=z.fit("hare",self,p,.515)
		hounds.append([rabbit,p,2]);dead.append(false)
	for i in 12:
		var a=i*TAU/12.
		var rock=z.fit("rock",g.wild.camp,Vector3(.44*cos(a),-.036,.44*sin(a)),.118+.032*sin(i*5.),a)
		rock.scale.x=1.45
func _exit_tree():
	bite.stop();bite.stream=null
	crackle.stop();crackle.stream=null
func sound(id):
	var index=0
	if id in g.wild.ages:index=int(id[5])
	elif id.begins_with("can"):index={"tin0":4,"tin3":5,"tin6":2}[g.WORLD[id][1]]
	else:index=6
	bite.stream=sounds[index];bite.pitch_scale=[1.07,.96,1.2,.94,.72,.86,.78][index]
	if id.begins_with("can") and g.WORLD[id][1]=="tin6":bite.pitch_scale=.83
	bite.volume_db=-9.;bite.play(.013)
func cabin(p,s):
	homes.append(p)
	var r=Node3D.new();z.add_child(r);r.position=p
	r.set_meta("street_asset","Building_Cabin")
	if s<0:r.rotation.y=PI
	var tint=["746a60","495957","635852","5a6665"][homes.size()%4]
	for a in [-1,1]:
		z.box(Vector3(3.94*a,1.48,0),Vector3(.19,2.96,7.1),tint,"wood",true,r)
		z.box(Vector3(a*2.32,1.48,3.52),Vector3(3.24,2.96,.185),tint,"wood",true,r)
		z.box(Vector3(2.38*a,1.58,3.63),Vector3(1.52,1.41,.07),"2a3135","steel",false,r)
		for dx in [-.75,0.,.75]:z.box(Vector3(2.38*a+dx,1.58,3.69),Vector3(.086,1.64,.075),"b7afa1","wood",false,r)
		for y in [.83,1.9,2.32]:z.box(Vector3(2.38*a,y,3.69),Vector3(1.7,.084,.099),"b7afa1","wood",false,r)
		z.box(Vector3(0,3.71,1.98*a),Vector3(8.63,.092,4.26),"d7d9d4","snow",false,r).rotation.x=.321*a
		z.box(Vector3(0,3.589,1.96*a),Vector3(8.62,.174,4.28),"4e4740","wood",false,r).rotation.x=.321*a
		for y in [.21,.48,.72,2.55,2.78]:z.box(Vector3(a*2.32,y,3.61),Vector3(3.24,.022,.038),"423b33","wood",false,r)
		z.box(Vector3(a*2.38,.80,3.75),Vector3(1.8,.09,.25),"695b4a","wood",false,r)
		z.box(Vector3(a*2.38,.865,3.76),Vector3(1.75,.045,.24),"c0c7c5","snow",false,r)
		z.box(Vector3(3.96*a,1.48,3.58),Vector3(.15,2.96,.15),"453e35","wood",false,r)
		z.box(Vector3(2.33*a,.103,3.604),Vector3(3.26,.24,.154),"706859","concrete",false,r)
		z.box(Vector3(a*.73,1.225,3.65),Vector3(.121,2.45,.112),"87745f","wood",false,r)
	z.box(Vector3(0,2.45,3.65),Vector3(1.58,.115,.11),"87745f","wood",false,r)
	z.box(Vector3(0,.04,3.84),Vector3(1.66,.094,.65),"594b3e","wood",false,r)
	z.box(Vector3(0,4.397,0),Vector3(8.72,.121,.32),"c7cfce","snow",false,r)
	# The ridge runs along X. Close the two ends under the sloping roof.
	for a in [-1,1]:
		for i in 8:
			z.box(Vector3(3.94*a,3.045+.14*i,0),Vector3(.16,.141,6.81-.84*i),tint,"wood",false,r)
	var metal=["3a5259","6b3329","385044"][homes.size()%3]
	z.box(Vector3(1.131,1.275,3.704),Vector3(.398,.444,.182),metal,"steel",false,r)
	z.box(Vector3(1.131,1.504,3.704),Vector3(.432,.051,.23),"c9d3cf","snow",false,r)
	z.box(Vector3(1.131,1.396,3.799),Vector3(.32,.046,.01),"1a1818","",false,r)
	z.box(Vector3(1.131,1.244,3.8),Vector3(.178,.06,.011),"baaa8c","",false,r)
	z.box(Vector3(0,1.47,-3.52),Vector3(8,2.94,.17),tint,"wood",true,r)
	z.box(Vector3(0,2.725,3.52),Vector3(1.4,.49,.185),tint,"wood",true,r)
	z.box(Vector3(0,-.021,0),Vector3(8,.06,7.),"776558","wood",false,r)
	z.box(Vector3(0,2.955,0),Vector3(8.33,.13,7.48),"433635","wood",true,r)
	g.street.add_door(r)
	z.fit("couch_green",r,Vector3(-2.28,0,-2.72),.95,0,true)
	z.fit("desk1_weathered",r,Vector3(-2.36,0,.19),.82,0,true)
	z.fit("armchair_red",r,Vector3(-2.46,0,1.72),.94,PI-.38,true)
	z.fit("mug",r,Vector3(-2.33,.83,.19),.115)
	z.box(Vector3(-.5,.017,-.35),Vector3(2.9,.013,3.37),"6f3833","cloth",false,r)
	z.box(Vector3(0,2.817,0),Vector3(.08,.32,.08),"4a4440","steel",false,r)
	z.box(Vector3(0,2.644,0),Vector3(.32,.061,.32),"48534c","steel",false,r)
	z.box(Vector3(0,2.555,0),Vector3(.125,.119,.125),"ffdf9d","",false,r,true)
	z.light(p+Vector3(0,2.457,0),.84,4.28,"ffc890")
	if homes.size()<=8:
		furnace(r.to_global(Vector3(2,0,-2.92)),r.rotation.y)
		z.box(Vector3(2,3.77,-2.9),Vector3(.5,1.7,.5),"7e6354","brick",false,r)
		z.box(Vector3(2,4.628,-2.9),Vector3(.63,.102,.63),"5a4a40","concrete",false,r)
		z.box(Vector3(2,4.707,-2.9),Vector3(.642,.061,.642),"c1c7c2","snow",false,r)
func furnace(p,heading):
	var room=z.put("hearth",p.x,p.z,1.27,p.y,heading)
	var front=Vector3.BACK.rotated(Vector3.UP,heading)
	z.collide(self,p+Vector3.UP*.629,Vector3(.89,1.258,1.31) if absf(front.x)>.8 else Vector3(1.31,1.258,.89))
	z.box(Vector3(0,2.03,-.154),Vector3(.216,1.62,.216),"463e39","steel",false,room)
	var flame=g.wild.embers.duplicate()
	room.add_child(flame);flame.position=Vector3(0,.306,.068);flame.scale=Vector3(.94,.8,.96);flame.hide()
	var light=z.light(p+front*.57+Vector3.UP*.46,2.4,4.48,"ff9e52",true)
	light.hide()
	var logs=Node3D.new();room.add_child(logs)
	for a in [-1,1]:
		var stick=z.fit("logpiece",logs,Vector3(.25*a,.405,.069*a),.49)
		stick.rotation.z=a*PI*.5
	logs.hide()
	stoves.append({"p":p+front*.53,"f":0.,"kind":false,"loaded":false,"on":false,"light":light,"flame":flame,"logs":logs})
	residual.append(0.)
func enclosed():
	var feet:Vector3=g.pawn.position
	if feet.y<6.5 and preload("res://boiler_room.gd").BOUNDS.has_point(Vector2(feet.x,feet.z)):return true
	if feet.y<2.85 and HUT.BOUNDS.has_point(Vector2(feet.x,feet.z)):return true
	if preload("res://housing_block.gd").indoor(g.pawn.position):return true
	if preload("res://south_line.gd").interior(g.pawn.position):return true
	for p in homes:
		if absf(p.x-g.pawn.position.x)<3.98 and absf(p.z-g.pawn.position.z)<3.52:return true
	return false
func nearby():
	for i in stoves.size():
		var p=stoves[i].p
		if g.pawn.position.distance_to(p)<1.93 and g.cast(g.eye(),p+Vector3.UP*.72,[g.pawn]).is_empty():return i
	return -1
func room_heat()->float:
	var boost=0.
	for i in residual.size():
		if residual[i]<=0.:continue
		var p=stoves[i].p
		var distance=g.pawn.position.distance_to(p)
		if distance>6.3 or absf(g.pawn.position.y-p.y)>1.15:continue
		if g.cast(g.eye(),p+Vector3.UP*.72).is_empty():
			boost=maxf(boost,residual[i]*22.*(1.-smoothstep(2.,6.3,distance)))
	return boost
func warm():
	if g.wild.burning and g.wild.near_camp() and g.cast(g.eye(),g.wild.camp.position+Vector3.UP*.35,[g.pawn]).is_empty():return true
	var i=nearby()
	return i>=0 and stoves[i].on
func has_lighter():
	for id in LIGHTERS:
		if g.owns(id):return true
	return false
func fire_action(code):
	var i=nearby()
	if i<0:
		if code=="light":g.wild.spark()
		elif code=="tinder":g.wild.stack()
		elif g.wild.near_camp() and feed(code):g.wild.fuel+=180. if code=="log" else 25.;g.wild.refresh_camp()
		else:g.kit.info("先在户外堆放短枝，或靠近炉子")
		return
	var s=stoves[i]
	match code:
		"tinder":
			if g.wild.twigs<2:g.kit.info("需要两根短枝");return
			g.wild.twigs-=2;s.kind=true;s.f+=20.
		"light":
			if not s.on:
				if not s.kind or not s.loaded:g.kit.info("先放两根短枝，再加木材或树皮");return
				if not has_lighter():
					if g.wild.twigs<1 or g.wild.bark<1:g.kit.info("缺少打火机或自制火源");return
					g.wild.twigs-=1;g.wild.bark-=1
			s.on=not s.on
		_:
			if not feed(code):g.kit.info("找不到相应的燃料");return
			s.loaded=true;s.f+=180. if code=="log" else 35.
	sync_stove(s)
	g.kit.info("炉火  "+("燃烧中" if s.on else "未点燃")+"   "+str(ceili(s.f))+" 秒")
func feed(code):
	if code=="bark" and g.wild.bark>0:g.wild.bark-=1;return true
	if code=="log":
		var id=g.kit.first("log")
		if id:g.consume(id);return true
	return false
func sync_stove(s):
	s.light.visible=s.on;s.flame.visible=s.on;s.logs.visible=s.f>0
	if s.has("smoke"):s.smoke.emitting=s.on
func gather_tree():
	if g.active=="knife":g.wild.gather("bark");return
	if g.active!="axe":g.notify("树旁需要合适的采集工具");return
	for i in g.wild.TREES.size():
		var pos=g.wild.TREES[i]
		if pos.distance_to(g.pawn.position)>1.8:continue
		if chopped[i]>0.:g.notify("这棵树暂时无法继续采集");return
		var id=g.kit.free_of("log")
		if id:
			var offset=Vector3(.51,.01,.26)
			if pos==g.wild.STUMP:
				# Keep the cut piece on the reachable side of the stump.
				offset=(g.pawn.position-pos).slide(Vector3.UP).normalized()*1.013+Vector3.UP*.018
			drop(id,pos+offset);chopped[i]=70.
			g.notify("木材落在树旁")
		return
func drop(id,p):
	g.slots[id]="world";g.drops[id].position=p;g.drops[id].show()
func melee_target():
	# Aim from the player's body, not from the moving shoulder camera.
	var forward=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var feet:Vector3=g.pawn.position
	var eye:Vector3=g.eye()
	var chest=feet.lerp(eye,.72)
	var reach=2.25 if g.active.begins_with("spear") or g.active.begins_with("pole") else 1.59 if g.active=="axe" else 1.43
	var best=-1
	var nearest=INF
	for i in hounds.size():
		if dead[i]:continue
		var p:Vector3=hounds[i][0].position
		var target=p+Vector3.UP*.25
		var flat=(p-feet).slide(Vector3.UP)
		var ahead=flat.dot(forward)
		var distance=flat.length()
		if ahead<=0. or ahead<distance*.82 or distance>reach or distance>=nearest:continue
		if absf(p.y-feet.y)>.93 or target.distance_to(chest)>reach+.46:continue
		# Include the radius of a running hare at short range. Do not let a
		# clear camera ray bypass a low obstacle in the path of the weapon.
		var elevation=atan2(target.y-eye.y,distance)
		if absf(elevation-g.pitch)>.45+atan2(.18,distance):continue
		if g.cast(eye,target) or g.cast(chest,target):continue
		nearest=distance
		best=i
	return best

func hit():
	var i=melee_target()
	if g.encounter.melee(INF if i<0 else hounds[i][0].position.distance_to(g.pawn.position)):return
	if i<0:return
	hounds[i][2]-=1 if g.active=="" else 2
	if hounds[i][2]<=0:
		dead[i]=true;hounds[i][0].hide()
		drop("meat"+str(i),hounds[i][0].position+Vector3.UP*.035)
		g.notify("附近有生肉")
func tick(dt):
	g.street.tick_doors(dt)
	tempo+=dt
	for j in residual.size():
		var s=stoves[j]
		var on_time=minf(dt,s.f) if s.on else 0.
		residual[j]=maxf(0.,minf(1.,residual[j]+on_time/28.)-(dt-on_time)/100.)
	for i in chopped.size():chopped[i]=maxf(0,chopped[i]-dt)
	for s in stoves:
		if not s.on:continue
		s.f=maxf(0,s.f-dt);s.light.light_energy=2.05+.32*sin(tempo*14.)+.14*sin(tempo*23.)
		s.flame.scale.y=.8+.12*sin(tempo*11.)
		if s.f==0.:s.kind=false;s.loaded=false;s.on=false;sync_stove(s)
	# Reuse one local source and the same line-of-sight rules as warming.
	if warm():
		var i=nearby()
		crackle.position=stoves[i].p+Vector3.UP*.47 if i>=0 and stoves[i].on else g.wild.camp.position+Vector3.UP*.3
		if not crackle.playing:crackle.play()
	elif crackle.playing:crackle.stop()
	for i in hounds.size():
		if dead[i]:continue
		var rabbit=hounds[i][0];var a=tempo*.71+i*2.47
		rabbit.position=hounds[i][1]+Vector3(1.13*cos(a),.089*maxf(0.,sin(a*10)),.68*sin(a))
		rabbit.rotation.y=-a
	if roast_id!="":
		if g.active!=roast_id or not warm() or g.lock!="":
			cooking=0.;roast_id="";g.notify("已中断烤制")
		else:
			cooking+=dt
			if cooking>=6.:
				var ready=g.kit.free_of("supper")
				if g.kit.replace_one(roast_id,ready):g.refresh();g.notify("烤好了，长按左键食用")
				else:g.notify("没有可放置成品的位置")
				roast_id="";cooking=0.
func data():
	var fires=[]
	for s in stoves:fires.append([s.f,s.kind,s.on,s.loaded])
	var drops={}
	for id in g.kit.storage:
		if g.slots[id]=="world":
			var p=g.drops[id].position;drops[id]=[p.x,p.y,p.z]
	return {"fires":fires,"dead":dead,"timers":chopped,"drops":drops}
# Both historical audit releases wrote version 4, but had different stove tuples.
# Return a fresh canonical copy; callers must validate the rest of the save first.
static func normalize_stoves(rows: Array, count: int):
	if rows.size()!=count:return null
	var width=0
	var output=[]
	for row in rows:
		if not row is Array or row.size() not in [3,4]:return null
		if width==0:width=row.size()
		elif width!=row.size():return null
		var time_left=row[0]
		if (not time_left is float and not time_left is int) or not is_finite(float(time_left)) or time_left<0:return null
		if not row[1] is bool or not row[2] is bool:return null
		if width==4 and not row[3] is bool:return null
		# In 108, a stopped stove could relight only above 20 seconds.
		# An already burning stove must keep its flame even below that threshold.
		var loaded=row[3] if width==4 else (row[2] or time_left>20.)
		if row[2] and (time_left<=0 or not row[1] or not loaded):return null
		output.append([float(time_left),row[1],row[2],loaded])
	return output

func restore(d):
	cooking=0.;roast_id=""
	for j in residual.size():residual[j]=float(d.get("warmth",[])[j]) if d.has("warmth") else 0.
	for i in stoves.size():
		var s=stoves[i];s.f=d.fires[i][0];s.kind=d.fires[i][1];s.on=d.fires[i][2];s.loaded=d.fires[i][3];sync_stove(s)
	dead=d.dead;chopped=d.timers
	for i in dead.size():
		hounds[i][0].visible=not dead[i];hounds[i][2]=2
	for id in d.drops:
		var v=d.drops[id];g.drops[id].position=Vector3(v[0],v[1],v[2])
