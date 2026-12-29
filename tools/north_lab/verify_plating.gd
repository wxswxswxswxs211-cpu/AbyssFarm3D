extends "res://verify_fever_fits.gd"
# Lightweight pose, coverage and lifecycle checks using the real skeleton.
const Shell=preload("res://duty_protection.gd")
const Vest=preload("res://issued_kit.gd")
const Stock=preload("res://fallen_pockets.gd")
const W=Vest.W
var posts

func spawn(id,k=0):
	var z=Actors.new()
	stand.add_child(z)
	z.setup(posts,k,Vector3(.1,0.,.11))
	z.resident_id=id
	z.model.outfit(id)
	z.model.pose("idle",.0,.0,.016)
	return z

func aim(m,bone,at):
	var pose=m.sk.get_bone_global_pose(m.gait.bones[bone])
	return m.sk.to_global(pose*m.gait.rest[bone].affine_inverse()*at)

func run():
	if not OS.get_cmdline_user_args().has("--plating") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	mount()
	game.frozen=true
	game.pawn={"position":Vector3(0.,.0,-3.)}
	posts={"g":game,"practice":false,"remains":Stock.new()}
	var p=posts.remains.protection
	for loadout in [["camp_watch",2],["camp_radio",0],["camp_orderly",1],["camp_perimeter",3],["port_police",1],["guard_evidence",2]]:
		var z=spawn(loadout[0],loadout[1])
		var m=z.model
		var army=m.occupation==W.SOLDIER
		var id=z.resident_id
		posts.remains.places[id]=z.kind
		for lean in ["idle","chase","strike","stagger","crawl"]:
			z.rotation.y+=.521
			if lean=="crawl":z.set_cuts(12)
			m.pose(lean if lean!="crawl" else "chase",.53,1.2,.079)
			var key=id+" "+lean
			for test in [["head","head",Vector3(.01,1.731,.029),1 if army else -1],
				["head","head",Vector3(.0,1.634,.046),-1],
				["head","head",Vector3(.0,1.579,-.014),-1],
				["head","head",Vector3(.057,1.64,-.094),1 if army else -1],
				["torso","spine_02",Vector3(.09,1.316,.103),0],
				["torso","spine_02",Vector3(.0,1.173,-.239),0],
				["torso","spine_02",Vector3(.197,1.385,.011),-1],
				["torso","spine_02",Vector3(.0,.967,.018),-1],
				["arm","spine_02",Vector3(.025,1.33,.104),-1]]:
				var point=aim(m,test[1],test[2])
				t.check(Shell.covers(m,test[0],point)==test[3],"posed "+key+" "+test[0]+" "+str(test[2]))
		clear()
	var shots=[]
	for id in ["watch_queue","port_duty","camp_radio"]:
		var z=spawn(id)
		var count=0
		var damage=[]
		while count<23 and z.hp>0:
			var prior=z.hp
			z.damage("torso",28,true,0,false,Vector3.INF,"side")
			count+=1
			damage.append(prior-z.hp)
		print("DURABILITY ",id," ",damage)
		shots.append(count)
		t.check(z.hp==0 and posts.remains.marks.has(id),"still killable "+id)
		clear()
	t.check(shots[0]==4 and shots[0]<shots[1] and shots[1]<shots[2],"same health and ammo "+str(shots))
	var s=spawn("camp_orderly",1)
	var helmet=s.damage("head",28,true)
	t.check(s.hp>0 and helmet.blocked and helmet.left<100 and p.wear.camp_orderly[0]==100,"helmet isolated")
	var left=helmet.left
	var old=s.hp
	var arm=s.damage("arm",28,true)
	t.check(old-s.hp==19 and not arm and p.wear.camp_orderly==[100,left],"unprotected arm")
	var body=s.damage("torso",19,false,0,true)
	t.check(not body.is_empty() and body.harm<19 and p.wear.camp_orderly[1]==left,"throw against panel")
	var damaged=s.model.fit.gear.mats[Vest.PLATE].get_shader_parameter("integrity")
	t.check(absf(damaged-body.left*.01)<.001,"fraying")
	var face=aim(s.model,"head",Vector3(.0,1.641,.065))
	s.damage("head",10,true,0,false,face,"side")
	t.check(s.hp==0 and p.wear.camp_orderly[1]==left,"exposed cheek")
	clear()
	for id in ["port_police","watch_queue","dock_hall","west_lane_0_1","watch_beds"]:
		var z=spawn(id)
		z.damage("head",12,true)
		t.check(z.hp==0 and not p.wear.has(id),"no magical headgear "+id)
		clear()
	for id in ["camp_watch","camp_driver"]:
		var z=spawn(id,2)
		var rep={}
		for i in 10:
			rep=z.damage("head",24,true)
			if rep.left==0:break
		t.check(z.hp>0 and rep.left==0 and z.model.fit.gear.has_equipment(Vest.HEAD),"broken shell remains visible "+id)
		z.damage("head",16,true)
		t.check(z.hp==0,"next hit through ruin "+id)
		clear()
	var belt=spawn("camp_supply",1)
	var old_hp=belt.hp
	belt.damage("body",36,false,0,true)
	t.check(old_hp-belt.hp==36 and not p.wear.has("camp_supply"),"collision bypasses shell")
	var round_hit=belt.damage("head",112,true,0,false,Vector3.INF,"scope")
	t.check(belt.hp==0 and not round_hit.blocked and round_hit.left==0,"heavy head impact")
	clear()
	var q=Shell.new()
	q.wear={"camp_radio":[40,23],"port_police":[0,0]}
	var row={"roam":{"camp_radio":[82,false,false],"port_police":[0,false,true]}}
	q.save_into(row)
	var loaded=JSON.parse_string(JSON.stringify(row))
	t.check(p.valid(loaded,posts.remains.places,Body.OUTFITS),"JSON wear")
	p.restore(loaded)
	t.check(p.wear==q.wear,"restore both zones")
	for bad in [["camp_radio",[102,30]],["port_police",[90,1]],["camp_radio",[.5,12]],["camp_radio",[true,0]],["camp_radio",[100,100]],["camp_radio",[-1,0]],["camp_radio",[0,INF]],["camp_radio",0],["camp_radio",[0]],["camp_radio",{}],["unknown",[25,0]],["guard_evidence",[25,0]]]:
		var x=loaded.duplicate(true)
		x.protection[bad[0]]=bad[1]
		t.check(not p.valid(x,posts.remains.places,Body.OUTFITS),"reject "+str(bad))
	stage.free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
