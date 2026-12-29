extends SceneTree
# Kinematic checks use a fresh ordinary life and real collision geometry.
const S=preload("res://shore_watch.gd")
const P=preload("res://port_layout.gd")
const D=1./60.
var t=preload("res://checks.gd").new()
var g
var e
var counts={}
var finished={}
var proof=OS.get_environment("NORTH_QA_PROOF")
func _initialize():call_deferred("run")

func where(x,z):return P.ORIGIN+Vector3(x,.033,z)
func set_player(pos,angle=0.):
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=pos;g.first=true
	t.head(pos,angle,-.06)
func arrive(pos):
	set_player(pos)
	g.region.ensure(g)
	await t.wait_frames(3)
	e.near_outposts()
	await t.wait_frames(3)

func hall():
	var ids={}
	for roster in [S.CITY,S.DEPOT]:
		for id in roster:
			t.check(not ids.has(id) and not e.OUTPOSTS.has(id) and not e.PORT.WATCH.has(id) and not e.QUAY.BEATS.has(id) and e.outpost_kind(id)==S.kind(id),"independent ID "+id)
			ids[id]=true
	for q in [Vector2(93.,-8.),Vector2(-69.,8.),Vector2(369.,-10.),Vector2(433.,-20.),Vector2(996.,.0)]:
		var p=where(q.x,q.y)
		await arrive(p)
		for i in 22:e.near_outposts()
		t.check(e.blocks.live.size()<=S.MAX_ACTIVE,"population budget "+str(q))
		for id in e.blocks.live.keys():
			if id in counts:continue
			var z=e.outposts[id]
			var a=z.limits[0]
			var b=z.limits[1]
			counts[id]=true
			var mid=a.lerp(b,.5)
			set_player(mid+Vector3.BACK*18.)
			var start=z.corner
			var trip=false
			var complete=false
			var stable=true
			var dist=0.
			var old=z.position
			var n=0
			for j in 3800:
				z.tick(D)
				if j>10 and (absf(z.position.y-P.ORIGIN.y)>.145 or not z.is_on_floor()):stable=false
				dist+=z.position.distance_to(old)
				old=z.position
				n=j
				if z.corner!=start:trip=true
				if trip and z.corner==start:
					complete=true;break
			if not complete or not stable:
				print("BAD LOOP ",id," ",z.position-P.ORIGIN," target=",z.last_seen-P.ORIGIN," ",z.state," grounded=",stable," walk=",dist," corner=",z.corner)
			else:finished[id]=n
			t.check(stable and complete and dist>1.5,"round trip "+id)
		set_player(p)
	t.check(counts.size()==ids.size(),"all new routes reached "+str(ids.size()))
	print("LOOPS ",finished)
func retention():
	await arrive(where(95.,-8.))
	var tag="watch_queue"
	if not e.outposts.has(tag):
		t.check(false,"queue missing");return
	var sentry=e.outposts[tag]
	var other=e.outposts.watch_curbs
	var first=e.outposts.watch_median
	var torso=sentry.model.actor.find_children("*","MeshInstance3D",true,false)[0]
	var twin=e.outposts.watch_outlet.model.actor.find_children("*","MeshInstance3D",true,false)[0]
	t.check(torso.mesh==twin.mesh and sentry.model.sk!=e.outposts.watch_outlet.model.sk and sentry.model.cloth[0]!=e.outposts.watch_outlet.model.cloth[0],"shared cloth mesh, separate rig and material")
	var palette=sentry.model.dye
	var nurse=e.residents.port_clinic
	t.check(nurse.kind==sentry.kind and nurse.model.occupation!=sentry.model.occupation and nurse.model.dye!=palette,"jobs vary independently of attack kind")
	t.check(e.residents.watch_tea.model.occupation==nurse.model.Work.CHEF and e.residents.watch_tea.model.cuts==e.INFECTED.INNATE[3],"workwear preserves innate missing arm")
	sentry.damage("arm",19,true,1)
	other.damage("head",89,true)
	first.damage("leg",22,true,4)
	var health=sentry.hp
	var d={}
	e.save_into(d)
	t.check(e.valid(d) and d.infected.roam[tag][0]==health and d.infected.roam.watch_curbs[0]==0 and d.infected.cuts[tag]==1,"wounds and death use stable IDs")
	var bad=d.duplicate(true)
	bad.infected.roam[tag][0]=-10
	t.check(not e.valid(bad),"reject negative health")
	bad=d.duplicate(true)
	bad.infected.roam["watch_missing"]=[9,false,false]
	t.check(not e.valid(bad),"reject unknown beat")
	# Escaping the block does not delete a pursuer still alongside the player.
	var away=where(246.,-7.)
	sentry.position=away+Vector3.LEFT*6.
	sentry.investigate(away)
	await arrive(away)
	t.check(e.outposts.get(tag)==sentry and sentry.memory>0.,"no removal of close pursuer")
	await arrive(where(403.,-9.))
	t.check(not e.outposts.has(tag) and not is_instance_valid(sentry),"retire distant resident")
	var data={}
	e.save_into(data)
	t.check(e.valid(data) and data.infected.roam[tag][0]==health,"archive while away")
	await arrive(where(95.,-8.))
	var back=e.outposts.get(tag)
	t.check(back and back.hp==health and back.cuts==1 and back.arm and e.outposts.watch_median.low,"wounds persist after streaming")
	t.check(back and back.model.dye==palette and back.model.cloth[0].get_shader_parameter("cuts")==1,"same appearance and cut sleeve on return")
	t.check(not e.outposts.has("watch_curbs"),"dead remains absent")
	var snapshot=JSON.parse_string(JSON.stringify(data))
	e.restore(snapshot);e.populate()
	t.check(e.outposts.has(tag) and e.outposts[tag].hp==health and e.outposts[tag].arm and not e.outposts.has("watch_curbs"),"same result from serialized record")
	await arrive(g.START)
	t.check(e.blocks.live.is_empty() and e.outposts.keys().all(func(id):return S.kind(id)<0),"return to small town unloads districts")

func run():
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE ONLY");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g
	await t.wait_frames(4)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"normal spawn")
	await t.wait_frames(5)
	g.set_physics_process(false)
	g.zone.shift.set_day(10);g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.
	e.breathing_room=0.
	await hall()
	await retention()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
