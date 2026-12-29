extends "res://verify_fever_fits.gd"
const Street=preload("res://city_thread.gd")
const E=preload("res://encounter.gd")
const Gear=preload("res://issued_kit.gd")

func run():
	if not OS.get_cmdline_user_args().has("--threads") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	prefix="street_";mount()
	var posts={}
	for i in E.SITES.size():posts[str(i)]=i
	posts["estate"]=E.ESTATE.KIND;posts["yard"]=E.YARD_KIND;posts["works"]=0
	for group in [E.OUTPOSTS,E.PORT.WATCH,E.CEDAR.POSTS,E.DOCK.BEATS,E.QUAY.BEATS,E.Blocks.CITY,E.Blocks.DEPOT,E.Blocks.West.build(),E.DETAIL.POSTS]:
		for id in group:posts[id]=group[id][0]
	var hits=[0,0,0,0,0,0,0,0]
	var total=0
	var styles=Street.LANDMARKS.keys()
	var faces={}
	var weights=[[],[],[]]
	for id in posts:
		var job=Body.Duty.job(id,Body.OUTFITS.get(id,0))
		var k=posts[id]
		var ix=Street.style(id,k,job)
		if job!=0:t.check(ix<0,"retain duty "+id)
		if ix==-1:continue
		if ix>=Street.DAILY:
			t.check(id in Street.Mirth.COSTUMES and ix==Street.Mirth.COSTUMES[id],"special role "+id)
			continue
		t.check(k in [0,1,3] and ix>=0 and ix<hits.size(),"street population "+id)
		hits[ix]+=1
		total+=1
		var b=actor(id,k)
		var fit=b.fit
		t.check(fit.female and fit.avenue==ix and fit.suit==Street.LOOKS[ix][2],"profile "+id)
		t.check(fit.materials[0].get_shader_parameter("avenue")==ix,"cloth family "+id)
		var has_hem=Street.LOOKS[ix][3]!=3
		for lod in [0,1,2]:
			fit.show_level(lod)
			t.check((is_instance_valid(fit.over) and fit.over.mesh!=null)==has_hem,"hem level "+id+str(lod))
			var tris=0
			for part in fit.frames+[fit.over]:
				if is_instance_valid(part) and part.visible and part.mesh!=null:
					tris+=part.mesh.surface_get_array_index_len(0)/3
			weights[lod].append(tris)
		faces[fit.face_key+fit.haircut+str(fit.profile)]=true
		fit.gear.apply(fit,Gear.LEGS+Gear.COAT)
		t.check((not is_instance_valid(fit.over) or fit.over.mesh==null) and fit.sections[0]=="cityrib","disrobe "+id)
		fit.gear.apply(fit,0)
		t.check((is_instance_valid(fit.over) and fit.over.mesh!=null)==has_hem and fit.sections[0]==fit.suit,"restore "+id)
		clear()
	print("AVENUE ",total," ",hits," / ",faces.size()," mesh combinations")
	for w in weights:print("TRIS ",w.min()," ",w.max())
	t.check(total>=42 and hits.min()>=3 and faces.size()>=15,"spread")
	for i in styles.size():t.check(styles[i] in posts and Street.style(styles[i],posts.get(styles[i],-1),Body.Duty.job(styles[i],Body.OUTFITS.get(styles[i],0)))==i,"resident "+styles[i])
	for row in 2:
		var group=[]
		for j in 4:
			var id=styles[row*4+j]
			var b=actor(id,posts[id],Vector3((j-1.5)*.79,0,0))
			b.fit.show_level(0)
			b.rotation.y=float(j-1.5)*.23
			b.pose("idle",.0,.0,.248*j)
			group.append(b)
		await view("lane_"+str(row),Vector3(0,.906,.0),Vector3(0,1.04,-4.1),27.5)
		await view("backs_"+str(row),Vector3(0,.906,.0),Vector3(0,1.04,4.1),27.5)
		await view("seams_"+str(row),Vector3(0,.79,.0),Vector3(0,.84,-4.1),21.)
		for j in 4:
			var b=group[j]
			b.rotation.y=-.72+j*.49
			for i in 19+4*j:b.pose("chase",.0,1.,.024)
		await view("chase_"+str(row),Vector3(0,.89,.0),Vector3(0,1.04,-4.1),27.5)
		for b in group:b.pose("strike",.51,.0,.014)
		await view("strike_"+str(row),Vector3(0,.89,.0),Vector3(0,1.04,-4.1),27.5)
		for b in group:b.rotation.y=.0;b.pose("dead",1.,.0,.04)
		await view("fall_"+str(row),Vector3(0,.0,.784),Vector3(.03,4.35,.535),28.)
		clear()
	for pair in 4:
		for j in 2:
			var id=styles[pair*2+j]
			var b=actor(id,posts[id],Vector3((j-.5)*.59,0,0))
			b.fit.show_level(0)
			b.rotation.y=float(j-.5)*.621
			b.pose("idle",.0,.0,.238*(pair+j))
		await view("detail_"+str(pair),Vector3(0,1.45,.04),Vector3(.035,1.43,-2.35),17.8)
		await view("trim_"+str(pair),Vector3(0,.622,.04),Vector3(-.071,.644,-2.35),18.)
		clear()
	stage.free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
