extends "res://verify_gallery.gd"
# Run the actual player with extreme legacy body inputs and the two
# wardrobes. No editor-only imports, screen-space proxies or save data.
const Panels=preload("res://field_apparel.gd")
const Surfaces=preload("res://skin_checks.gd")
const GripFit=preload("res://sidearm_fit.gd")
var tag=""
var record_pose=false
var soles=[]
var floor_sample=0.
var elbow_sample=0.
var sample_count=0

func array_for(role):
	return g.skin.mesh.surface_get_arrays(Surfaces.surface(g.skin,role))

func skinning():
	var sk=g.rig
	var table=g.skin.skin
	var mapping=Panels.panels(g.female)[2]
	var positional=.0
	var rotational=.0
	var order=true
	for k in table.get_bind_count():
		var key=table.get_bind_name(k)
		var j=sk.find_bone(key) if key!=&"" else table.get_bind_bone(k)
		order=order and j>=0 and (mapping.joints[sk.get_bone_name(j)]==k if k<59 else j==k and "_flex" in String(key))
		var neutral=sk.get_bone_global_rest(j)*table.get_bind_pose(k)
		positional=max(positional,neutral.origin.length())
		rotational=max(rotational,(neutral.basis.x-Vector3.RIGHT).length(),(neutral.basis.y-Vector3.UP).length(),(neutral.basis.z-Vector3.BACK).length())
	t.check(order and table.get_bind_count()==89 and table.get_bind_count()==sk.get_bone_count(),"joint names match skin "+tag)
	t.check(positional<.00001 and rotational<.00001,"inverse binds cancel rest pose "+tag)
	print("REST ",tag," ",table.get_bind_count()," max offset mm ",positional*1000.," basis ",rotational)
	for part in ["Face","Shirt","Jacket","Forearm","Gloves","Shorts","Shin","Shoes"]:
		var a=array_for(part)
		var clean=true
		var error=0.
		for i in a[0].size():
			var wt=.0
			for k in 4:
				var ix=i*4+k
				var w=a[Mesh.ARRAY_WEIGHTS][ix]
				var b=a[Mesh.ARRAY_BONES][ix]
				clean=clean and w>=.0 and w<=1. and b>=0 and b<table.get_bind_count()
				wt+=w
			error=max(error,absf(wt-1.))
		t.check(clean and error<.00025,"four normalized weights "+tag+" "+part)

func bone(key):
	return g.rig.get_bone_global_rest(g.rig.find_bone(key)).origin

func alignment():
	var upper=bone("upperarm_l")
	var elbow=bone("lowerarm_l")
	var wrist=bone("hand_l")
	var hip=bone("thigh_l")
	var knee=bone("calf_l")
	var ankle=bone("foot_l")
	t.check(upper.x>.152 and upper.x<.203 and upper.y>1.407 and upper.y<1.441,"shoulder inside sleeve "+tag)
	t.check(absf(upper.distance_to(elbow)-(.295 if g.female else .307))<.001 and absf(wrist.distance_to(elbow)-(.257 if g.female else .265))<.001,"upper arm and forearm "+tag)
	t.check(hip.y>.904 and hip.y<.93 and hip.x<.112 and knee.y>.488 and knee.y<.506 and absf(ankle.y-.088)<.001,"hip knee ankle "+tag)
	t.check(bone("head").distance_to(bone("neck_01"))>.102 and bone("head").y<1.61,"cervical span "+tag)
	for name_ in ["clavicle","upperarm","lowerarm","hand","thigh","calf","foot"]:
		t.check((bone(name_+"_l")*Vector3(-1.,1.,1.)).distance_to(bone(name_+"_r"))<.00025,"symmetric rest "+name_+" "+tag)
	for side in ["_l","_r"]:
		# The tailored sleeve owns the elbow and the upper 80 mm of the forearm.
		enclosed("Jacket","lowerarm"+side,"hand"+side,.035,.086)
		enclosed("Shin","calf"+side,"foot"+side,.036,.093)

func enclosed(surface,joint,tip,small,large):
	# Test both sides of the anatomical pivot, not just its height.
	var p=bone(joint)
	var axis=p.direction_to(bone(tip))
	var xf=Vector3.BACK.slide(axis).normalized()
	var yf=xf.cross(axis)
	var low=Vector2.INF
	var high=-Vector2.INF
	for v in array_for(surface)[0]:
		var d=v-p
		if d.length()>.117 or absf(d.dot(axis))>.039:continue
		var vec=Vector2(d.dot(xf),d.dot(yf))
		low=low.min(vec);high=high.max(vec)
	var small_r=min(-low.x,-low.y,high.x,high.y)
	var large_r=max(-low.x,-low.y,high.x,high.y)
	print("CENTRE ",tag," ",joint," ",low*1000.," ",high*1000.)
	t.check(small_r>.012 and large_r<large and (high-low).length()*.354>small,"pivot within mesh "+joint+" "+tag)

