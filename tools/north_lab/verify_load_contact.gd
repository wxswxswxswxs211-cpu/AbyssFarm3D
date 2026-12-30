extends "res://verify_carry_fit.gd"
# Run in an isolated north_lab copy with --range. The ordinary first-person
# mesh and both imported firearm meshes are independent of the shadow rig.
# Distances below sample deformed skin against the fitted item's real faces.
# AABB tests alone treat a hose or a pocket as a load-bearing surface.
var probes=[]
var hull=TriangleMesh.new()
var tris:PackedVector3Array
var bounds:AABB
var ref:Node3D
var largest_gap=.0
var deepest=.0
var closest_arm=INF
var finger_id=""
var arm_id=""
var air_id=""
var screen=[]
var hand_lookup={}
const AXES=[Vector3(1.,.023,.014),Vector3(-.034,1.,.051),Vector3(.041,.102,1.)]
const CORNERS=[Vector3(1,1,1),Vector3(-1,1,1),Vector3(1,-1,1),Vector3(-1,-1,1)]
func directions():
	for v in AXES+CORNERS:
		probes.append(v.normalized())
		probes.append(-v.normalized())

func build_shape(prop):
	var vertices=PackedVector3Array()
	var meshes=prop.find_children("*","MeshInstance3D",true,false)
	if prop is MeshInstance3D:meshes.push_front(prop)
	var inv=prop.global_transform.affine_inverse()
	for m in meshes:
		if not m.mesh or not m.visible:continue
		var tr=inv*m.global_transform
		vertices.append_array(tr.scaled(Vector3.ONE*1000.)*m.mesh.get_faces())
	bounds=AABB(vertices[0],Vector3.ZERO)
	for v in vertices:bounds=bounds.expand(v)
	hull=TriangleMesh.new()
	hull.create_from_faces(vertices)
	tris=hull.get_faces()

# A nearest triangle with reversed winding does not prove enclosure.
# Test both directions on three independent axes. Include four diagonals
# at curved edges. Use the actual triangle's face or edge for the distance.
func face_gap(p:Vector3,j:int)->float:
	var a=tris[j];var b=tris[j+1];var c=tris[j+2]
	var n=(c-a).cross(b-a)
	if n.length_squared()>.0000001 and (p-a).dot((b-a).cross(n))>=0. and (p-b).dot((c-b).cross(n))>=0. and (p-c).dot((a-c).cross(n))>=0.:
		return absf((p-a).dot(n.normalized()))
	return minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b)),minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p,b,c)),p.distance_to(Geometry3D.get_closest_point_to_segment(p,c,a))))

func signed_gap(p:Vector3)->float:
	var enclosed=bounds.has_point(p)
	var dist=INF
	for i in probes.size():
		var hit=hull.intersect_ray(p,probes[i])
		if hit.is_empty():
			if i<6:enclosed=false
			continue
		var d=face_gap(p,int(hit.face_index)*3)
		dist=minf(dist,d)
	return -dist if enclosed else dist

func skin_changed():
	skin_edges()

func skin_edges():
	# A flat low-poly finger can cross a narrow object between two vertices.
	# Sample the midpoints of its edges in addition to the original vertices.
	screen.clear()
	hand_lookup.clear()
	var start=0
	var edges={}
	for j in arm.mesh.get_surface_count():
		var part=arm.mesh.surface_get_material(j).resource_name
		if part not in ["Forearm","Gloves"]:continue
		var a=arm.mesh.surface_get_arrays(j)
		var idx=a[Mesh.ARRAY_INDEX]
		var size=a[Mesh.ARRAY_VERTEX].size()
		if idx==null:idx=range(size)
		for f in range(0,idx.size(),3):
			for i in 3:
				var u=start+idx[f+i]
				var v=start+idx[f+(i+1)%3]
				if coords[u][2].distance_squared_to(coords[v][2])<.0001:continue
				edges[Vector2i(mini(u,v),maxi(u,v))]=true
		start+=size
	for i in start:screen.append(Vector2i(i,i))
	screen.append_array(edges.keys())
	for i in start:
		var name_=String(coords[i][1])
		hand_lookup[i]=[name_.ends_with("_l"),coords[i][0]=="Forearm" or name_.begins_with("lowerarm")]

