extends "res://verify_carry_fit.gd"
# Check real deformed skin after mirror + skeleton modifiers with the
# model bounds measured at hand scale, not laid flat on a counter.
const Fit=preload("res://cradle_fit.gd")
const GOODS=["nf_dial","nf_meter","nf_filter","nf_pouch","nf_pad","nf_tabs","nf_vita","nf_iodine","nf_char_port","nf_boost_ward"]
var box
func contact(key,p):
	var q=(p-box.get_center())*1000.
	var r=box.size*500.
	var s=q.abs()-r
	match key:
		"nw_filter","nw_iodine","nw_vita","nw_boost":
			return maxf(s.y,Vector2(q.x,q.z).length()-minf(r.x,r.z)*.94)
		"nw_compass":
			return maxf(s.z,Vector2(q.x,q.y).length()-minf(r.x,r.y))
		"nw_pouch":
			return maxf(s.y,(Vector2(q.x/r.x,q.z/r.z).length()-1.)*r.z)
	return maxf(s.x,maxf(s.y,s.z))

func gap(key,label):
	var side="_l" if g.left_hand else "_r"
	var finger=INF
	var thumb=INF
	var sleeve=INF
	for row in samples:
		if not row[1].ends_with(side):continue
		var d=contact(key,row[2])
		if row[0]=="Forearm" or row[1].begins_with("lowerarm"):sleeve=minf(sleeve,d)
		elif row[1].begins_with("thumb"):thumb=minf(thumb,d)
		else:finger=minf(finger,d)
	var stamp="%s %s F%.2f T%.2f S%.2f"%[label,key,finger,thumb,sleeve]
	t.check(sleeve>=.5 and sleeve<200.,"sleeve "+stamp)
	t.check(minf(finger,thumb)>=-5. and minf(finger,thumb)<=8.,"touch "+stamp)
	t.check(maxf(finger,thumb)<12.,"opposition "+stamp)

func wrist_join():
	var by_pos={}
	var count=0
	var spread=.0
	var weight=.0
	for i in arm.mesh.get_surface_count():
		var role=arm.mesh.surface_get_material(i).resource_name
		if role not in ["Forearm","Gloves"]:continue
		var a=arm.mesh.surface_get_arrays(i)
		var blend=arm.mesh.surface_get_blend_shape_arrays(i)
		var values=a[Mesh.ARRAY_WEIGHTS]
		var joints=a[Mesh.ARRAY_BONES]
		for j in a[0].size():
			var v=a[0][j]
			var sum_w=.0
			var tags=[]
			for k in 4:
				var w=values[j*4+k]
				tags.append([joints[j*4+k],w])
				sum_w+=w
			weight=maxf(weight,absf(sum_w-1.))
			if v in by_pos and role!=by_pos[v][0]:
				var row=by_pos[v]
				if tags!=row[1]:spread=100.
				for m in blend.size():spread=maxf(spread,blend[m][0][j].distance_to(row[2][m][0][row[3]]))
				count+=1
			else:by_pos[v]=[role,tags,blend,j]
		if role=="Gloves":
			t.check(a[Mesh.ARRAY_TEX_UV]!=null and a[Mesh.ARRAY_TEX_UV].size()==a[0].size() and a[0].size()==3218 and sk.find_bone("thumb_flex3_l")>=0,"thumb chart")
			print("CUT ",arm.mesh.resource_name," ",a[0].size()," ",a[Mesh.ARRAY_INDEX].size()/3)
	t.check(count>=32 and spread<.0001 and weight<.00015,"weld "+str(count)+" "+str(spread)+" "+str(weight))
func run():
	if not OS.get_cmdline_user_args().has("--range") or FileAccess.file_exists("user://street_01.json"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for j in 8:await physics_frame
	g=current_scene
	t.g=g
	g.set_physics_process(false)
	g.pawn.position=Vector3(.0,.03,2.54)
	g.yaw=.0
	g.pawn.rotation.y=.0
	g.pitch=-.12
	g.ui.hide()
	for gender in 2:
		var style=g.identity.BASE.duplicate()
		style.id=gender
		style.height=195 if gender==0 else 155
		style.skin=gender*4
		style.weight=4 if gender else 0
		g.identity.fitted=true
		g.identity.use_style(style)
		g.slots.glove="world" if not gender else "hands"
		g.actor_change()
		for full in [false,true]:
			g.first=not full
			setup(full)
			for id in GOODS:
				g.left_hand=false
				await hold(id)
				var key=g.WORLD[id][1]
				box=g.pov_prop.get_meta("hand_box")
				var label=("M" if gender==0 else "F")+("3" if full else "1")
				if gender==0 and not full:print("BOX ",key," ",box)
				t.check(Fit.kind(g)==Fit.TYPE[key] and not carrier.digits.dominant.is_empty(),"selected "+key+" "+label)
				wrist_join()
				for left in [false,true]:
					if left:await turn(KEY_Y)
					await sample()
					var mark=label+("L" if left else "R")
					gap(key,mark)
					t.check(not dirty and carrier.cargo.reach_error<.002,"reach "+mark+" "+key)
					if not full:
						var bounds=(g.cam.global_transform.affine_inverse()*g.pov_prop.global_transform)*box
						t.check(bounds.end.z<-.064,"clear "+key)
					if left:await turn(KEY_Y)
				g.slots[id]="world"
			sk.skeleton_updated.disconnect(commit)
		g.active=""
		g.refresh()
		var before=g.skin.mesh
		g.sequence("present",GOODS[0])
		g.show_prop(GOODS[0])
		t.check(g.skin.mesh==before and Fit.kind(g)==Fit.PAGE,"temporary item rebind")
		g.cancel()
		t.check(g.skin.mesh==before,"return to rest")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