func neck():
	var a=array_for("Face")
	var v=a[0]
	var blend=Panels.panels(g.female)[2].joints
	var found={}
	var floor_y=INF
	var coverage=0
	var continuous=true
	for i in v.size():
		if v[i].y>1.631:continue
		floor_y=min(floor_y,v[i].y)
		for k in 4:
			var ix=i*4+k
			if a[Mesh.ARRAY_WEIGHTS][ix]>.04:found[a[Mesh.ARRAY_BONES][ix]]=true
		if v[i].z<-.12 and absf(v[i].x)<.066 and v[i].y>1.46 and v[i].y<1.58:coverage+=1
	t.check(floor_y<1.384 and coverage>=12 and found.has(blend.head) and found.has(blend.neck_01) and found.has(blend.spine_03),"nape to upper thorax "+tag)
	var verts={}
	var ix=a[Mesh.ARRAY_INDEX]
	var edges={}
	for i in range(0,ix.size(),3):
		for j in 3:
			var x=v[ix[i+j]]
			var y=v[ix[i+(j+1)%3]]
			if min(x.y,y.y)<1.487 or max(x.y,y.y)>1.529:continue
			if x not in verts:verts[x]=verts.size()
			if y not in verts:verts[y]=verts.size()
			var pair=Vector2i(mini(verts[x],verts[y]),maxi(verts[x],verts[y]))
			edges[pair]=edges.get(pair,0)+1
	for pair in edges:
		if edges[pair]!=2:continuous=false
	t.check(continuous and edges.size()>30,"no open triangles on neck "+tag)

# Use the imported positions, bind matrices and weights at both ends of a
# nod and turn. Test the back strip where the original attachment folded.
func bend_neck():
	var a=array_for("Face")
	var v=a[0]
	var mapping=Panels.panels(g.female)[2].joints
	var indices=a[Mesh.ARRAY_INDEX]
	var strip=[]
	for i in range(0,indices.size(),3):
		var p=(v[indices[i]]+v[indices[i+1]]+v[indices[i+2]])/3.
		if p.y>=1.46 and p.y<=1.585 and p.z<-.089 and absf(p.x)<.064:strip.append(i)
	var neck_at=bone("neck_01")
	var head_at=bone("head")
	var rest_at=g.skin.skin
	for angle in [Vector2(-1.06,.18),Vector2(1.06,.18),Vector2(.0,.7),Vector2(.0,-.56)]:
		var tr={}
		var neck_basis=Basis(Vector3.UP,angle.x*.445)*Basis(Vector3.RIGHT,angle.y*.445)
		var tilt=Basis(Vector3.UP,angle.x*.555)*Basis(Vector3.RIGHT,angle.y*.555)
		var neck_world=Transform3D(neck_basis,neck_at-neck_basis*neck_at)
		var skull=neck_world*head_at
		var head_world=Transform3D(tilt,skull-tilt*skull)*neck_world
		for key in ["neck_01","head","spine_03"]:
			var rotate=neck_world if key=="neck_01" else head_world if key=="head" else Transform3D.IDENTITY
			var at=mapping[key]
			tr[at]=rotate*g.rig.get_bone_global_rest(g.rig.find_bone(key))*rest_at.get_bind_pose(at)
		var posed={}
		var lo=1.
		var hi=1.
		var tilt_min=1.
		for i in strip:
			for j in 3:
				var k=indices[i+j]
				if k in posed:continue
				var now=Vector3.ZERO
				for h in 4:
					var slot=k*4+h
					var w=a[Mesh.ARRAY_WEIGHTS][slot]
					if w>0.:now+=w*(tr[a[Mesh.ARRAY_BONES][slot]]*v[k])
				posed[k]=now
			var x=indices[i]
			var y=indices[i+1]
			var z=indices[i+2]
			var flat=(v[y]-v[x]).cross(v[z]-v[x])
			if flat.length()<.0000001:continue
			var after=(posed[y]-posed[x]).cross(posed[z]-posed[x])
			var ratio=after.length()/flat.length()
			lo=minf(lo,ratio)
			hi=maxf(hi,ratio)
			tilt_min=minf(tilt_min,(neck_basis*flat.normalized()).dot(after.normalized()))
		print("CERVICAL ",tag," ",angle," n ",strip.size()," ratio ",lo,"..",hi," facing ",tilt_min)
		t.check(strip.size()>200 and lo>.4 and hi<1.85 and tilt_min>.6,"nape holds its shape "+tag+" "+str(angle))

