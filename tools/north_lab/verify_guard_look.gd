extends "res://verify_field_route.gd"
const Fit=preload("res://guard_fit.gd")
const Assets=preload("res://guard_shelf.gd")

func snap(label,eye,target,lens=36.):
	g.cam.fov=lens
	g.cam.near=.014
	g.cam.look_at_from_position(eye,target)
	await t.wait_frames(3)
	await picture(label)

func run():
	await start("lite","cut")
	if not photos:end();return
	await calendar(74,730.)
	await warp(Vector3(-.22,.04,2.08))
	g.first=false
	g.yaw=.0
	g.pawn.rotation.y=.0
	g.hand_view.hide()
	g.pawn.show()
	g.active=""
	g.slots.merge({"shirt":"p4","cloth1":"top","trousers":"p2","winter_pants":"legs","glove":"hands","cap":"head"},true)
	g.slots.cap="world"
	for k in 2:
		var style=g.identity.choose(k,1 if k else 0)
		style.id=k
		style.hair=2 if k==0 else 3
		style.height=175
		g.identity.fitted=true
		g.identity.use_style(style)
		g.actor_change()
		g.anim.play("idle",0.)
		g.anim.advance(.1)
		g.anim.pause()
		g.actor.show()
		g.body_shadow.sync(g)
		await t.wait_frames(4)
		for key in Fit.Helm.MODELS:
			var point=g.looks.head.global_transform*g.rig.get_bone_global_rest(g.rig.find_bone("head")).affine_inverse()
			var id=g.outfitter.stock.find_key(key)
			g.slots[id]="head"
			g.outfitter.visor_up=false
			g.outfitter.tick(g,.39)
			g.refresh()
			await t.wait_frames(2)
			var centre=point*Vector3(0.,1.644,-.046)
			t.check(g.looks.head.get_node("ProtectiveHeadgear/Body").is_visible_in_tree(),"helmet "+key)
			await snap(str(k)+"_"+key,centre+Vector3(.397,.095,-.622),centre,34.)
			if key=="ng_riot":
				g.outfitter.toggle(g)
				g.outfitter.tick(g,.31)
				await snap(str(k)+"_"+key+"_up",centre+Vector3(-.32,.053,-.754),centre,34.)
			g.slots[id]="world"
		g.outfitter.visor_up=false
		g.outfitter.tick(g,.31)
		g.refresh()
		for key in Fit.Carrier.MODELS:
			var id=g.outfitter.stock.find_key(key)
			var mate=["ng_mich_hangar","ng_riot_duty","ng_steel_duty"][Fit.Carrier.MODELS.find(key)]
			g.slots[mate]="head"
			g.slots[id]="vest"
			g.refresh()
			await t.wait_frames(2)
			var chest=g.rig.global_transform*(g.rig.get_bone_global_pose(g.rig.find_bone("spine_03"))*g.rig.get_bone_global_rest(g.rig.find_bone("spine_03")).affine_inverse()*Vector3(.0,1.294,-.06))
			t.check(g.skin.get_node("ProtectiveVest").is_visible_in_tree(),"vest "+key)
			await snap(str(k)+"_"+key,chest+Vector3(.574,.137,-1.14),chest,36.)
			await snap(str(k)+"_"+key+"_nape",chest+Vector3(-.641,.323,.982),chest,39.)
			if key=="ng_plate":
				g.slots.ruck="pack"
				g.refresh()
				await snap(str(k)+"_"+key+"_ruck",chest+Vector3(.645,.224,-.913),chest,42.)
				await snap(str(k)+"_"+key+"_hike",chest+Vector3(.854,.256,.717),chest,44.)
				g.slots.ruck="world"
			g.slots[mate]="world"
			g.slots[id]="world"
		g.refresh()
	end()
