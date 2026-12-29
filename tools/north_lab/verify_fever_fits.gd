extends SceneTree
# Visual and numeric inspection of the live skinned actors, no save slot.
const Body=preload("res://fever_body.gd")
const Fight=preload("res://fever_combat.gd")
const Actors=preload("res://infected.gd")
const PEOPLE=[["watch_queue",0],["watch_surgery",1],["port_police",1],["port_fire",2],["watch_lift",0],["watch_tea",3],["port_ambulance",3],["watch_beds",0],["rail",5],["lorry",4]]
var t=preload("res://checks.gd").new()
var stand
var cam
var stage
var album=OS.get_environment("NORTH_QA_PROOF")
var photos=false
var game={"encounter":{"fabrics":{}}}
var prefix="wardrobe_"

func _initialize():call_deferred("run")

func mount():
	stage=Node3D.new()
	root.add_child(stage)
	stand=Node3D.new();stage.add_child(stand)
	cam=Camera3D.new()
	stage.add_child(cam)
	cam.current=true;cam.near=.01
	var scene=Environment.new()
	scene.background_mode=Environment.BG_COLOR
	scene.background_color=Color("30393b")
	scene.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	scene.ambient_light_color=Color("c5d6eb")
	scene.ambient_light_energy=.82
	scene.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	scene.tonemap_exposure=1.05
	scene.tonemap_white=3.25
	var room=WorldEnvironment.new()
	room.environment=scene
	stage.add_child(room)
	var sun=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-32.,-32.,0.)
	sun.light_color=Color("fff0d8");sun.light_energy=2.14
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=9.
	sun.shadow_bias=.041
	var edge=DirectionalLight3D.new()
	stage.add_child(edge)
	edge.rotation_degrees=Vector3(-26.,137.,0.)
	edge.light_color=Color("bad6f6");edge.light_energy=1.56
	var plane=MeshInstance3D.new()
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(32.,32.)
	var floor_surface=StandardMaterial3D.new()
	floor_surface.albedo_color=Color("454a4d")
	plane.material_override=floor_surface
	stage.add_child(plane)

func actor(id,k,place=Vector3.ZERO):
	var b=Body.new()
	b.kind=k
	b.combat=Fight.new()
	b.combat.role=Fight.job(id,k)
	stand.add_child(b)
	b.position=place
	b.setup(game)
	b.outfit(id)
	b.scale*=Actors.SIZE[k]
	b.set_cuts(Actors.INNATE[k],k==4,Actors.ATTACK[k])
	b.pose("idle",.0,.0,.024)
	return b

func view(label,at,eye,fov):
	if not photos:return
	cam.fov=fov
	cam.look_at_from_position(eye,at)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	t.check(image.save_jpg(album+"/"+prefix+label+".jpg",.97)==OK,"image "+label)

func clear():
	for n in stand.get_children():n.free()

func cast(start,finish):
	if finish.y>=start.y:return {}
	return {"position":Vector3(finish.x,0.,finish.z)}

