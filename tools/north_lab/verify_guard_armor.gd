extends "res://verify_shot_path.gd"
# Projectiles are advanced by the live flight loop, never by an alternate
# hit table. The target line is suspended clear of terrain and other props.
const Protection=preload("res://duty_protection.gd")
var e
var defense

func place_actor(id,extra=0.):
	var o=origin+Vector3.RIGHT*extra
	var z=e.residents.get(id)
	if not z:
		z=e.spawn(e.remains.places[id],o)
		e.register(z,id)
		e.outposts[id]=z
	z.position=o;z.rotation.y=0.
	z.model.approach(1.4);z.model.pose("idle",.17,.0,.1)
	return z

func fire(id,from,dir,step=.014):
	f.live.clear()
	f.live.append(trace(id,from,dir))
	var n=0
	while not f.live.is_empty() and n<1600:
		f.flight(step)
		n+=1
	t.check(f.live.is_empty(),"packet ends "+id)

func line_check(j,gun,step):
	var outer=place_actor("camp_radio",2.*j)
	var rear=e.spawn(0,outer.position+Vector3.FORWARD*1.445)
	rear.rotation.y=.0
	defense.wear.erase("camp_radio")
	outer.hp=100
	var center=e.targets(outer)[1][1]
	var start_pt=center+Vector3.BACK*1.45
	var hit=e.trace(start_pt,center)
	t.check(hit and hit.target==outer and hit.zone=="torso" and Protection.covers(outer.model,hit.zone,hit.point)==0,"correct front panel "+gun)
	fire(gun,start_pt,Vector3.FORWARD,step)
	var results=[100-outer.hp,100-rear.hp,defense.wear.get("camp_radio",[]).duplicate()]
	e.mob.erase(rear);rear.free()
	e.mob.erase(outer);e.outposts.erase("camp_radio");e.residents.erase("camp_radio");outer.free()
	e.remains.marks.erase("camp_radio");defense.wear.erase("camp_radio")
	return results

func aim_at_head(id,gun,h):
	var z=place_actor(id,4.)
	var m=z.model
	var x=m.sk.global_transform*m.sk.get_bone_global_pose(m.head_id)*m.gait.rest.head.affine_inverse()
	var from=x*Vector3(.0,h,.68)
	var to=x*Vector3(.0,h,-.226)
	var hit=e.trace(from,to)
	t.check(hit and hit.target==z and hit.zone=="head","first contact "+id)
	var slot=Protection.covers(m,"head",hit.point)
	var pos=Protection.local_impact(m,"head",hit.point)
	var health=z.hp
	fire(gun,from,from.direction_to(to),.0019)
	print("CROWN ",id," ",pos," ",slot," ",health," ",z.hp)
	z.position+=Vector3.RIGHT*19.
	return z

func run():
	await start("guard-armor","guard_armor")
	f=g.guns;e=g.encounter;defense=e.remains.protection
	g.running_tests=true;g.field_test=false;g.night_walk=false
	await calendar(10,843.)
	air.set_weather(g,0,true)
	e.restore({});e.populate();e.breathing_room=.0
	await t.wait_frames(3)
	g.cam.position=origin+Vector3.BACK*4.
	var all={}
	for id in ["pistol","sling1","ns_gold","barrett"]:
		var large=line_check(0,id,.067)
		var small=line_check(1,id,.0017)
		t.check(large==small,"time-independent contact "+id+" "+str(large)+" / "+str(small))
		t.check(large[0]>0 and large[2].size()==2 and large[2][0]<100 and large[2][1]==100,"only vest damaged "+id)
		print("LINE ",id," ",large)
		all[id]=large
	t.check(all.sling1[1]==0 and all.ns_gold[1]==0 and all.barrett[1]>0,"retention versus exit")
	var s=aim_at_head("camp_radio","pistol",1.731)
	t.check(s.hp>0 and s.hp<100 and defense.wear.camp_radio[0]==100 and f.impacts.spray.last=="metal","helmet strike")
	var soldier=aim_at_head("camp_apron","pistol",1.637)
	t.check(soldier.hp==0 and not defense.wear.has("camp_apron"),"uncovered cheek")
	var police=aim_at_head("port_duty","pistol",1.722)
	t.check(police.hp==0 and not defense.wear.has("port_duty"),"police cap does not stop rounds")
	var helmet=defense.wear.camp_radio.duplicate()
	var prior=s.hp
	e.archive("camp_radio")
	s=place_actor("camp_radio")
	e.restore_row(s,e.saved.roam.camp_radio)
	var material=s.model.fit.gear.mats[1].get_shader_parameter("integrity")
	t.check(s.hp==prior and absf(material-helmet[1]*.01)<.001,"streamed armour")
	var d={}
	e.save_into(d)
	var copy=JSON.parse_string(JSON.stringify(d))
	t.check(e.valid(copy) and copy.infected.protection.size()==1,"accept injured guard")
	e.restore(copy);e.populate()
	t.check(defense.wear.camp_radio==helmet,"restore condition")
	var bad=copy.duplicate(true)
	bad.infected.protection.port_duty=[34,83]
	t.check(not e.valid(bad),"no helmet on police")
	var old=copy.duplicate(true)
	old.infected.erase("protection")
	t.check(e.valid(old),"accept pre-armor wounds")
	e.restore(old);e.populate()
	t.check(defense.wear.is_empty(),"no stale repairs in another slot")
	end()