func inspect_surface(id,stage):
	var prop=g.view_item if g.held else g.pov_prop
	if not g.first:prop=g.held if g.held else g.hand_prop
	if not is_instance_valid(ref) or prop!=ref:
		build_shape(prop)
		ref=prop
	var seen={}
	var margin=bounds.grow(18.)
	var palms=[INF,INF]
	var sleeve=INF
	for pair in screen:
		var a=hand_lookup[pair.x]
		var b=hand_lookup[pair.y]
		var p=(samples[pair.x][2]+samples[pair.y][2])*500.
		if not margin.has_point(p):continue
		var key=Vector3i((p*8.).round())
		if seen.has(key):continue
		seen[key]=true
		var d=signed_gap(p)
		if a[1] and b[1]:sleeve=minf(sleeve,d)
		else:palms[int(a[0])]=minf(palms[int(a[0])],d)
	var label=id+" "+rig_label+" "+stage
	var nearest=minf(palms[0],palms[1])
	var grip_gap=maxf(palms[0],palms[1]) if carrier.cargo.pair else palms[int(g.left_hand)]
	if sleeve<closest_arm:closest_arm=sleeve;arm_id=label
	if nearest<deepest:deepest=nearest;finger_id=label
	if grip_gap>largest_gap:largest_gap=grip_gap;air_id=label
	t.check(arm.mesh==sampled_mesh and not dirty and sleeve>=-.6 and carrier.cargo.reach_error<.002,"wrist "+label+" %.2f mm"%sleeve)
	t.check(nearest>=-6. and grip_gap<=8.,"contact "+label+" %.2f ... %.2f mm"%[nearest,grip_gap])

func fabrics():
	var skin=g.identity
	var camera=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	var index=preload("res://skin_checks.gd")
	var glove=index.surface(g.skin,"Gloves")
	var forearm=index.surface(g.skin,"Forearm")
	var saved=g.slots.duplicate()
	var tone=Color(skin.SKINS[skin.style.skin])
	var seams={}
	var joined={}
	for v in g.skin.mesh.surface_get_arrays(forearm)[Mesh.ARRAY_VERTEX]:seams[Vector3i((v*10000.).round())]=true
	for v in g.skin.mesh.surface_get_arrays(glove)[Mesh.ARRAY_VERTEX]:
		var p=Vector3i((v*10000.).round())
		if seams.has(p):joined[p]=true
	t.check(joined.size()>=20,"shared wrist ring "+str(joined.size())+" "+rig_label)
	for coat in [true,false]:
		for mitt in ["","glove","mitt0"]:
			var label=rig_label+" coat="+str(coat)+" hand="+mitt
			g.slots.glove="hands" if mitt=="glove" else "world"
			g.slots.mitt0="hands" if mitt=="mitt0" else "used"
			g.slots.shirt="p4" if coat else "top"
			g.slots.cloth1="top" if coat else "p5"
			g.refresh()
			var ink=1 if not mitt else 3 if mitt=="glove" else 4
			for mesh in [g.skin,camera]:
				var f=mesh.get_active_material(forearm)
				var h=mesh.get_active_material(glove)
				t.check(f is ShaderMaterial and f.get_shader_parameter("limb_kind")== (2 if coat else 1) and f.get_shader_parameter("tone")== (Color.WHITE if coat else tone),"sleeve dye "+label)
				t.check(h is ShaderMaterial and h.get_shader_parameter("limb_kind")==ink and h.get_shader_parameter("tone")== (Color.WHITE if mitt else tone),"hand dye "+label)
			var arms=g.guns.arms_palette.materials
			var cuffs=g.guns.arms_palette.sleeves
			var ok=arms.size()==2 and cuffs.size()==2 and g.guns.views.all(func(node):return node==g.hand_view)
			for m in arms:
				ok=ok and m.get_shader_parameter("tone")== (Color.WHITE if mitt else tone) and m.get_shader_parameter("limb_kind")==ink and m.get_shader_parameter("wrapped_palm")
			for m in cuffs:
				ok=ok and m.get_shader_parameter("limb_kind")== (2 if coat else 1)
			t.check(ok,"camera gun sleeves "+label)
	g.slots=saved
	g.refresh()