func supports(b):
	var bind=b.fit.book.skin
	var trans=[]
	for id in bind.get_bind_count():
		var j=bind.get_bind_bone(id)
		if j<0:j=b.sk.find_bone(bind.get_bind_name(id))
		trans.append(b.sk.get_bone_global_pose(j)*bind.get_bind_pose(id))
	var feet=[1000.,1000.]
	var hands=[1000.,1000.]
	var hip=1000.
	var head=1000.
	var low=1000.
	for layer in 2:
		var a=b.fit.frames[layer].mesh.surface_get_arrays(0)
		for j in a[Mesh.ARRAY_VERTEX].size():
			var v=a[Mesh.ARRAY_VERTEX][j]
			var c=a[Mesh.ARRAY_COLOR][j]
			var group=roundi(c.r*63.)
			if layer==0 and ((roundi(c.b*16.)&b.cuts)!=0)!=(group==20):continue
			var p=Vector3.ZERO
			for n in 4:
				p+=(trans[a[Mesh.ARRAY_BONES][j*4+n]]*v)*a[Mesh.ARRAY_WEIGHTS][j*4+n]
			low=minf(low,p.y)
			var side=int(v.x>.0)
			if group==13:feet[side]=minf(feet[side],p.y)
			if group==16:hands[side]=minf(hands[side],p.y)
			if group in [10,11,12]:hip=minf(hip,p.y)
			if group==1 and v.y>1.54:head=minf(head,p.y)
	# Measure actual contact at the hat rim as well as the skull. The
	# two must stay close even with a sun hat or a helmet between them.
	var skull=head
	if b.fit.gear.has_equipment(b.fit.gear.HEAD):
		var a=b.fit.gear.layers[b.fit.gear.HEAD].mesh.surface_get_arrays(0)
		for j in a[Mesh.ARRAY_VERTEX].size():
			var p=Vector3.ZERO
			for n in 4:p+=(trans[a[Mesh.ARRAY_BONES][j*4+n]]*a[Mesh.ARRAY_VERTEX][j])*a[Mesh.ARRAY_WEIGHTS][j*4+n]
			head=minf(head,p.y)
			low=minf(low,p.y)
	return {"feet":feet,"hands":hands,"low":low,"hip":hip,"head":head,"skull":skull}

func check_patches():
	for sex in [false,true]:
		var table=Body.Fragment
		var b=actor("watch_surgery" if sex else "port_fire",1 if sex else 2)
		for suit in ["outer","summer","work"]:
			for bit in [1,2,4,8]:
				var raw=table.rest_patch(b.fit.book,suit,bit)
				var end=false
				var cap=false
				var valid=true
				for i in raw[Mesh.ARRAY_COLOR].size():
					var c=raw[Mesh.ARRAY_COLOR][i]
					var part=roundi(c.r*63.)
					var v=raw[Mesh.ARRAY_VERTEX][i]
					end=end or part==(16 if bit<4 else 13)
					cap=cap or part==20
					valid=valid and roundi(c.b*16.)==bit and is_equal_approx(signf(v.x),-1. if bit in [1,4] else 1.)
				t.check(valid and cap and end and raw[Mesh.ARRAY_INDEX].size()>=180,"complete limb "+str(sex)+" "+suit+" "+str(bit))
		b.pose("strike",.28,.0,.05)
		b.shed(1,self)
		b.set_cuts(1,false,"横挠")
		b.shed(1,self)
		t.check(b.pieces.size()==1,"only one matching sleeve")
		var piece=b.pieces[0]
		var gpu=piece.node.material_override
		t.check(gpu!=b.fit.materials[0] and gpu.get_shader_parameter("detached")==true,"independent severed surface")
		b.pose("stagger",.39,.0,.091)
		b.fall_pieces(.84)
		var low_point=2.
		for point in piece.node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			low_point=minf(low_point,piece.node.to_global(point).y)
		t.check(absf(low_point-.003)<.002,"frozen patch lies on the ground")
		await view("arm"+str(int(sex)),b.joint("upperarm_r")+Vector3.DOWN*.171,b.joint("upperarm_r")+Vector3(.7,.16,-1.07),44.)
		var centre=piece.node.global_position
		await view("sleeve"+str(int(sex)),centre,centre+Vector3(.18,1.,-.36),41.)
		b.fall_pieces(6.1)
		t.check(b.pieces.is_empty(),"clean expired limb")
		clear()

func check_tiers():
	var b=actor("port_fire",2)
	var pt=Vector3(.0,.94,.0)
	cam.fov=72.
	for row in [[1.,0],[13.,0],[16.,1],[12.,1],[10.,0],[39.,2],[28.,2],[22.,1]]:
		cam.global_position=pt+Vector3.BACK*row[0]
		b.fit.distance_tick(b,1.)
		t.check(b.fit.tier==row[1],"LOD hysteresis "+str(row))
	cam.fov=21.
	b.fit.distance_tick(b,1.)
	t.check(b.fit.tier==0,"close detail returned when aiming through narrow field of view")
	clear()

