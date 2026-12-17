extends Node3D
var g
var z
var homes=[]
var stoves=[]
var hounds=[]
var dead=[]
var chopped=[0.,0.,0.,0.]
var cooking=0.
var roast_id=""
var tempo=0.
var stove_index=-1
var bite=AudioStreamPlayer.new()
var sounds=[]
var ready_heat=false
func setup(game):
	g=game;z=g.zone
	add_child(bite)
	for i in range(1,8):sounds.append(AudioStreamOggVorbis.load_from_file("res://art/crunch."+str(i)+".ogg"))
	furnace(Vector3(3.48,0.,.94),-PI*.5)
	for side in [1,-1]:
		for i in range(-2,3):
			if side==1 and i==0:continue
			cabin(Vector3(12.7*i if side==1 else 13.*i,0.,-2. if side==1 else 24.5),side)
	for p in [Vector3(4,0,11.5),Vector3(-3,0,16.5),Vector3(11,0,13)]:
		var rabbit=z.fit("hare",self,p,.515)
		hounds.append([rabbit,p,2]);dead.append(false)
	for i in 12:
		var a=i*TAU/12.
		var rock=z.fit("rock",g.wild.camp,Vector3(.44*cos(a),-.036,.44*sin(a)),.118+.032*sin(i*5.),a)
		rock.scale.x=1.45
func _exit_tree():
	bite.stop();bite.stream=null
func sound(id):
	var index=0
	if id in g.wild.ages:index=int(id[5])
	elif id.begins_with("can"):index=4 if id!="can_b" else 5
	else:index=6
	bite.stream=sounds[index];bite.pitch_scale=[1.07,.96,1.2,.94,.72,.86,.78][index]
	bite.volume_db=-10.;bite.play(.013)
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
		z.box(Vector3(0,3.63,1.96*a),Vector3(8.62,.185,4.35),"aeaead","snow",false,r).rotation.x=.321*a
		z.box(Vector3(0,3.63,1.96*a),Vector3(8.62,.17,4.28),"4e4740","wood",false,r).rotation.x=.321*a
		for y in [.26,.59,2.61,2.88]:z.box(Vector3(a*2.32,y,3.631),Vector3(3.24,.032,.038),"332f2e","wood",false,r)
	z.box(Vector3(0,1.47,-3.52),Vector3(8,2.94,.17),tint,"wood",true,r)
	z.box(Vector3(0,2.725,3.52),Vector3(1.4,.49,.185),tint,"wood",true,r)
	z.box(Vector3(0,-.021,0),Vector3(8,.06,7.),"776558","wood",false,r)
	z.box(Vector3(0,2.955,0),Vector3(8.33,.13,7.48),"433635","wood",true,r)
	for j in 10:
		z.box(Vector3(0,3.+.135*j,0),Vector3(8.-.78*j,.14,7.19),tint,"wood",false,r)
	z.box(Vector3(-.796,1.21,2.83),Vector3(.11,2.42,1.35),"604837","wood",true,r)
	z.fit("couch_green",r,Vector3(-2.28,0,-2.72),.95,0,true)
	z.fit("desk1_weathered",r,Vector3(-2.36,0,.19),.82,0,true)
	z.fit("armchair_red",r,Vector3(-2.46,0,1.72),.94,PI-.38,true)
	z.fit("mug",r,Vector3(-2.33,.83,.19),.115)
	z.box(Vector3(-.5,.017,-.35),Vector3(2.9,.013,3.37),"6f3833","cloth",false,r)
	z.light(p+Vector3(0,2.6,0),1.,5.1,"ffc890")
	if homes.size()<=8:
		furnace(r.to_global(Vector3(2,0,-2.92)),r.rotation.y)
		z.box(Vector3(2,4.,-2.9),Vector3(.54,2.08,.54),"624538","concrete",false,r)