func run():
	var options=OS.get_cmdline_user_args()
	# Sample the turn into the inspection pose as well as the plateau.
	# A helmet peak may miss the arm at rest and catch it mid-rotation.
	var picks=[]
	if options.has("--rider-sweep"):
		picks=preload("res://guard_shelf.gd").KEY+preload("res://riding_kit.gd").KEY+preload("res://needle_cases.gd").KEY
	var phases=[.29,.47,.68] if picks.is_empty() else [.04,.12,.19,.24,.27,.29,.33,.39,.47,.58,.68,.76,.84,.91,.97]
	if not options.has("--range") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	directions()
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g
	g.set_physics_process(false)
	g.first=not options.has("--body-carry")
	g.pawn.position=Vector3(0,.03,2.54)
	g.yaw=0.;g.pawn.rotation.y=.0;g.pitch=-.1
	g.ui.hide()
	g.left_hand=options.has("--left-carry")
	for gender in 2:
		var style=g.identity.choose(gender)
		style.height=195 if not gender else 155
		style.skin=gender*4
		style.weight=4 if gender else 0
		g.identity.fitted=true
		g.identity.use_style(style)
		g.slots.glove="world" if not gender else "hands"
		if gender:g.slots.shirt="p4";g.slots.cloth1="top"
		g.actor_change()
		rig_label=str(style.height)+(" left" if g.left_hand else " right")
		fabrics()
		setup(not g.first)
		var known={}
		var count=0
		for id in g.WORLD:
			var key=g.WORLD[id][1]
			if not picks.is_empty() and key not in picks:continue
			if known.has(key) or g.guns.is_gun(id):continue
			known[key]=id
			if gender and id!="glove":g.slots.glove="hands"
			if gender and id!="cloth1":g.slots.cloth1="top"
			await hold(id)
			if not carrier.cargo.ordinary(g):continue
			t.check(is_instance_valid(g.pov_prop) and (g.pov_prop.visible if g.first else g.hand_prop.visible),"held "+id)
			if not is_instance_valid(g.pov_prop):continue
			count+=1
			inspect_surface(id,"hold")
			if not g.first:
				for stance in [1,2]:
					g.play.posture(stance,true)
					g.anim.play(g.play.clip(false),.0)
					g.anim.advance(.0)
					await sample()
					inspect_surface(id,"low "+str(stance))
				g.play.posture(0,true)
			g.preview(id)
			t.check(g.held!=null and g.lock=="present","preview "+id)
			if g.held:
				for step in phases:
					g.elapsed=g.anim.get_animation("present").length*step
					await sample()
					inspect_surface(id,"look %.2f"%step)
				g.cancel()
			if key in ["pear","apple","prune","plum","glass","flask","pet","tin0","supper","soda","soda_pine"]:
				var action="snack" if key in ["pear","apple","prune","plum","supper"] else "eat" if key=="tin0" else "drink"
				if g.sequence(action,id):
					g.show_prop(id)
					for step in [.18,.32,.58,.84]:
						g.elapsed=g.anim.get_animation(action).length*step
						await sample()
						inspect_surface(id,action+" %.2f"%step)
					g.cancel()
			if key in ["pear","apple","prune","plum"]:
				for age in [180.,360.,.0]:
					g.wild.ages[id]=age
					g.wild.color_fruit(id)
					await hold(id)
					inspect_surface(id,"age "+str(age))
		if picks.is_empty():t.check(count>=57,"ordinary shapes "+str(count))
		else:t.check(count==picks.size(),"full inspection set "+str(count))
	print("Closest wrist ",arm_id," ",closest_arm," deepest ",finger_id," ",deepest," gap ",air_id," ",largest_gap)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