func run():
	if not OS.get_cmdline_user_args().has("--wardrobe") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	mount()
	check_tiers()
	await check_patches()
	var low=Vector3(0.,.96,0.)
	var range_min=[100000,100000,100000]
	var range_max=[0,0,0]
	for i in PEOPLE.size():
		var id=PEOPLE[i][0]
		var k=PEOPLE[i][1]
		var b=actor(id,k)
		var fit=b.fit
		var tris=[]
		for tier in 3:
			fit.show_level(tier)
			var count=0
			for layer in fit.frames:count+=layer.mesh.surface_get_array_index_len(0)/3
			tris.append(count)
			range_min[tier]=mini(range_min[tier],count);range_max[tier]=maxi(range_max[tier],count)
			t.check(count>900 and count<15000 and (tier==0 or count<tris[tier-1]),"real detail change "+str(tier)+" "+id)
		print("FITTINGS ",id," ",fit.sections," ",tris)
		fit.show_level(0)
		t.check(fit.mandible>=0 and b.sk.get_bone_count()==60 and b.sk.get_bone_parent(fit.mandible)==b.head_id,"jaw hierarchy "+id)
		t.check(b.head_point().y>(.14 if k>=4 else 1.38) and b.head_point().is_finite(),"head "+id+" "+str(b.head_point()))
		var close=b.sk.get_bone_pose_rotation(fit.mandible)
		b.pose("howl",.54,.0,.06)
		t.check(close.angle_to(b.sk.get_bone_pose_rotation(fit.mandible))>.21,"mandible motion "+id)
		b.pose("idle",.0,.0,.06)
		if i in [0,1,2,3,4,5,6,7]:
			var v=b.head_point()
			await view("head"+str(i),v+Vector3.DOWN*.023,v+Vector3(.208,-.08,-.69),28.)
		if i in [0,1,3]:
			b.pose("howl",.48,.0,.054)
			var v=b.head_point()
			await view("jaw"+str(i),v+Vector3.DOWN*.022,v+Vector3(-.35,.066,-.66),29.)
		var contact=supports(b)
		print("SUPPORT ",id," ",contact)
		t.check(contact.low>-.023 and contact.low<.035,"full body support "+id)
		if k>=4:
			for y in contact.hands:t.check(absf(y)<.017,"palms reach floor "+id)
		if k==5:
			for y in contact.feet:t.check(absf(y)<.017,"toes reach floor "+id)
		b.pose("dead",1.,.0,.43)
		var landed=supports(b)
		print("REST ",id," ",landed)
		t.check(landed.low>=-.028 and landed.low<.03 and landed.hip<.035 and landed.head<.061 and landed.skull-landed.head<.083,"gravity after death "+id)
		if i in [0,1,3,8,9]:
			await view("rest"+str(i),b.joint("spine_02")+Vector3(0.,0.,.22),Vector3(1.1,1.334,-.2),46.)
		clear()
	for group in 2:
		for i in 4:
			var elem=PEOPLE[group*4+i];var b=actor(elem[0],elem[1],Vector3((i-1.5)*.884,0.,0.))
			b.rotation.y=(i-1.5)*.235
			b.fit.show_level(0)
		await view("shift"+str(group),low,Vector3(0.,1.04,-4.15),29.)
		await view("back"+str(group),low,Vector3(.08,1.28,4.15),29.)
		clear()
	for i in 3:
		var b=actor("port_fire",2,Vector3((i-1)*1.,0.,0.))
		b.pose("strike",.24,.0,.082)
		b.fit.show_level(i)
	await view("tiers",low,Vector3(.0,1.02,-3.95),31.)
	clear()
	for i in [8,9]:
		var elem=PEOPLE[i]
		var b=actor(elem[0],elem[1],Vector3((i-8.5)*1.38,0.,0.))
		b.fit.show_level(0)
		b.pose("strike",.49,.0,.065)
	await view("floor",Vector3(0.,.53,-.08),Vector3(.445,1.14,-2.61),31.)
	print("GEOMETRY ",range_min," through ",range_max)
	clear();stage.free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