func furnace(p,heading):
	var room=z.put("hearth",p.x,p.z,1.27,0.,heading)
	var front=Vector3.BACK.rotated(Vector3.UP,heading)
	z.collide(self,p+Vector3.UP*.629,Vector3(.89,1.258,1.31) if absf(front.x)>.8 else Vector3(1.31,1.258,.89))
	z.box(Vector3(0,2.03,-.154),Vector3(.216,1.62,.216),"463e39","steel",false,room)
	var flame=g.wild.embers.duplicate()
	room.add_child(flame);flame.position=Vector3(0,.306,.068);flame.scale=Vector3(.94,.8,.96);flame.hide()
	var light=z.light(p+front*.61+Vector3.UP*.56,2.4,5.5,"ff9e52")
	light.hide()
	var logs=Node3D.new();room.add_child(logs)
	for a in [-1,1]:
		var stick=z.fit("logpiece",logs,Vector3(.25*a,.405,.069*a),.49)
		stick.rotation.z=a*PI*.5
	logs.hide()
	stoves.append({"p":p+front*.53,"f":0.,"kind":false,"loaded":false,"on":false,"light":light,"flame":flame,"logs":logs})
func enclosed():
	for p in homes:
		if absf(p.x-g.pawn.position.x)<3.98 and absf(p.z-g.pawn.position.z)<3.52:return true
	return false
func nearby():
	for i in stoves.size():
		var p=stoves[i].p
		if g.pawn.position.distance_to(p)<1.93 and g.cast(g.eye(),p+Vector3.UP*.72,[g.pawn]).is_empty():return i
	return -1
func warm():
	if g.wild.burning and g.wild.near_camp() and g.cast(g.eye(),g.wild.camp.position+Vector3.UP*.35,[g.pawn]).is_empty():return true
	var i=nearby()
	return i>=0 and stoves[i].on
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
				if not g.owns("lighter") and not g.owns("flip"):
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
func gather_tree():
	if g.active=="knife":g.wild.gather("bark");return
	if g.active!="axe":g.notify("树旁需要合适的采集工具");return
	for i in 4:
		var pos=g.wild.TREES[i]
		if pos.distance_to(g.pawn.position)>1.8:continue
		if chopped[i]>0.:g.notify("这棵树暂时无法继续采集");return
		var id=g.kit.free_of("log")
		if id:
			drop(id,pos+Vector3(.51,.01,.26));chopped[i]=70.
			g.notify("木材落在树旁")
		return
func drop(id,p):
	g.slots[id]="world";g.drops[id].position=p;g.drops[id].show()
func hit():
	for i in hounds.size():
		if dead[i]:continue
		var p=hounds[i][0].position
		if p.distance_to(g.pawn.position)>2.25 or -g.cam.global_basis.z.dot(g.cam.position.direction_to(p+Vector3.UP*.26))<.55:continue
		if not g.cast(g.eye(),p+Vector3.UP*.25,[g.pawn]).is_empty():continue
		hounds[i][2]-=1 if g.active=="" else 2
		if hounds[i][2]<=0:
			dead[i]=true;hounds[i][0].hide()
			drop("meat"+str(i),p+Vector3.UP*.035)
			g.notify("附近有生肉")
		return
func tick(dt):
	tempo+=dt
	for i in 4:chopped[i]=maxf(0,chopped[i]-dt)
	for s in stoves:
		if not s.on:continue
		s.f=maxf(0,s.f-dt);s.light.light_energy=3.3+.52*sin(tempo*14.)
		s.flame.scale.y=.8+.12*sin(tempo*11.)
		if s.f==0.:s.kind=false;s.loaded=false;s.on=false;sync_stove(s)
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
	for i in stoves.size():
		var s=stoves[i];s.f=d.fires[i][0];s.kind=d.fires[i][1];s.on=d.fires[i][2];s.loaded=d.fires[i][3];sync_stove(s)
	dead=d.dead;chopped=d.timers
	for i in dead.size():
		hounds[i][0].visible=not dead[i];hounds[i][2]=2
	for id in d.drops:
		var v=d.drops[id];g.drops[id].position=Vector3(v[0],v[1],v[2])
