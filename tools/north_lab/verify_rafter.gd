extends "res://verify_curfew.gd"

const Site=preload("res://fever_span.gd")

func init_site(flag):
	await start(flag,flag)
	e=g.encounter;loot=e.remains;closet=loot.wardrobe
	e.restore({});e.populate()
	await calendar(10,762.)
	air.set_weather(g,0,true)
	air.fog=.0

func load_site(id):
	var row=Site.POSTS[id]
	var out=Site.Map.orient(row[1],Vector3.BACK)
	e.blocks.last=Vector3.INF
	e.fx.tick(.6)
	await warp(Site.point(row,false,true)+out*14.)
	e.near_outposts()
	await physics_frame;await physics_frame
	t.check(id in e.outposts,"stream "+id)
	return e.outposts.get(id)

func victim(z,meters=-1.):
	var row=z.track
	var dist=meters if meters>=.0 else 1.44 if row[1] in [Site.Map.SHOP,Site.Map.POLICE] else 4.6 if row[2] else 5.9
	var at=z.position+z.outward()*dist
	at.y=Site.Map.ORIGIN.y+.032
	return at

func ready_player(at):
	g.pawn.position=at
	g.hp=100;g.energy=100.
	g.motor.seat=-1
	e.recovery=.0;e.breathing_room=.0
	g.play.stance=0
	g.cam.position=g.eye()

func patrol_check(z):
	var id=z.station
	var row=z.track
	var out=z.outward()
	var x=Site.Map.orient(row[1],Vector3.RIGHT)
	var s=1. if row[2] else -1.
	var mount=z.position
	var a=mount
	var turn=z.corner
	var stop=Site.point(row,turn==1)
	z.model.approach(3.)
	z.model.fit.show_level(0)
	t.check(z.aloft and z.suspended==row[2] and z.state=="cling","waiting "+id)
	z.investigate(z.position+out)
	t.check(z.state=="cling" and not z.target.is_finite(),"roof blocks sound trigger "+id)
	var count=0
	z.pause=.0
	for side in 2:
		var err=0.
		var steps=0
		var held={}
		var skid=.0
		var initial=count
		while count<1350 and z.corner==(turn if not side else 1-turn):
			z.tick(1./60.)
			if count-initial>60 and z.pause==0. and z.model.blend>.99:
				var c=z.model.cycle
				for pair in [["hand_l",c],["hand_r",fposmod(c+.5,1.)],["foot_l",fposmod(c+.5,1.)],["foot_r",c]]:
					if pair[1]<.09 or pair[1]>.41:
						held.erase(pair[0]);continue
					var contact=z.model.joint(pair[0])
					if not held.has(pair[0]):held[pair[0]]=contact
					else:
						skid=maxf(skid,contact.slide(U).distance_to(held[pair[0]].slide(U)))
						steps+=1
			if count%16==0:
				var cast=g.cast(z.position,z.position+U*s*.8)
				err=maxf(err,absf(cast.position.distance_to(z.position)-Site.CENTER) if cast else 1.)
			count+=1
		t.check(count<1350 and z.state=="cling" and z.position.distance_to(a if side else stop)<.052,"turn "+str(side)+" "+id+" at "+str(z.position))
		t.check(steps>48 and skid<.048,"planted "+id+" samples "+str(steps)+" slip "+str(skid))
		t.check(err<.036,"roof height error "+id+" "+str(err))
		z.pause=.0
	z.rotation.y=atan2(-out.x,-out.z)
	var eye=z.position+out*2.38+x*.86-U*(1.52 if row[2] else -.97)
	if row[1] in [Site.Map.SHOP,Site.Map.POLICE]:eye=z.position+out*.87+x*.443-U*1.955
	await show_at(id+"_watch",eye,z.position,45.)
	ready_player(victim(z))
	await physics_frame;await physics_frame
	var before=e.incoming
	var visible=z.observe()
	if not visible:print("sight ",id," ",z.model.head_point()," ",g.eye()," ",g.cast(z.model.head_point(),g.pawn.position.lerp(g.eye(),.86)))
	z.tick(1./60.)
	t.check(visible and z.state=="rasp" and z.voice.last_clip=="fever.rafter","sees then calls "+id+" "+z.voice.last_clip)
	for i in 30:z.tick(1./60.)
	t.check(z.state=="rasp" and g.hp==100 and e.incoming==before,"wind-up "+id)
	await show_at(id+"_warning",g.eye(),z.position,51.)
	for i in 15:z.tick(1./60.)
	t.check(z.state=="leap" and z.aloft and not z.made_contact,"airborne "+id)
	var flight=0
	while flight<138 and z.aloft:
		z.tick(1./60.)
		if flight==(10 if row[2] else 19):await show_at(id+"_air",g.eye()+x*.36,z.position,56.)
		if flight==(16 if row[2] else 31):
			var side=-1. if row[1]==Site.Map.SHOP else 1.
			var angle=out*1.83+x*side*1.28-U*.56
			if row[1] in [Site.Map.SHOP,Site.Map.POLICE]:angle=out*.32+x*side*1.82-U*.77
			await show_at(id+"_reach",z.position+angle,z.position,45.)
		flight+=1
	print(id," from ",mount," to ",z.position," victim ",g.pawn.position," contact ",z.made_contact," wall ",z.wall_strike," t ",z.time_air," hp ",g.hp)
	t.check(not z.aloft and z.time_air<1.47 and not z.wall_strike and absf(z.position.y-Site.Map.ORIGIN.y)<.16,"touch ground "+id)
	t.check(z.made_contact and g.hp<100 and e.incoming==before+1,"single strike "+id)
	t.check(z.state=="stagger" and z.cooldown>.0 and z.model.rotation.z==.0,"recover "+id)
	var head=z.model.head_point()
	var gap=.0
	for i in 18:
		z.tick(1./60.)
		var point=z.model.head_point()
		gap=maxf(gap,head.distance_to(point))
		head=point
	t.check(gap<.065 and not z.model.fold,"brace "+id+" "+str(gap))
	t.check(e.incoming==before+1,"no double strike "+id)

func run():
	await init_site("eaves")
	migration(4,"span_market")
	for id in Site.POSTS:
		var z=await load_site(id)
		if z:await patrol_check(z)
	end()
