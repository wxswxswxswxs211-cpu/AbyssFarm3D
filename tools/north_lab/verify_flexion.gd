extends "res://verify_stock_check.gd"
# Observe evaluated finger bones, after the shoulder IK and left-hand
# reflection. The marker sits at the centre of the distal pad, in mm.
const H=preload("res://hand_surface.gd")
const Fit=preload("res://hand_contacts.gd")
const F=preload("res://sidearm_fit.gd")
var sampled={}
var request_pose=false
var highest=0.
var worst=0.
var angle=0.
var travel=INF
var station=0.
var female=false
func test_rules():pass

func inspect(rig,view):
	if not request_pose or not rig.posed:return
	var name_="pov" if view else "body"
	var sk=rig.get_skeleton()
	var inv=rig.last_model.affine_inverse()
	var sample={}
	for shooting in [true,false]:
		var right=shooting!=g.left_hand
		var suffix="_r" if right else "_l"
		var wrist=sk.find_bone("hand"+suffix)
		var hand=sk.get_bone_global_pose(wrist)
		var elbow=sk.get_bone_global_pose(sk.find_bone("lowerarm"+suffix)).origin
		var axes=hand.basis*sk.get_bone_global_rest(wrist).basis.inverse()*F.rest_frame(sk,-1 if right else 1)
		var base="main" if shooting else "rest"
		sample[base+"_wrist"]=inv*hand.origin*1000.
		sample[base+"_angle"]=rad_to_deg(elbow.direction_to(hand.origin).angle_to(axes.z))
		var tips=[]
		for j in 5:
			var last=sk.get_bone_global_pose(sk.find_bone(H.FINGERS[j]+"_flex3"+suffix))
			var point=H.vec(H.patch.joints[j][3])
			var pad=(point-H.roots[j*3+2])*.78*H.scale_for(female)
			if not right:pad.x=-pad.x
			tips.append(inv*(last*(pad*.001))*1000.)
		sample[base+"_tips"]=tips
		sample[base+"_target"]=(inv*(rig.last_right if right else rig.last_left))*1000.
	sample.gap=maxf(rig.primary_error,rig.support_error)*1000.
	sampled[name_]=sample

func take():
	sampled={}
	request_pose=true
	await t.wait_pose()
	request_pose=false
	return sampled

func evaluate(id,stage,first):
	var label=id+" "+str(stage)+(" left" if g.left_hand else " right")
	if not sampled.has("body") or not sampled.has("pov"):
		t.check(false,"missing hand "+label)
		return
	var a=sampled.pov
	var b=sampled.body
	var current=a.main_tips[1]
	var direction=-1 if g.left_hand else 1
	var error=.0
	var shift=.0
	for role in ["main_tips","rest_tips"]:
		for j in 5:
			error=maxf(error,a[role][j].distance_to(b[role][j]))
			if not first.is_empty() and (role=="rest_tips" or j!=1):
				shift=maxf(shift,first[role][j].distance_to(a[role][j]))
	var ray=maxf(a.main_angle,a.rest_angle)
	var joint=maxf(b.main_angle,b.rest_angle)
	angle=maxf(angle,joint)
	highest=maxf(highest,ray)
	worst=maxf(error,worst)
	station=maxf(station,shift)
	t.check(a.gap<1. and b.gap<1. and error<.6 and shift<.6,"grip and other nine fingertips %.2f %.2f %.2f %.2f mm "%[a.gap,b.gap,error,shift]+label)
	t.check(ray<39. and joint<65.,"wrist %.1f %.1f "%[ray,joint]+label)
	if stage==0.:
		t.check(direction*current.x < -9.,"index resting outside guard %.2f "%current.x+label)
	if stage==1. and not first.is_empty():
		var stroke=current.distance_to(first.main_tips[1])
		travel=minf(travel,stroke)
		t.check(absf(current.x)<8. and stroke>14.,"trigger pad %.2f travel %.2f "%[current.x,stroke]+label)

func poses():
	t.head(g.encounter.RANGE,PI*.5,-.065)
	g.jumped=false
	g.ui.hide()
	var ids=["sling1","sling2","double12","pistol","eagle","barrett","awm"]+f.Book.GUNS.keys()
	t.check(Fit.TRIGGER!=Fit.BRACE and Fit.MAIN.size()==ids.size() and Fit.REST.size()==ids.size(),"one shooting and one support grip per mesh")
	for side in [false,true]:
		g.first=true
		g.left_hand=side
		female=side
		var style=g.identity.choose(int(female))
		style.height=155 if female else 195
		style.weight=0 if female else 4
		g.identity.fitted=true
		g.identity.use_style(style)
		original.glove="hands" if side else "world"
		g.slots.glove=original.glove
		g.actor_change()
		fp=grip(g.hand_view);field=grip(g.actor)
		var first_cb=inspect.bind(fp,true)
		var body_cb=inspect.bind(field,false)
		fp.get_skeleton().skeleton_updated.connect(first_cb)
		field.get_skeleton().skeleton_updated.connect(body_cb)
		for id in ids:
			equip(id)
			var first={}
			for stage in [0.,.25,.5,.75,1.]:
				# A full-screen optic deliberately hides all first-person
				# geometry. Exercise its underlying raise before that mask.
				f.ads=stage>0. and not f.scope()
				f.sight_time=stage
				g.camera_tick(0.)
				f.sight_weight=stage
				await take()
				evaluate(id,stage,first)
				if stage==.0 and sampled.has("pov"):first=sampled.pov
		fp.get_skeleton().skeleton_updated.disconnect(first_cb)
		field.get_skeleton().skeleton_updated.disconnect(body_cb)
	print("FLEX arms %.1f / %.1f degrees, minimum stroke %.2f mm, cross-view %.3f mm, coupled drift %.3f mm"%[highest,angle,travel,worst,station])