func stitch(a_name,b_name,minimum,pose):
	var a=array_for(a_name)
	var b=array_for(b_name)
	var qa=g.skin.mesh.surface_get_blend_shape_arrays(Surfaces.surface(g.skin,a_name))
	var qb=g.skin.mesh.surface_get_blend_shape_arrays(Surfaces.surface(g.skin,b_name))
	var by_position={}
	for i in a[0].size():by_position[a[0][i]]=i
	var welded={}
	var worst=.0
	var paired=true
	for j in b[0].size():
		var p=b[0][j]
		if p not in by_position:continue
		var i=by_position[p]
		welded[p]=true
		for k in qa.size():worst=maxf(worst,qa[k][0][i].distance_to(qb[k][0][j]))
		for k in 4:
			var ia=i*4+k;var ib=j*4+k
			var wa=a[Mesh.ARRAY_WEIGHTS][ia]
			var wb=b[Mesh.ARRAY_WEIGHTS][ib]
			if absf(wa-wb)>.0001:paired=false
			if wa>.0001 and a[Mesh.ARRAY_BONES][ia]!=b[Mesh.ARRAY_BONES][ib]:paired=false
	var claim=pose+" "+a_name+"/"+b_name+" "+tag
	print("RINGS ",claim," ",welded.size()," ",paired," ",worst*1000.)
	t.check(welded.size()>=minimum and paired and worst<.0002,"matched joints and morphs "+claim)

func observe():
	if not record_pose:return
	record_pose=false
	sample_count+=1
	var sk=g.rig
	floor_sample=INF
	for shoe in soles:
		var pose=sk.get_bone_global_pose(shoe[0])*shoe[1]
		for v in shoe[2]:floor_sample=minf(floor_sample,(pose*v).y)
	elbow_sample=minf(sk.get_bone_global_pose(sk.find_bone("lowerarm_l")).origin.y,sk.get_bone_global_pose(sk.find_bone("lowerarm_r")).origin.y)

func floor_contact():
	var sk=g.rig
	soles.clear()
	for key in ["boots","sneakers"]:
		for m in g.kit.soles_on_rig[key]:
			var sock=m.get_parent()
			var j=sk.find_bone(sock.bone_name)
			var surface=m if m is MeshInstance3D else m.find_children("*","MeshInstance3D",true,false)[0]
			var local=m.transform if surface==m else m.transform*surface.transform
			soles.append([j,local,surface.mesh.surface_get_arrays(0)[0]])
	sk.skeleton_updated.connect(observe)
	t.check(soles.size()==4,"both pairs of shoes "+tag)
	for phase in [0.,.33333,.66667]:
		for action in ["idle","stride/low","stride/crouch","stride/sprint","stride/walk","stride/jog","stride/air","stride/land","stride/prone","stride/crawl"]:
			var flat=action in ["stride/prone","stride/crawl"]
			g.play.posture(2 if flat else 1 if action in ["stride/low","stride/crouch"] else 0,true)
			var floor_low=INF
			var ceiling=-INF
			var elbows=INF
			var frames=17 if action in ["stride/sprint","stride/air","stride/land"] else 6
			var first=sample_count
			for j in frames:
				g.anim.play(action,0.)
				g.anim.seek((float(j)+phase)*g.anim.get_animation(action).length/frames,true)
				g.anim.pause()
				record_pose=true
				for n in 4:
					await process_frame
					if not record_pose:break
				floor_low=minf(floor_low,floor_sample)
				ceiling=maxf(ceiling,floor_sample)
				elbows=minf(elbows,elbow_sample)
			var who=tag+" sample "+str(phase)+" "+action
			print("CONTACT ",who," ",sample_count-first," frames soles ",floor_low*1000.,"..",ceiling*1000.," elbow ",elbows*1000.)
			t.check(sample_count-first==frames,"animated samples "+who)
			var limit=.095 if action in ["stride/jog","stride/sprint"] else .023
			if action=="stride/air":
				limit=.169
				t.check(ceiling>.115,"airborne toe lift "+who)
			t.check(floor_low>-.004 and floor_low<.013 and ceiling<limit,"heel and toe vs ground "+who)
			if flat:t.check(elbows>.032 and elbows<.075,"forearm support "+who)
	sk.skeleton_updated.disconnect(observe)
	g.play.posture(0,true)

func run():
	if not OS.get_cmdline_user_args().has("--range-room") or FileAccess.file_exists(Route.AUTO):
		quit(2);return
	await enter_room()
	for gender in 2:
		for gear in [0,1]:
			tag=str(gender)+"/"+str(gear)
			room.wardrobe=gear
			room.survivor(g,gender)
			g.active=""
			g.refresh()
			await t.wait_frames(3)
			skinning()
			alignment()
			neck()
			stitch("Forearm","Gloves",40,"relaxed")
			stitch("Shin","Shoes",28,"ankle")
			if gear==0:
				bend_neck()
				await floor_contact()
			g.slots.knife="p3"
			g.active="knife"
			g.refresh()
			await t.wait_frames(2)
			stitch("Jacket","Forearm",40,"item")
			stitch("Forearm","Gloves",40,"item")
			for gun in ["pistol","ns_akm"]:
				room.equip(g,racks.index[gun])
				g.anim.play("idle",.0)
				f.stop();f.tick(1.)
				g.camera_tick(.03)
				await t.wait_frames(2)
				t.check(g.skin.mesh.resource_name==GripFit.RESULT,"weapon palm "+tag+" "+gun)
				stitch("Jacket","Forearm",40,gun)
				stitch("Forearm","Gloves",40,gun)
	print("LIVE SAMPLES ",sample_count)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
